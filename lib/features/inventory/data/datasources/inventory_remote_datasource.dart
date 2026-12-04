import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@lazySingleton
class InventoryRemoteDataSource {
  static const Duration _timeout = Duration(seconds: 15);
  final SupabaseClient _supabase;

  InventoryRemoteDataSource({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  static bool _isMissingRpc(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  /// Carga en 1 RTT página + total filtrado + métricas globales de Stock General.
  Future<InventoryStockPageBundle> fetchStockPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
  }) async {
    try {
      final raw = await _supabase
          .rpc(
            'get_inventory_stock_page_bundle_rpc',
            params: {
              'p_warehouse_id':
                  (warehouseId != null && warehouseId.isNotEmpty)
                      ? warehouseId
                      : null,
              'p_search': search.trim().isNotEmpty ? search.trim() : null,
              'p_category':
                  (categoryName.isNotEmpty && categoryName != 'Todos')
                      ? categoryName
                      : null,
              'p_status_filter': stockStatus,
              'p_page': page,
              'p_page_size': pageSize,
            },
          )
          .timeout(_timeout);

      return _parseStockBundle(Map<String, dynamic>.from(raw as Map), pageSize);
    } on PostgrestException catch (e, stack) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'RPC get_inventory_stock_page_bundle_rpc no disponible; usando fallback PostgREST.',
        error: e,
        stackTrace: stack,
      );
      return _fallbackStockBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        categoryName: categoryName,
        stockStatus: stockStatus,
        warehouseId: warehouseId,
      );
    }
  }

  /// Carga en 1 RTT página + total filtrado + métricas de Estado de Lotes.
  Future<InventoryBatchesPageBundle> fetchBatchesPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
  }) async {
    try {
      final raw = await _supabase
          .rpc(
            'get_inventory_batches_page_bundle_rpc',
            params: {
              'p_warehouse_id':
                  (warehouseId != null && warehouseId.isNotEmpty)
                      ? warehouseId
                      : null,
              'p_search': search.trim().isNotEmpty ? search.trim() : null,
              'p_status_filter': statusFilter,
              'p_page': page,
              'p_page_size': pageSize,
            },
          )
          .timeout(_timeout);

      return _parseBatchesBundle(
        Map<String, dynamic>.from(raw as Map),
        pageSize,
      );
    } on PostgrestException catch (e, stack) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'RPC get_inventory_batches_page_bundle_rpc no disponible; usando fallback PostgREST.',
        error: e,
        stackTrace: stack,
      );
      return _fallbackBatchesBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        statusFilter: statusFilter,
        warehouseId: warehouseId,
      );
    }
  }

  /// Carga paginada ligera para exportación CSV/Excel filtrada por almacén en servidor.
  Future<List<InventoryStockItem>> fetchAllStockForExport({
    String? warehouseId,
  }) async {
    const chunkSize = 1000;
    int offset = 0;
    bool hasMore = true;
    final List<InventoryStockItem> result = [];

    try {
      while (hasMore) {
        final raw = await _supabase
            .rpc(
              'get_inventory_stock_export_rpc',
              params: {
                'p_warehouse_id':
                    (warehouseId != null && warehouseId.isNotEmpty)
                        ? warehouseId
                        : null,
                'p_limit': chunkSize,
                'p_offset': offset,
              },
            )
            .timeout(_timeout);

        final chunk = (raw as List? ?? const []);
        for (final entry in chunk) {
          result.add(
            _parseRpcStockItem(Map<String, dynamic>.from(entry as Map)),
          );
        }
        if (chunk.length < chunkSize) {
          hasMore = false;
        } else {
          offset += chunkSize;
        }
      }
      return result;
    } on PostgrestException catch (e, stack) {
      if (!_isMissingRpc(e)) rethrow;
      LoggerService.w(
        'RPC get_inventory_stock_export_rpc no disponible; usando fallback PostgREST.',
        error: e,
        stackTrace: stack,
      );
      return _fallbackExport(warehouseId: warehouseId);
    }
  }

  InventoryStockPageBundle _parseStockBundle(
    Map<String, dynamic> map,
    int pageSize,
  ) {
    final metricsMap = Map<String, dynamic>.from(
      (map['metrics'] as Map?) ?? const {},
    );
    final metrics = InventoryStockMetrics(
      totalVariants: (metricsMap['total_variants'] as num?)?.toInt() ?? 0,
      totalStock: (metricsMap['total_stock'] as num?)?.toInt() ?? 0,
      lowStockCount: (metricsMap['low_stock_count'] as num?)?.toInt() ?? 0,
      outOfStockCount: (metricsMap['out_of_stock_count'] as num?)?.toInt() ?? 0,
      totalCost: (metricsMap['total_cost'] as num?)?.toDouble() ?? 0.0,
    );

    final totalCount = (map['total_count'] as num?)?.toInt() ?? 0;
    final totalPages = totalCount == 0 ? 1 : (totalCount / pageSize).ceil();
    final itemsList = (map['items'] as List? ?? const []);
    final items =
        itemsList
            .map((e) => _parseRpcStockItem(Map<String, dynamic>.from(e as Map)))
            .toList();

    return InventoryStockPageBundle(
      items: items,
      totalCount: totalCount,
      totalPages: totalPages,
      metrics: metrics,
    );
  }

  InventoryStockItem _parseRpcStockItem(Map<String, dynamic> m) {
    final productId = m['product_id'] as String;
    final productName = m['product_name'] as String? ?? '';
    final attrsText = m['attrs_text'] as String? ?? '';
    final sku = m['sku'] as String?;
    final barcode = m['barcode'] as String?;
    final usesBatches = m['uses_batches'] as bool? ?? false;
    final imageUrl = m['image_url'] as String?;
    final variantId = m['variant_id'] as String;

    final rawBatches = (m['batches'] as List? ?? const []);
    final batches =
        rawBatches.map((rawB) {
          final b = Map<String, dynamic>.from(rawB as Map);
          return InventoryBatchItem(
            id: b['id'] as String,
            batchNumber: b['batch_number'] as String? ?? 'DEFAULT',
            expiryDate: b['expiry_date'] as String?,
            availableQuantity: (b['available_quantity'] as num?)?.toInt() ?? 0,
            warehouseId: b['warehouse_id'] as String,
            warehouseName: b['warehouse_name'] as String?,
            supplierId: b['supplier_id'] as String?,
            supplierName: b['supplier_name'] as String?,
            variantId: variantId,
            productId: productId,
            productName: productName,
            variantAttrs: attrsText,
            sku: sku,
            barcode: barcode,
            usesBatches: usesBatches,
            imageUrl: imageUrl,
            status: b['status'] as String? ?? 'sin_vencimiento',
            daysRemaining: (b['days_remaining'] as num?)?.toInt(),
            computeStatus: b['status'] == null,
          );
        }).toList();

    final stockControl = m['stock_control'] as bool? ?? true;
    final stock = (m['stock'] as num?)?.toInt() ?? 0;
    final reorderPoint = (m['reorder_point'] as num?)?.toInt() ?? 3;

    return InventoryStockItem(
      productId: productId,
      productName: productName,
      category: m['category'] as String? ?? 'Sin categoría',
      productType: m['product_type'] as String? ?? 'good',
      usesBatches: usesBatches,
      stockControl: stockControl,
      unitCost: (m['unit_cost'] as num?)?.toDouble() ?? 0.0,
      salePrice: (m['sale_price'] as num?)?.toDouble() ?? 0.0,
      wholesalePrice: (m['wholesale_price'] as num?)?.toDouble(),
      wholesaleMinQty: (m['wholesale_min_qty'] as num?)?.toInt() ?? 1,
      variantId: variantId,
      sku: sku,
      barcode: barcode,
      attrsText: attrsText,
      imageUrl: imageUrl,
      reorderPoint: reorderPoint,
      stock: stock,
      batches: batches,
      isLowStock:
          m['is_low_stock'] as bool? ?? (stockControl && stock <= reorderPoint),
    );
  }

  InventoryBatchesPageBundle _parseBatchesBundle(
    Map<String, dynamic> map,
    int pageSize,
  ) {
    final metricsMap = Map<String, dynamic>.from(
      (map['metrics'] as Map?) ?? const {},
    );
    final metrics = InventoryBatchMetrics(
      totalBatches: (metricsMap['total_batches'] as num?)?.toInt() ?? 0,
      vencido: (metricsMap['vencido'] as num?)?.toInt() ?? 0,
      critico: (metricsMap['critico'] as num?)?.toInt() ?? 0,
      proximo: (metricsMap['proximo'] as num?)?.toInt() ?? 0,
      normal: (metricsMap['normal'] as num?)?.toInt() ?? 0,
      sinVencimiento: (metricsMap['sin_vencimiento'] as num?)?.toInt() ?? 0,
    );

    final totalCount = (map['total_count'] as num?)?.toInt() ?? 0;
    final totalPages = totalCount == 0 ? 1 : (totalCount / pageSize).ceil();
    final itemsList = (map['items'] as List? ?? const []);
    final items =
        itemsList.map((rawB) {
          final b = Map<String, dynamic>.from(rawB as Map);
          return InventoryBatchItem(
            id: b['id'] as String,
            batchNumber: b['batch_number'] as String? ?? 'DEFAULT',
            expiryDate: b['expiry_date'] as String?,
            availableQuantity: (b['available_quantity'] as num?)?.toInt() ?? 0,
            warehouseId: b['warehouse_id'] as String,
            warehouseName: b['warehouse_name'] as String?,
            supplierId: b['supplier_id'] as String?,
            supplierName: b['supplier_name'] as String?,
            variantId: b['variant_id'] as String,
            productId: b['product_id'] as String,
            productName: b['product_name'] as String?,
            variantAttrs: b['variant_attrs'] as String? ?? '',
            sku: b['sku'] as String?,
            barcode: b['barcode'] as String?,
            usesBatches: b['uses_batches'] as bool? ?? false,
            imageUrl: b['image_url'] as String?,
            status: b['status'] as String? ?? 'sin_vencimiento',
            daysRemaining: (b['days_remaining'] as num?)?.toInt(),
            computeStatus: b['status'] == null,
          );
        }).toList();

    return InventoryBatchesPageBundle(
      items: items,
      totalCount: totalCount,
      totalPages: totalPages,
      metrics: metrics,
    );
  }

  /// Fallback compatible previo al despliegue de la migración SQL.
  Future<InventoryStockPageBundle> _fallbackStockBundle({
    required int page,
    required int pageSize,
    required String search,
    required String categoryName,
    required String stockStatus,
    required String? warehouseId,
  }) async {
    final response = await _supabase
        .from('product_variants')
        .select('''
      id, sku, barcode, sale_price, unit_cost, wholesale_price, wholesale_min_quantity, reorder_point, created_at,
      variant_attribute_values(attribute_values(value)),
      products!inner(
        id, name, product_type, uses_batches, stock_control, is_active,
        categories(name),
        product_images(image_url, is_main, variant_id)
      ),
      warehouse_stock_batches(
        id, batch_number, expiry_date, available_quantity, warehouse_id, supplier_id,
        warehouses(name), suppliers(name)
      )
    ''')
        .eq('is_active', true)
        .eq('products.is_active', true)
        .order('created_at', ascending: false)
        .timeout(_timeout);

    int totalStock = 0;
    int lowStockCount = 0;
    int outOfStockCount = 0;
    double totalCost = 0.0;
    final allRows = (response as List);

    final List<InventoryStockItem> parsed = [];
    for (final rawVariant in allRows) {
      final variant = Map<String, dynamic>.from(rawVariant as Map);
      final prod = Map<String, dynamic>.from(variant['products'] as Map);
      final variantId = variant['id'] as String;
      final usesBatches = prod['uses_batches'] as bool? ?? false;
      final stockControl = prod['stock_control'] as bool? ?? true;
      final catName =
          (prod['categories'] as Map?)?['name'] as String? ?? 'Sin categoría';
      final unitCost = (variant['unit_cost'] as num?)?.toDouble() ?? 0.0;
      final salePrice = (variant['sale_price'] as num?)?.toDouble() ?? 0.0;
      final wholesalePrice = (variant['wholesale_price'] as num?)?.toDouble();
      final wholesaleMinQty =
          (variant['wholesale_min_quantity'] as num?)?.toInt() ?? 1;
      final reorderPoint = (variant['reorder_point'] as num?)?.toInt() ?? 3;

      final vavList =
          variant['variant_attribute_values'] as List<dynamic>? ?? const [];
      final attrValues = <String>[];
      for (final vav in vavList) {
        final av = (vav as Map)['attribute_values'] as Map?;
        if (av != null && av['value'] != null) {
          attrValues.add(av['value'].toString());
        }
      }
      final attrsText = attrValues.join(' · ');

      final imagesList = prod['product_images'] as List<dynamic>? ?? const [];
      String? finalImageUrl;
      if (imagesList.isNotEmpty) {
        final variantImage = imagesList
            .map((e) => Map<String, dynamic>.from(e as Map))
            .firstWhere(
              (img) => img['variant_id'] == variantId,
              orElse: () => <String, dynamic>{},
            );
        if (variantImage['image_url'] != null) {
          finalImageUrl = variantImage['image_url'] as String;
        } else {
          final mainImage = imagesList
              .map((e) => Map<String, dynamic>.from(e as Map))
              .firstWhere(
                (img) => img['is_main'] == true,
                orElse:
                    () => Map<String, dynamic>.from(imagesList.first as Map),
              );
          finalImageUrl = mainImage['image_url'] as String?;
        }
      }

      final batchesRaw =
          variant['warehouse_stock_batches'] as List? ?? const [];
      final batches =
          batchesRaw
              .map((b) => Map<String, dynamic>.from(b as Map))
              .where((b) {
                final qty = (b['available_quantity'] as num?)?.toInt() ?? 0;
                if (qty <= 0) return false;
                if (warehouseId != null && warehouseId.isNotEmpty) {
                  return b['warehouse_id'] == warehouseId;
                }
                return true;
              })
              .map((m) {
                final wh = m['warehouses'] as Map?;
                final sup = m['suppliers'] as Map?;
                return InventoryBatchItem(
                  id: m['id'] as String,
                  batchNumber: m['batch_number'] as String? ?? 'DEFAULT',
                  expiryDate: m['expiry_date'] as String?,
                  availableQuantity:
                      (m['available_quantity'] as num?)?.toInt() ?? 0,
                  warehouseId: m['warehouse_id'] as String,
                  warehouseName: wh?['name'] as String?,
                  supplierId: m['supplier_id'] as String?,
                  supplierName: sup?['name'] as String?,
                  variantId: variantId,
                  productId: prod['id'] as String,
                  productName: prod['name'] as String?,
                  variantAttrs: attrsText,
                  sku: variant['sku'] as String?,
                  barcode: variant['barcode'] as String?,
                  usesBatches: usesBatches,
                  imageUrl: finalImageUrl,
                );
              })
              .toList();

      final stock =
          stockControl
              ? batches.fold<int>(0, (s, b) => s + b.availableQuantity)
              : 0;

      if (stockControl) {
        if (stock > 0) {
          totalStock += stock;
          totalCost += stock * unitCost;
        }
        if (stock <= reorderPoint) lowStockCount++;
        if (stock <= 0) outOfStockCount++;
      }

      parsed.add(
        InventoryStockItem(
          productId: prod['id'] as String,
          productName: prod['name'] as String? ?? '',
          category: catName,
          productType: prod['product_type'] as String? ?? 'good',
          usesBatches: usesBatches,
          stockControl: stockControl,
          unitCost: unitCost,
          salePrice: salePrice,
          wholesalePrice: wholesalePrice,
          wholesaleMinQty: wholesaleMinQty,
          variantId: variantId,
          sku: variant['sku'] as String?,
          barcode: variant['barcode'] as String?,
          attrsText: attrsText,
          imageUrl: finalImageUrl,
          reorderPoint: reorderPoint,
          stock: stock,
          batches: batches,
          isLowStock: stockControl && stock <= reorderPoint,
        ),
      );
    }

    final cleanSearch = search.trim().toLowerCase();
    final cleanStatus = stockStatus.trim().toLowerCase();
    final filtered =
        parsed.where((item) {
          if (cleanSearch.isNotEmpty) {
            final matchesSearch =
                item.productName.toLowerCase().contains(cleanSearch) ||
                (item.sku?.toLowerCase().contains(cleanSearch) ?? false) ||
                (item.barcode?.toLowerCase().contains(cleanSearch) ?? false) ||
                item.category.toLowerCase().contains(cleanSearch);
            if (!matchesSearch) return false;
          }
          if (categoryName != 'Todos' && categoryName.isNotEmpty) {
            if (item.category != categoryName) return false;
          }
          if (cleanStatus == 'low_stock' ||
              cleanStatus == 'bajo_stock' ||
              cleanStatus == 'bajo stock') {
            return item.stockControl && item.stock <= item.reorderPoint;
          }
          if (cleanStatus == 'out_of_stock' ||
              cleanStatus == 'agotado' ||
              cleanStatus == 'agotados') {
            return item.stockControl && item.stock <= 0;
          }
          if (cleanStatus == 'in_stock' ||
              cleanStatus == 'con_stock' ||
              cleanStatus == 'disponible') {
            return !item.stockControl || item.stock > 0;
          }
          return true;
        }).toList();

    final totalCount = filtered.length;
    final totalPages = totalCount == 0 ? 1 : (totalCount / pageSize).ceil();
    final from = (page * pageSize).clamp(0, totalCount);
    final to = (from + pageSize).clamp(0, totalCount);

    return InventoryStockPageBundle(
      items: filtered.sublist(from, to),
      totalCount: totalCount,
      totalPages: totalPages,
      metrics: InventoryStockMetrics(
        totalVariants: parsed.length,
        totalStock: totalStock,
        lowStockCount: lowStockCount,
        outOfStockCount: outOfStockCount,
        totalCost: totalCost,
      ),
    );
  }

  /// Fallback consistente para Lotes (incluye `sin_vencimiento` y activos).
  Future<InventoryBatchesPageBundle> _fallbackBatchesBundle({
    required int page,
    required int pageSize,
    required String search,
    required String statusFilter,
    required String? warehouseId,
  }) async {
    var query = _supabase
        .from('warehouse_stock_batches')
        .select('''
      id, batch_number, expiry_date, available_quantity, warehouse_id, supplier_id, variant_id, product_id, created_at,
      warehouses(name),
      suppliers(name),
      products!inner(
        id, name, uses_batches, is_active,
        product_images(image_url, is_main, variant_id)
      ),
      product_variants!inner(
        id, sku, barcode, is_active,
        variant_attribute_values(attribute_values(value))
      )
    ''')
        .gt('available_quantity', 0)
        .eq('products.is_active', true)
        .eq('product_variants.is_active', true);

    if (warehouseId != null && warehouseId.isNotEmpty) {
      query = query.eq('warehouse_id', warehouseId);
    }

    final response = await query
        .order('expiry_date', ascending: true, nullsFirst: false)
        .order('created_at', ascending: false)
        .timeout(_timeout);

    final cleanSearch = search.trim().toLowerCase();
    final cleanStatus = statusFilter.trim().toLowerCase();

    final allItems = <InventoryBatchItem>[];
    for (final raw in (response as List)) {
      final m = Map<String, dynamic>.from(raw as Map);
      final prod = Map<String, dynamic>.from(m['products'] as Map);
      final variant = Map<String, dynamic>.from(m['product_variants'] as Map);
      final variantId = m['variant_id'] as String;
      final productName = prod['name'] as String? ?? '';
      final sku = variant['sku'] as String?;
      final barcode = variant['barcode'] as String?;
      final batchNumber = m['batch_number'] as String? ?? 'DEFAULT';

      if (cleanSearch.isNotEmpty) {
        final match =
            productName.toLowerCase().contains(cleanSearch) ||
            (sku?.toLowerCase().contains(cleanSearch) ?? false) ||
            (barcode?.toLowerCase().contains(cleanSearch) ?? false) ||
            batchNumber.toLowerCase().contains(cleanSearch);
        if (!match) continue;
      }

      final imagesList = prod['product_images'] as List<dynamic>? ?? const [];
      String? finalImageUrl;
      if (imagesList.isNotEmpty) {
        final variantImage = imagesList
            .map((e) => Map<String, dynamic>.from(e as Map))
            .firstWhere(
              (img) => img['variant_id'] == variantId,
              orElse: () => <String, dynamic>{},
            );
        if (variantImage['image_url'] != null) {
          finalImageUrl = variantImage['image_url'] as String;
        } else {
          final mainImage = imagesList
              .map((e) => Map<String, dynamic>.from(e as Map))
              .firstWhere(
                (img) => img['is_main'] == true,
                orElse:
                    () => Map<String, dynamic>.from(imagesList.first as Map),
              );
          finalImageUrl = mainImage['image_url'] as String?;
        }
      }

      final vavList =
          variant['variant_attribute_values'] as List<dynamic>? ?? const [];
      final attrValues = <String>[];
      for (final vav in vavList) {
        final av = (vav as Map)['attribute_values'] as Map?;
        if (av != null && av['value'] != null) {
          attrValues.add(av['value'].toString());
        }
      }

      final wh = m['warehouses'] as Map?;
      final sup = m['suppliers'] as Map?;

      allItems.add(
        InventoryBatchItem(
          id: m['id'] as String,
          batchNumber: batchNumber,
          expiryDate: m['expiry_date'] as String?,
          availableQuantity: (m['available_quantity'] as num?)?.toInt() ?? 0,
          warehouseId: m['warehouse_id'] as String,
          warehouseName: wh?['name'] as String?,
          supplierId: m['supplier_id'] as String?,
          supplierName: sup?['name'] as String?,
          variantId: variantId,
          productId: m['product_id'] as String,
          productName: productName,
          variantAttrs: attrValues.join(' · '),
          sku: sku,
          barcode: barcode,
          usesBatches: prod['uses_batches'] as bool? ?? false,
          imageUrl: finalImageUrl,
        ),
      );
    }

    int cVencido = 0;
    int cCritico = 0;
    int cProximo = 0;
    int cNormal = 0;
    int cSinVencimiento = 0;

    for (final item in allItems) {
      switch (item.status) {
        case 'vencido':
          cVencido++;
          break;
        case 'critico':
          cCritico++;
          break;
        case 'proximo':
          cProximo++;
          break;
        case 'normal':
          cNormal++;
          break;
        default:
          cSinVencimiento++;
      }
    }

    final normalizedFilter =
        cleanStatus == 'sin_fecha' ? 'sin_vencimiento' : cleanStatus;
    final filtered =
        (normalizedFilter.isEmpty ||
                normalizedFilter == 'all' ||
                normalizedFilter == 'todos')
            ? allItems
            : allItems.where((b) => b.status == normalizedFilter).toList();

    final totalCount = filtered.length;
    final totalPages = totalCount == 0 ? 1 : (totalCount / pageSize).ceil();
    final from = (page * pageSize).clamp(0, totalCount);
    final to = (from + pageSize).clamp(0, totalCount);

    return InventoryBatchesPageBundle(
      items: filtered.sublist(from, to),
      totalCount: totalCount,
      totalPages: totalPages,
      metrics: InventoryBatchMetrics(
        totalBatches: allItems.length,
        vencido: cVencido,
        critico: cCritico,
        proximo: cProximo,
        normal: cNormal,
        sinVencimiento: cSinVencimiento,
      ),
    );
  }

  Future<List<InventoryStockItem>> _fallbackExport({
    String? warehouseId,
  }) async {
    const chunkSize = 1000;
    int from = 0;
    bool hasMore = true;
    final List<InventoryStockItem> result = [];

    while (hasMore) {
      final chunk = await _supabase
          .from('product_variants')
          .select('''
        id, sku, barcode, sale_price, unit_cost, wholesale_price, wholesale_min_quantity, reorder_point,
        variant_attribute_values(attribute_values(value)),
        products!inner(
          id, name, product_type, uses_batches, stock_control, is_active,
          categories(name)
        ),
        warehouse_stock_batches(
          id, batch_number, expiry_date, available_quantity, warehouse_id, supplier_id,
          warehouses(name), suppliers(name)
        )
      ''')
          .eq('is_active', true)
          .eq('products.is_active', true)
          .order('created_at', ascending: false)
          .range(from, from + chunkSize - 1)
          .timeout(_timeout);

      final chunkList = chunk as List;
      for (final rawVariant in chunkList) {
        final variant = Map<String, dynamic>.from(rawVariant as Map);
        final prod = Map<String, dynamic>.from(variant['products'] as Map);
        final variantId = variant['id'] as String;
        final usesBatches = prod['uses_batches'] as bool? ?? false;
        final stockControl = prod['stock_control'] as bool? ?? true;
        final catName =
            (prod['categories'] as Map?)?['name'] as String? ?? 'Sin categoría';
        final vavList =
            variant['variant_attribute_values'] as List<dynamic>? ?? const [];
        final attrs = <String>[];
        for (final av in vavList) {
          final val = (av as Map)['attribute_values']?['value'] as String?;
          if (val != null && val.isNotEmpty) attrs.add(val);
        }
        final attrsText = attrs.join(' / ');
        final batchesRaw =
            variant['warehouse_stock_batches'] as List? ?? const [];
        final batches =
            batchesRaw
                .map((b) => Map<String, dynamic>.from(b as Map))
                .where((b) {
                  final qty = (b['available_quantity'] as num?)?.toInt() ?? 0;
                  if (qty <= 0) return false;
                  if (warehouseId != null && warehouseId.isNotEmpty) {
                    return b['warehouse_id'] == warehouseId;
                  }
                  return true;
                })
                .map((m) {
                  final wh = m['warehouses'] as Map?;
                  final sup = m['suppliers'] as Map?;
                  return InventoryBatchItem(
                    id: m['id'] as String,
                    batchNumber: m['batch_number'] as String? ?? 'DEFAULT',
                    expiryDate: m['expiry_date'] as String?,
                    availableQuantity:
                        (m['available_quantity'] as num?)?.toInt() ?? 0,
                    warehouseId: m['warehouse_id'] as String,
                    warehouseName: wh?['name'] as String?,
                    supplierId: m['supplier_id'] as String?,
                    supplierName: sup?['name'] as String?,
                    variantId: variantId,
                    productId: prod['id'] as String,
                    productName: prod['name'] as String?,
                    variantAttrs: attrsText,
                    sku: variant['sku'] as String?,
                    barcode: variant['barcode'] as String?,
                    usesBatches: usesBatches,
                  );
                })
                .toList();

        final stock =
            stockControl
                ? batches.fold<int>(0, (s, b) => s + b.availableQuantity)
                : 0;
        final reorderPoint = (variant['reorder_point'] as num?)?.toInt() ?? 3;

        result.add(
          InventoryStockItem(
            productId: prod['id'] as String,
            productName: prod['name'] as String? ?? '',
            category: catName,
            productType: prod['product_type'] as String? ?? 'good',
            usesBatches: usesBatches,
            stockControl: stockControl,
            unitCost: (variant['unit_cost'] as num?)?.toDouble() ?? 0.0,
            salePrice: (variant['sale_price'] as num?)?.toDouble() ?? 0.0,
            wholesalePrice: (variant['wholesale_price'] as num?)?.toDouble(),
            wholesaleMinQty:
                (variant['wholesale_min_quantity'] as num?)?.toInt() ?? 0,
            variantId: variantId,
            sku: variant['sku'] as String?,
            barcode: variant['barcode'] as String?,
            attrsText: attrsText,
            imageUrl: null,
            reorderPoint: reorderPoint,
            stock: stock,
            batches: batches,
            isLowStock: stockControl && stock <= reorderPoint,
          ),
        );
      }

      if (chunkList.length < chunkSize) {
        hasMore = false;
      } else {
        from += chunkSize;
      }
    }
    return result;
  }
}
