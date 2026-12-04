import 'dart:collection';
import 'dart:math';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/financial/data/models/financial_account_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_item_model.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_orders_page_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _PurchaseOrdersCacheEntry {
  final PurchaseOrdersPageEntity page;
  final DateTime timestamp;

  const _PurchaseOrdersCacheEntry({
    required this.page,
    required this.timestamp,
  });

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 2);
}

class _OrderItemsCacheEntry {
  final List<PurchaseOrderItemEntity> items;
  final DateTime timestamp;

  const _OrderItemsCacheEntry({required this.items, required this.timestamp});

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 5);
}

@LazySingleton(as: PurchaseOrdersRepository)
class PurchaseOrdersRepositoryImpl implements PurchaseOrdersRepository {
  static const String _tag = 'PURCHASE_ORDERS_REPO';
  static const int _maxOrdersCacheEntries = 15;
  static const int _maxItemsCacheEntries = 20;
  static const Duration _catalogsTtl = Duration(minutes: 5);

  final SupabaseClient _supabase = Supabase.instance.client;

  // Cachés L1 acotados en RAM para dispositivos de gama baja
  final LinkedHashMap<String, _PurchaseOrdersCacheEntry> _ordersCache =
      LinkedHashMap();
  final LinkedHashMap<String, _OrderItemsCacheEntry> _itemsCache =
      LinkedHashMap();

  Map<String, dynamic>? _catalogsCache;
  DateTime? _catalogsTimestamp;

  static bool _isMissingRpc(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  @override
  Map<String, dynamic>? getCachedFormCatalogs() {
    if (_catalogsCache != null && _catalogsTimestamp != null) {
      if (DateTime.now().difference(_catalogsTimestamp!) < _catalogsTtl) {
        return _catalogsCache;
      }
      _catalogsCache = null;
      _catalogsTimestamp = null;
    }
    return null;
  }

  @override
  List<PurchaseOrderItemEntity>? getCachedOrderItems(String poId) {
    final entry = _itemsCache[poId];
    if (entry == null) return null;
    if (entry.isExpired) {
      _itemsCache.remove(poId);
      return null;
    }
    _itemsCache.remove(poId);
    _itemsCache[poId] = entry;
    return entry.items;
  }

  void _putOrdersCache(String key, PurchaseOrdersPageEntity page) {
    _ordersCache.remove(key);
    if (_ordersCache.length >= _maxOrdersCacheEntries) {
      _ordersCache.remove(_ordersCache.keys.first);
    }
    _ordersCache[key] = _PurchaseOrdersCacheEntry(
      page: page,
      timestamp: DateTime.now(),
    );
  }

  void _putItemsCache(String poId, List<PurchaseOrderItemEntity> items) {
    final frozen = List<PurchaseOrderItemEntity>.unmodifiable(items);
    _itemsCache.remove(poId);
    if (_itemsCache.length >= _maxItemsCacheEntries) {
      _itemsCache.remove(_itemsCache.keys.first);
    }
    _itemsCache[poId] = _OrderItemsCacheEntry(
      items: frozen,
      timestamp: DateTime.now(),
    );
  }

  void _invalidateOrdersCache() {
    _ordersCache.clear();
  }

  void _invalidateCatalogsCache() {
    _catalogsCache = null;
    _catalogsTimestamp = null;
  }

  @override
  void invalidateCaches() {
    _ordersCache.clear();
    _itemsCache.clear();
    _invalidateCatalogsCache();
  }

  List<Map<String, dynamic>> _serializeItemsForRpc(List<dynamic> items) {
    return items.map((item) {
      final rawVariantId = item.variantId?.toString().trim();
      final safeVariantId =
          (rawVariantId != null && rawVariantId.isNotEmpty)
              ? rawVariantId
              : null;
      final dynamic rawExpiry = item.expiryDate;
      final String? expiryStr =
          rawExpiry is DateTime
              ? rawExpiry.toIso8601String().split('T').first
              : null;
      final String? rawBatch = item.batchNumber?.toString().trim();
      return <String, dynamic>{
        'product_id': item.productId,
        'variant_id': safeVariantId,
        'quantity': item.quantity,
        'unit_cost': item.unitCost,
        'batch_number':
            (rawBatch == null || rawBatch.isEmpty) ? 'DEFAULT' : rawBatch,
        'expiry_date': expiryStr,
      };
    }).toList();
  }

  @override
  Future<Either<Failure, Map<String, dynamic>?>> getPurchaseOrderById(
    String poId,
  ) async {
    try {
      final poResp =
          await _supabase
              .from('purchase_orders')
              .select('''
                id, created_at, supplier_id, supplier_name, warehouse_id,
                status, total_amount, payment_method, payment_status,
                amount_paid, due_date, discount_amount, tax_amount,
                document_date, document_type, document_number, notes, updated_at,
                currency_code, exchange_rate, total_amount_base,
                subtotal_amount_base, tax_amount_base,
                suppliers!left(name),
                warehouses!left(name),
                purchase_order_items(count)
              ''')
              .eq('id', poId)
              .maybeSingle();
      return Right(poResp != null ? Map<String, dynamic>.from(poResp) : null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'getPurchaseOrderById PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'getPurchaseOrderById error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, PurchaseOrdersPageEntity>> fetchOrders({
    required int page,
    required int pageSize,
    String searchText = '',
    String statusFilter = 'Todos',
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
    bool sortAscending = false,
    bool forceRefresh = false,
  }) async {
    final cleanWh =
        (warehouseFilter == null ||
                warehouseFilter.isEmpty ||
                warehouseFilter.toUpperCase() == 'TODOS')
            ? null
            : warehouseFilter;
    final cleanStatus = statusFilter == 'Todos' ? null : statusFilter;

    final cacheKey =
        '${page}_${pageSize}_${searchText}_${statusFilter}_${cleanWh ?? 'ALL'}_${startDate?.toIso8601String()}_${endDate?.toIso8601String()}_${sortBy}_$sortAscending';

    if (!forceRefresh && _ordersCache.containsKey(cacheKey)) {
      final cached = _ordersCache[cacheKey]!;
      if (!cached.isExpired) {
        _ordersCache.remove(cacheKey);
        _ordersCache[cacheKey] = cached;
        return Right(cached.page);
      }
      _ordersCache.remove(cacheKey);
    }

    final dateFromUtc =
        startDate != null
            ? DateTime(
              startDate.year,
              startDate.month,
              startDate.day,
            ).toUtc().toIso8601String()
            : null;
    final dateToUtc =
        endDate != null
            ? DateTime(
              endDate.year,
              endDate.month,
              endDate.day,
              23,
              59,
              59,
              999,
            ).toUtc().toIso8601String()
            : null;

    try {
      final rpcRes = await _supabase.rpc(
        'get_purchase_orders_page_rpc',
        params: {
          'p_limit': pageSize,
          'p_offset': page * pageSize,
          'p_search': searchText.trim(),
          'p_status': cleanStatus,
          'p_warehouse_name': cleanWh,
          'p_start_date': dateFromUtc,
          'p_end_date': dateToUtc,
          'p_sort_by': sortBy,
          'p_sort_asc': sortAscending,
        },
      );

      final payload = Map<String, dynamic>.from(rpcRes as Map);
      final rawList = payload['data'] as List<dynamic>? ?? const [];
      final orders =
          rawList
              .map(
                (e) => PurchaseOrderModel.fromMap(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();

      final resultPage = PurchaseOrdersPageEntity(
        orders: orders,
        totalCount: (payload['total_count'] as num?)?.toInt() ?? 0,
        totalAmount: (payload['total_amount'] as num?)?.toDouble() ?? 0.0,
        pendingCount: (payload['pending_count'] as num?)?.toInt() ?? 0,
        totalDebt: (payload['total_debt'] as num?)?.toDouble() ?? 0.0,
      );

      _putOrdersCache(cacheKey, resultPage);
      return Right(resultPage);
    } on PostgrestException catch (e, st) {
      if (_isMissingRpc(e)) {
        LoggerService.w(
          'get_purchase_orders_page_rpc no instalada; usando fallback PostgREST.',
          tag: _tag,
          error: e,
          stackTrace: st,
        );
        return _fetchOrdersFallback(
          cacheKey: cacheKey,
          page: page,
          pageSize: pageSize,
          searchText: searchText,
          statusFilter: statusFilter,
          warehouseFilter: cleanWh,
          dateFromUtc: dateFromUtc,
          dateToUtc: dateToUtc,
        );
      }
      LoggerService.e(
        'fetchOrders PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'fetchOrders unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, PurchaseOrdersPageEntity>> _fetchOrdersFallback({
    required String cacheKey,
    required int page,
    required int pageSize,
    required String searchText,
    required String statusFilter,
    required String? warehouseFilter,
    required String? dateFromUtc,
    required String? dateToUtc,
  }) async {
    try {
      final start = page * pageSize;
      final end = start + pageSize - 1;
      final warehouseJoin =
          warehouseFilter != null
              ? 'warehouses!inner(name)'
              : 'warehouses!left(name)';

      var query = _supabase.from('purchase_orders').select('''
            id, created_at, supplier_id, supplier_name, warehouse_id,
            status, total_amount, payment_method, payment_status,
            amount_paid, due_date, discount_amount, tax_amount,
            document_date, document_type, document_number, notes,
            currency_code, exchange_rate, total_amount_base, subtotal_amount_base, tax_amount_base,
            suppliers!left(name),
            $warehouseJoin,
            purchase_order_items(count)
          ''');

      if (statusFilter != 'Todos') {
        query = query.eq('status', statusFilter);
      }
      if (warehouseFilter != null) {
        query = query.eq('warehouses.name', warehouseFilter);
      }
      if (dateFromUtc != null) {
        query = query.gte('created_at', dateFromUtc);
      }
      if (dateToUtc != null) {
        query = query.lte('created_at', dateToUtc);
      }

      if (searchText.trim().isNotEmpty) {
        final clean = searchText.replaceAll('#', '').trim();
        final txt = '%$clean%';
        final isFullUuid = RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(clean);
        final isShortUuid = RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(clean);

        if (isFullUuid) {
          query = query.or(
            'id.eq.$clean,supplier_name.ilike.$txt,document_number.ilike.$txt,notes.ilike.$txt',
          );
        } else if (isShortUuid) {
          final minUuid = '${clean.toLowerCase()}-0000-0000-0000-000000000000';
          final maxUuid = '${clean.toLowerCase()}-ffff-ffff-ffff-ffffffffffff';
          query = query.or(
            'and(id.gte.$minUuid,id.lte.$maxUuid),supplier_name.ilike.$txt,document_number.ilike.$txt,notes.ilike.$txt',
          );
        } else {
          query = query.or(
            'supplier_name.ilike.$txt,document_number.ilike.$txt,notes.ilike.$txt',
          );
        }
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(start, end)
          .count(CountOption.exact);

      final dataList =
          (response.data as List)
              .map(
                (e) => PurchaseOrderModel.fromMap(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();

      double pageAmount = 0.0;
      int pagePending = 0;
      double pageDebt = 0.0;
      for (final o in dataList) {
        if (o.status != 'CANCELLED') {
          pageAmount +=
              o.totalAmountBase > 0 ? o.totalAmountBase : o.totalAmount;
          final remaining = o.totalAmount - o.amountPaid;
          if (remaining > 0) pageDebt += remaining * o.exchangeRate;
        }
        if (o.status == 'PENDING' || o.status == 'PARTIAL') {
          pagePending++;
        }
      }

      final resultPage = PurchaseOrdersPageEntity(
        orders: dataList,
        totalCount: response.count,
        totalAmount: pageAmount,
        pendingCount: pagePending,
        totalDebt: pageDebt,
      );

      _putOrdersCache(cacheKey, resultPage);
      return Right(resultPage);
    } catch (e, st) {
      LoggerService.e(
        '_fetchOrdersFallback error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<PurchaseOrderItemEntity>>> fetchOrderItems(
    String poId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = getCachedOrderItems(poId);
      if (cached != null) return Right(cached);
    }

    try {
      final response = await _supabase.rpc(
        'get_purchase_order_items_details',
        params: {'p_order_id': poId},
      );

      final rows = response as List;
      if (rows.isEmpty) {
        _putItemsCache(poId, const []);
        return const Right([]);
      }

      final list =
          rows.map((r) {
            return PurchaseOrderItemModel(
              productId: r['product_id'] as String? ?? '',
              variantId: r['variant_id'] as String? ?? '',
              productName: r['product_name'] as String? ?? 'Producto',
              variantAttrs: r['variant_attrs'] as String? ?? 'Única',
              sku: r['sku'] as String?,
              quantityOrdered:
                  (r['quantity_ordered'] as num?)?.toDouble() ?? 0.0,
              quantityReceived:
                  (r['quantity_received'] as num?)?.toDouble() ?? 0.0,
              unitCost: (r['unit_cost'] as num?)?.toDouble() ?? 0.0,
              batchNumber: r['batch_number'] as String? ?? 'DEFAULT',
              expiryDate:
                  r['expiry_date'] != null
                      ? DateTime.tryParse(r['expiry_date'] as String)
                      : null,
              usesBatches: r['uses_batches'] as bool? ?? false,
              imageUrl: r['image_url'] as String?,
            );
          }).toList();

      _putItemsCache(poId, list);
      return Right(list);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'fetchOrderItems PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'fetchOrderItems fatal error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateOrderStatus(
    String poId,
    String status,
  ) async {
    try {
      if (status == 'CANCELLED') {
        final currentUser = _supabase.auth.currentUser;
        String? profileId;
        if (currentUser != null) {
          final profile =
              await _supabase
                  .from('profiles')
                  .select('id')
                  .eq('auth_user_id', currentUser.id)
                  .maybeSingle();
          profileId = profile?['id'] as String?;
        }

        final res = await _supabase.rpc(
          'cancel_purchase_order_rpc',
          params: {'p_purchase_order_id': poId, 'p_profile_id': profileId},
        );

        if (res is Map && res['success'] == false) {
          return Left(
            ServerFailure(
              message:
                  res['error']?.toString() ??
                  'Error al anular la orden de compra.',
            ),
          );
        }
        _invalidateOrdersCache();
        _itemsCache.remove(poId);
        _invalidateCatalogsCache();
        return const Right(null);
      }

      await _supabase
          .from('purchase_orders')
          .update({
            'status': status,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', poId);
      _invalidateOrdersCache();
      _itemsCache.remove(poId);
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'updateOrderStatus PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updateOrderStatus error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> createPurchaseOrder({
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required String? accountId,
    required String? activeShiftId,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
    String currencyCode = 'PEN',
    double exchangeRate = 1.0,
    String? idempotencyKey,
  }) async {
    try {
      final itemsJson = _serializeItemsForRpc(items);
      final baseParams = <String, dynamic>{
        'p_supplier_id': supplierId,
        'p_supplier_name': supplierName,
        'p_warehouse_id': warehouseId,
        'p_total_amount': totalAmount,
        'p_payment_method': paymentMode,
        'p_payment_status': paymentStatus,
        'p_account_id': accountId,
        'p_active_shift_id': activeShiftId,
        'p_due_date': dueDate?.toIso8601String().split('T').first,
        'p_document_date': documentDate?.toIso8601String().split('T').first,
        'p_document_type': documentType,
        'p_document_number': documentNumber,
        'p_notes': notes,
        'p_profile_id': null,
        'p_items': itemsJson,
        'p_currency_code': currencyCode,
        'p_exchange_rate': exchangeRate,
      };

      dynamic rpcRes;
      try {
        rpcRes = await _supabase.rpc(
          'create_purchase_order_rpc',
          params: {
            ...baseParams,
            if (idempotencyKey != null) 'p_idempotency_key': idempotencyKey,
          },
        );
      } on PostgrestException catch (e, st) {
        if (!_isMissingRpc(e) || idempotencyKey == null) rethrow;
        LoggerService.w(
          'create_purchase_order_rpc legada (17 args) detectada; reintentando sin p_idempotency_key.',
          tag: _tag,
          error: e,
          stackTrace: st,
        );
        rpcRes = await _supabase.rpc(
          'create_purchase_order_rpc',
          params: baseParams,
        );
      }

      if (rpcRes != null && rpcRes is Map) {
        final isSuccess = rpcRes['success'] as bool? ?? false;
        if (isSuccess) {
          _invalidateOrdersCache();
          _invalidateCatalogsCache();
          return const Right(null);
        } else if (rpcRes['error'] != null) {
          return Left(ServerFailure(message: rpcRes['error'].toString()));
        }
      }
      return const Left(
        ServerFailure(
          message:
              'El servidor rechazó la creación de la orden (respuesta no confirmada).',
        ),
      );
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'createPurchaseOrder PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'createPurchaseOrder unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> updatePurchaseOrder({
    required String orderId,
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
  }) async {
    try {
      final rpcRes = await _supabase.rpc(
        'update_purchase_order_rpc',
        params: {
          'p_order_id': orderId,
          'p_supplier_id': supplierId,
          'p_warehouse_id': warehouseId,
          'p_items': _serializeItemsForRpc(items),
          'p_due_date': dueDate?.toIso8601String(),
          'p_payment_mode': paymentMode,
          'p_payment_status': paymentStatus,
          'p_document_type': documentType,
          'p_document_number': documentNumber,
          'p_document_date': documentDate?.toIso8601String(),
          'p_notes': notes,
        },
      );

      if (rpcRes is Map) {
        if (rpcRes['success'] == true) {
          _invalidateOrdersCache();
          _itemsCache.remove(orderId);
          _invalidateCatalogsCache();
          return const Right(null);
        }
        return Left(
          ServerFailure(
            message:
                rpcRes['error']?.toString() ??
                'Error al actualizar la orden de compra.',
          ),
        );
      }

      return const Left(
        ServerFailure(
          message: 'Respuesta inesperada al actualizar la orden de compra.',
        ),
      );
    } on PostgrestException catch (e, st) {
      if (_isMissingRpc(e)) {
        LoggerService.w(
          'update_purchase_order_rpc no instalada; usando fallback legacy.',
          tag: _tag,
          error: e,
          stackTrace: st,
        );
        return _updatePurchaseOrderLegacy(
          orderId: orderId,
          supplierId: supplierId,
          supplierName: supplierName,
          warehouseId: warehouseId,
          items: items,
          totalAmount: totalAmount,
          paymentMode: paymentMode,
          paymentStatus: paymentStatus,
          dueDate: dueDate,
          documentDate: documentDate,
          documentType: documentType,
          documentNumber: documentNumber,
          notes: notes,
        );
      }
      LoggerService.e(
        'updatePurchaseOrder PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updatePurchaseOrder unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, void>> _updatePurchaseOrderLegacy({
    required String orderId,
    required String supplierId,
    required String supplierName,
    required String warehouseId,
    required List<dynamic> items,
    required double totalAmount,
    required String paymentMode,
    required String paymentStatus,
    required DateTime? dueDate,
    required DateTime? documentDate,
    required String documentType,
    required String? documentNumber,
    required String? notes,
  }) async {
    try {
      final currentPo =
          await _supabase
              .from('purchase_orders')
              .select(
                'id, status, amount_paid, payment_method, supplier_id, total_amount',
              )
              .eq('id', orderId)
              .maybeSingle();

      if (currentPo == null) {
        return const Left(
          ServerFailure(message: 'La orden de compra no existe.'),
        );
      }

      final status = currentPo['status']?.toString().toUpperCase();
      final amountPaid = (currentPo['amount_paid'] as num?)?.toDouble() ?? 0.0;
      if (status != 'PENDING' || amountPaid > 0) {
        return const Left(
          ServerFailure(
            message:
                'Solo se pueden editar órdenes en estado PENDIENTE y sin pagos registrados.',
          ),
        );
      }

      final itemsCheck = await _supabase
          .from('purchase_order_items')
          .select('quantity_received')
          .eq('purchase_order_id', orderId);

      final hasReceived = (itemsCheck as List).any((it) {
        final qr = (it['quantity_received'] as num?)?.toDouble() ?? 0.0;
        return qr > 0;
      });
      if (hasReceived) {
        return const Left(
          ServerFailure(
            message:
                'No se puede editar una orden que ya tiene mercadería recibida.',
          ),
        );
      }

      await _supabase
          .from('purchase_orders')
          .update({
            'supplier_id': supplierId,
            'supplier_name': supplierName,
            'warehouse_id': warehouseId,
            'total_amount': totalAmount,
            'payment_method': paymentMode,
            'payment_status': paymentStatus,
            'due_date': dueDate?.toIso8601String().split('T').first,
            'document_date': documentDate?.toIso8601String().split('T').first,
            'document_type': documentType,
            'document_number': documentNumber,
            'notes': notes,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', orderId);

      await _supabase
          .from('purchase_order_items')
          .delete()
          .eq('purchase_order_id', orderId);

      final itemsToInsert =
          items.map((item) {
            final rawVariantId = item.variantId?.toString().trim();
            final safeVariantId =
                (rawVariantId != null && rawVariantId.isNotEmpty)
                    ? rawVariantId
                    : null;
            final subtotal =
                (item.quantity as num).toDouble() *
                (item.unitCost as num).toDouble();
            final expDate = item.expiryDate;
            final expDateStr =
                (expDate is DateTime)
                    ? expDate.toIso8601String().split('T').first
                    : null;

            return {
              'purchase_order_id': orderId,
              'product_id': item.productId,
              'variant_id': safeVariantId,
              'quantity_ordered': item.quantity,
              'quantity_received': 0.0,
              'unit_cost': item.unitCost,
              'net_cost': item.unitCost,
              'subtotal': subtotal,
              'batch_number': item.batchNumber ?? 'DEFAULT',
              'expiry_date': expDateStr,
            };
          }).toList();

      await _supabase.from('purchase_order_items').insert(itemsToInsert);

      _invalidateOrdersCache();
      _itemsCache.remove(orderId);
      _invalidateCatalogsCache();
      return const Right(null);
    } catch (e, st) {
      LoggerService.e(
        '_updatePurchaseOrderLegacy error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> receiveOrderItems({
    required String poId,
    required List<Map<String, dynamic>> receivedItems,
    required String warehouseId,
  }) async {
    try {
      final itemsPayload =
          receivedItems.map((pItem) {
            return {
              'receiveQty': (pItem['receiveQty'] as num).toDouble(),
              'fullyReceived': pItem['fullyReceived'] as bool? ?? false,
              'product_id': pItem['product_id'],
              'variant_id': pItem['variant_id'],
              'uses_batches': pItem['uses_batches'] as bool? ?? false,
              'batch_number': pItem['batch_number'],
              'expiry_date': pItem['expiry_date'],
            };
          }).toList();

      final response = await _supabase.rpc(
        'rpc_receive_purchase_order_items',
        params: {
          'p_order_id': poId,
          'p_warehouse_id': warehouseId,
          'p_items': itemsPayload,
        },
      );

      if (response is Map && response['success'] == false) {
        return Left(
          ServerFailure(
            message:
                response['error']?.toString() ??
                'Error al procesar inventario.',
          ),
        );
      }

      _invalidateOrdersCache();
      _itemsCache.remove(poId);
      _invalidateCatalogsCache();
      return const Right(null);
    } catch (e, st) {
      LoggerService.e(
        'receiveOrderItems error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  static String _generateUuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  Future<Either<Failure, void>> registerOrderPayment({
    required String orderId,
    required String supplierId,
    required double amount,
    required String accountId,
    required String? shiftId,
  }) async {
    try {
      final shortOrderCode =
          (orderId.length >= 8 ? orderId.substring(0, 8) : orderId)
              .toUpperCase();
      final response = await _supabase.rpc(
        'register_supplier_credit_payment_rpc',
        params: {
          'p_supplier_id': supplierId,
          'p_credit_id': null,
          'p_amount': amount,
          'p_account_id': accountId,
          'p_order_id': orderId,
          'p_notes': 'Pago de Orden de Compra #$shortOrderCode',
          'p_shift_id': shiftId,
          'p_profile_id': _supabase.auth.currentUser?.id,
          'p_idempotency_key': _generateUuidV4(),
        },
      );

      final result = response as Map<String, dynamic>?;
      final didSucceed = result?['success'] == true;
      if (!didSucceed) {
        final errMsg =
            result?['error'] as String? ??
            result?['detail'] as String? ??
            'Error desconocido en el servidor.';
        return Left(ServerFailure(message: errMsg));
      }
      _invalidateOrdersCache();
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'registerOrderPayment PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'registerOrderPayment unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateOrderPaymentMethod({
    required String orderId,
    required String supplierId,
    required String newMethod,
    required String oldMethod,
    required double orderAmount,
  }) async {
    try {
      final response = await _supabase.rpc(
        'update_po_payment_method_rpc',
        params: {
          'p_order_id': orderId,
          'p_supplier_id': supplierId,
          'p_new_method': newMethod,
          'p_old_method': oldMethod,
          'p_order_amount': orderAmount,
          'p_profile_id': _supabase.auth.currentUser?.id,
        },
      );

      final result = response as Map<String, dynamic>?;
      final didSucceed = result?['success'] == true;
      if (!didSucceed) {
        final errMsg =
            result?['error'] as String? ??
            result?['detail'] as String? ??
            'Error desconocido en el servidor.';
        return Left(ServerFailure(message: errMsg));
      }
      _invalidateOrdersCache();
      _invalidateCatalogsCache();
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'updateOrderPaymentMethod PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'updateOrderPaymentMethod unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getFormCatalogs({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = getCachedFormCatalogs();
      if (cached != null) {
        return Right(cached);
      }
    }

    try {
      final results = await Future.wait([
        _supabase
            .from('suppliers')
            .select('id, name')
            .eq('is_active', true)
            .order('name'),
        _supabase
            .from('warehouses')
            .select('id, name, is_active, address')
            .eq('is_active', true)
            .order('name'),
        _supabase
            .from('financial_accounts')
            .select('id, name, type, balance')
            .eq('is_active', true)
            .order('name'),
        _supabase
            .from('cash_shifts')
            .select('id, account_id')
            .eq('status', 'OPEN'),
      ]);

      final suppliers = List<Map<String, dynamic>>.from(results[0] as List);
      final warehouses =
          (results[1] as List)
              .map(
                (e) => WarehouseModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
      final accounts =
          (results[2] as List)
              .map(
                (e) => FinancialAccountModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();

      final activeShiftsByAccount = <String, String>{};
      for (final s in (results[3] as List)) {
        if (s['account_id'] != null && s['id'] != null) {
          activeShiftsByAccount[s['account_id'] as String] = s['id'] as String;
        }
      }

      final data = {
        'suppliers': suppliers,
        'warehouses': warehouses,
        'accounts': accounts,
        'activeShiftsByAccount': activeShiftsByAccount,
      };

      _catalogsCache = data;
      _catalogsTimestamp = DateTime.now();

      return Right(data);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'getFormCatalogs PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      if (_catalogsCache != null) {
        return Right(_catalogsCache!);
      }
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'getFormCatalogs unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      if (_catalogsCache != null) {
        return Right(_catalogsCache!);
      }
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>?>> getSupplierCredit(
    String supplierId,
  ) async {
    try {
      final creditRes =
          await _supabase
              .from('supplier_credits')
              .select('id, supplier_id, current_debt, credit_limit, is_active')
              .eq('supplier_id', supplierId)
              .maybeSingle();
      return Right(
        creditRes != null ? Map<String, dynamic>.from(creditRes) : null,
      );
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'getSupplierCredit PostgrestException: ${e.message}',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'getSupplierCredit unexpected error: $e',
        tag: _tag,
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }
}
