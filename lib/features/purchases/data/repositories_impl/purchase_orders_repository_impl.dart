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

part 'purchase_orders_repository_mutations.dart';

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

abstract class _PurchaseOrdersRepositoryBase
    implements PurchaseOrdersRepository {
  static const String _tag = 'PURCHASE_ORDERS_REPO';
  static const Duration _timeout = Duration(seconds: 20);
  static const int _maxOrdersCacheEntries = 8;
  static const int _maxItemsCacheEntries = 12;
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
      final poResp = await _supabase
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
          .maybeSingle()
          .timeout(_timeout);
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
      final rpcRes = await _supabase
          .rpc(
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
          )
          .timeout(_timeout);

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
          .count(CountOption.exact)
          .timeout(_timeout);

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
      final response = await _supabase
          .rpc('get_purchase_order_items_details', params: {'p_order_id': poId})
          .timeout(_timeout);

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
      ]).timeout(_timeout);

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
      final creditRes = await _supabase
          .from('supplier_credits')
          .select('id, supplier_id, current_debt, credit_limit, is_active')
          .eq('supplier_id', supplierId)
          .maybeSingle()
          .timeout(_timeout);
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

@LazySingleton(as: PurchaseOrdersRepository)
class PurchaseOrdersRepositoryImpl extends _PurchaseOrdersRepositoryBase
    with _PurchaseOrdersMutationsMixin {
  PurchaseOrdersRepositoryImpl();
}
