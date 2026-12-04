import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/orders/data/models/order_model.dart';
import 'package:danilore_one_app/features/orders/data/models/order_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/pos/data/models/document_series_model.dart';
import 'package:danilore_one_app/features/pos/domain/entities/sale_entity.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/pos_repository.dart';

class _PosCacheItem<T> {
  final T data;
  final DateTime timestamp;

  _PosCacheItem(this.data) : timestamp = DateTime.now();

  bool isExpired(Duration ttl) => DateTime.now().difference(timestamp) > ttl;
}

@LazySingleton(as: PosRepository)
class PosRepositoryImpl implements PosRepository {
  static const Duration _timeout = Duration(seconds: 15);
  static const int _maxCacheEntries = 40;
  static const Duration _l1CacheTtl = Duration(minutes: 5);
  static const Duration _initialCacheTtl = Duration(minutes: 15);
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final SupabaseClient _supabase;

  PosRepositoryImpl() : _supabase = Supabase.instance.client;

  @visibleForTesting
  PosRepositoryImpl.withClient(this._supabase);

  String? _cachedProfileId;
  String? _cachedRole;
  List<WarehouseModel>? _cachedWarehouses;
  List<Map<String, dynamic>>? _cachedAccounts;
  List<DocumentSeriesModel>? _cachedDocumentSeries;
  DateTime? _initialDataCacheTime;

  /// L1 LRU Cache acotada para búsquedas frecuentes de clientes.
  final LinkedHashMap<String, _PosCacheItem<List<Map<String, dynamic>>>>
  _clientsSearchCache = LinkedHashMap();

  /// L1 LRU Cache acotada para información de crédito de clientes.
  final LinkedHashMap<String, _PosCacheItem<Map<String, dynamic>?>>
  _clientCreditCache = LinkedHashMap();

  @visibleForTesting
  int get clientsSearchCacheLength => _clientsSearchCache.length;

  @visibleForTesting
  int get clientCreditCacheLength => _clientCreditCache.length;

  bool get _isInitialCacheFresh =>
      _initialDataCacheTime != null &&
      DateTime.now().difference(_initialDataCacheTime!) < _initialCacheTtl;

  static bool _isMissingRpc(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  void _putLru<T>(
    LinkedHashMap<String, _PosCacheItem<T>> map,
    String key,
    T data,
  ) {
    map.remove(key);
    while (map.length >= _maxCacheEntries) {
      map.remove(map.keys.first);
    }
    map[key] = _PosCacheItem<T>(data);
  }

  T? _getLru<T>(LinkedHashMap<String, _PosCacheItem<T>> map, String key) {
    final entry = map[key];
    if (entry == null) return null;
    if (entry.isExpired(_l1CacheTtl)) {
      map.remove(key);
      return null;
    }
    map
      ..remove(key)
      ..[key] = entry;
    return entry.data;
  }

  @override
  void invalidateCache() {
    _cachedProfileId = null;
    _cachedRole = null;
    _cachedWarehouses = null;
    _cachedAccounts = null;
    _cachedDocumentSeries = null;
    _initialDataCacheTime = null;
    _clientsSearchCache.clear();
    _clientCreditCache.clear();
  }

  @override
  void trimCacheForMemoryPressure() {
    _clientsSearchCache.clear();
    _clientCreditCache.clear();
  }

  Future<void> _ensureProfileLoaded() async {
    if (_cachedProfileId != null && _cachedRole != null) return;
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final profile = await _supabase
        .from('profiles')
        .select('id, role')
        .eq('auth_user_id', user.id)
        .maybeSingle()
        .timeout(_timeout);

    if (profile != null) {
      _cachedProfileId = profile['id'] as String?;
      _cachedRole = profile['role'] as String?;
    }
  }

  @override
  PosInitData? getCachedInitialData() {
    if (_isInitialCacheFresh &&
        _cachedWarehouses != null &&
        _cachedWarehouses!.isNotEmpty &&
        _cachedAccounts != null &&
        _cachedAccounts!.isNotEmpty) {
      return PosInitData(
        warehouses: _cachedWarehouses!,
        accounts: _cachedAccounts!,
        documentSeries: _cachedDocumentSeries ?? _defaultDocumentSeries,
      );
    }
    return null;
  }

  @override
  Future<Either<Failure, PosInitData>> loadInitialData({
    bool forceRefresh = false,
  }) async {
    try {
      if (!forceRefresh &&
          _isInitialCacheFresh &&
          _cachedWarehouses != null &&
          _cachedWarehouses!.isNotEmpty &&
          _cachedAccounts != null &&
          _cachedAccounts!.isNotEmpty &&
          _cachedDocumentSeries != null &&
          _cachedDocumentSeries!.isNotEmpty) {
        return right(
          PosInitData(
            warehouses: _cachedWarehouses!,
            accounts: _cachedAccounts!,
            documentSeries: _cachedDocumentSeries!,
          ),
        );
      }

      // ── Vía óptima 1-RTT mediante get_pos_bootstrap_bundle_rpc ──────────────
      try {
        final rawBundle = await _supabase
            .rpc('get_pos_bootstrap_bundle_rpc')
            .timeout(_timeout);
        final map = Map<String, dynamic>.from(rawBundle as Map);
        final warehouses =
            (map['warehouses'] as List? ?? const [])
                .map(
                  (e) => WarehouseModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList();
        final accounts =
            (map['accounts'] as List? ?? const [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
        final seriesRaw =
            (map['document_series'] as List? ?? const [])
                .map(
                  (e) => DocumentSeriesModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList();
        final series = seriesRaw.isEmpty ? _defaultDocumentSeries : seriesRaw;

        _cachedWarehouses = warehouses;
        _cachedAccounts = accounts;
        _cachedDocumentSeries = series;
        _initialDataCacheTime = DateTime.now();

        return right(
          PosInitData(
            warehouses: warehouses,
            accounts: accounts,
            documentSeries: series,
          ),
        );
      } on PostgrestException catch (e, st) {
        if (!_isMissingRpc(e)) rethrow;
        LoggerService.w(
          'RPC get_pos_bootstrap_bundle_rpc no disponible; usando fallback paralelo.',
          tag: 'PosRepositoryImpl',
          error: e,
          stackTrace: st,
        );
      }

      // ── Fallback paralelo si aún no se aplica la migración SQL ──────────────
      final whFuture = _fetchWarehousesFallback();
      final accFuture = fetchFinancialAccounts();
      final seriesFuture = fetchDocumentSeries();

      final warehouses = await whFuture;
      final accRes = await accFuture;
      final seriesRes = await seriesFuture;

      final accData = accRes.fold(
        (failure) => throw Exception(failure.message),
        (r) => r,
      );
      final seriesData = seriesRes.getOrElse((_) => _defaultDocumentSeries);

      _cachedWarehouses = warehouses;
      _cachedAccounts = accData;
      _cachedDocumentSeries = seriesData;
      _initialDataCacheTime = DateTime.now();

      return right(
        PosInitData(
          warehouses: warehouses,
          accounts: accData,
          documentSeries: seriesData,
        ),
      );
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en loadInitialData',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message, code: e.code));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en loadInitialData',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  Future<List<WarehouseModel>> _fetchWarehousesFallback() async {
    try {
      final whRes = await _supabase.rpc('get_my_warehouses').timeout(_timeout);
      return (whRes as List)
          .map(
            (e) => WarehouseModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (e, st) {
      LoggerService.w(
        'Fallback en get_my_warehouses: $e',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      final whRes = await _supabase
          .from('warehouses')
          .select('id, name, address, is_active, type, code')
          .eq('is_active', true)
          .order('name')
          .timeout(_timeout);
      return (whRes as List)
          .map(
            (e) => WarehouseModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
  }

  static const List<DocumentSeriesModel> _defaultDocumentSeries = [
    DocumentSeriesModel(
      id: 'default-nv',
      documentType: 'NOTA_VENTA',
      series: 'NV01',
      currentCorrelative: 0,
      correlativePadding: 8,
      isDefault: true,
      isActive: true,
    ),
    DocumentSeriesModel(
      id: 'default-b',
      documentType: 'BOLETA',
      series: 'B001',
      currentCorrelative: 0,
      correlativePadding: 8,
      isDefault: true,
      isActive: true,
    ),
    DocumentSeriesModel(
      id: 'default-f',
      documentType: 'FACTURA',
      series: 'F001',
      currentCorrelative: 0,
      correlativePadding: 8,
      isDefault: true,
      isActive: true,
    ),
  ];

  @override
  Future<Either<Failure, List<DocumentSeriesModel>>> fetchDocumentSeries({
    String? warehouseId,
  }) async {
    try {
      var query = _supabase
          .from('document_series')
          .select(
            'id, document_type, series, current_correlative, correlative_padding, warehouse_id, is_default, is_active',
          )
          .eq('is_active', true);

      if (warehouseId != null) {
        query = query.or('warehouse_id.eq.$warehouseId,warehouse_id.is.null');
      }

      final res = await query
          .order('document_type')
          .order('series')
          .timeout(_timeout);
      final list =
          (res as List)
              .map(
                (e) => DocumentSeriesModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();

      if (list.isEmpty) {
        return right(_defaultDocumentSeries);
      }
      return right(list);
    } catch (e, st) {
      LoggerService.w(
        'Tabla document_series no disponible o vacía, usando series por defecto: $e',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return right(_defaultDocumentSeries);
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>>
  fetchFinancialAccounts() async {
    try {
      final accRes = await _supabase
          .from('financial_accounts')
          .select('id, name, type, balance, warehouse_id, currency_code')
          .eq('is_active', true)
          .order('type')
          .order('name')
          .timeout(_timeout);

      final accounts = List<Map<String, dynamic>>.from(accRes);
      _cachedAccounts = accounts;
      return right(accounts);
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en fetchFinancialAccounts',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message, code: e.code));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en fetchFinancialAccounts',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchClients(
    String text,
  ) async {
    final trimmed = text.trim();
    final cleanKey = trimmed.toLowerCase();
    final cached = _getLru(_clientsSearchCache, cleanKey);
    if (cached != null) {
      return right(cached);
    }

    try {
      // Consulta directa a `customers` para incluir clientes creados en POS y
      // evitar exponer cuentas internas de staff/administradores.
      final response = await _supabase
          .from('customers')
          .select(
            'id, profile_id, full_name, phone, document_type, document_number, address, wallet_balance',
          )
          .eq('is_active', true)
          .or(
            'full_name.ilike.%$trimmed%,document_number.ilike.%$trimmed%,phone.ilike.%$trimmed%',
          )
          .order('full_name')
          .limit(10)
          .timeout(_timeout);

      final list = List<Map<String, dynamic>>.from(response);
      _putLru(_clientsSearchCache, cleanKey, list);
      return right(list);
    } catch (e, stack) {
      LoggerService.e(
        'Error en searchClients',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>?>> fetchClientCredit(
    String clientId,
  ) async {
    final cached = _getLru(_clientCreditCache, clientId);
    if (cached != null) {
      return right(cached);
    }

    try {
      final response = await _supabase
          .from('customer_credits')
          .select('id, credit_limit, current_debt, is_active')
          .or('customer_record_id.eq.$clientId,profile_id.eq.$clientId')
          .limit(1)
          .maybeSingle()
          .timeout(_timeout);

      _putLru(_clientCreditCache, clientId, response);
      return right(response);
    } catch (e, stack) {
      LoggerService.e(
        'Error en fetchClientCredit',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<BatchAssignmentModel>>> fetchBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async {
    try {
      final resp = await _supabase
          .from('warehouse_stock_batches')
          .select('id, batch_number, expiry_date, available_quantity')
          .eq('variant_id', variantId)
          .eq('warehouse_id', warehouseId)
          .gt('available_quantity', 0)
          .order('expiry_date', ascending: true, nullsFirst: false)
          .timeout(_timeout);

      final batches =
          (resp as List).map((b) {
            return BatchAssignmentModel(
              batchId: b['id'] as String,
              batchNumber: b['batch_number'] as String,
              expiryDate:
                  b['expiry_date'] != null
                      ? DateTime.tryParse(b['expiry_date'] as String)
                      : null,
              available: (b['available_quantity'] as num).toInt(),
              assigned: 0,
            );
          }).toList();

      return right(batches);
    } catch (e, stack) {
      LoggerService.e(
        'Error en fetchBatchesForVariant',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> fetchVariantStocks(
    List<String> variantIds, {
    required String warehouseId,
  }) async {
    try {
      if (variantIds.isEmpty) return right({});
      final response = await _supabase
          .from('warehouse_stock_batches')
          .select('variant_id, available_quantity')
          .inFilter('variant_id', variantIds)
          .eq('warehouse_id', warehouseId)
          .timeout(_timeout);

      final map = <String, int>{};
      for (final row in List<Map<String, dynamic>>.from(response)) {
        final vid = row['variant_id'] as String?;
        final stock = (row['available_quantity'] as num?)?.toInt() ?? 0;
        if (vid != null) {
          map[vid] = (map[vid] ?? 0) + stock;
        }
      }
      return right(map);
    } catch (e, stack) {
      LoggerService.e(
        'Error en fetchVariantStocks',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, String>> processSale(SaleEntity sale) async {
    try {
      final saleJson = {
        'customerId': sale.customerId,
        'customerName': sale.customerName,
        'warehouseId': sale.warehouseId,
        'totalAmount': sale.totalAmount,
        'totalProfit': sale.totalProfit,
        'discountAmount': sale.discountAmount,
        'paymentMethod': sale.paymentMethod,
        'paymentStatus': sale.paymentStatus.toSupabaseString(),
        'amountPaid': sale.amountPaid,
        'isDraft': sale.isDraft,
        'isCredit': sale.isCredit,
        'pointsUsed': sale.pointsUsed,
        'pointsEarned': sale.pointsEarned,
        'accountId': sale.accountId,
        'activeShiftId': null,
        'createdBy': null,
        'idempotencyKey': sale.idempotencyKey,
        // Dimensiones fiscales y de comprobante
        'documentType': sale.documentType,
        'documentSeries': sale.documentSeries,
        'taxAmount': sale.taxAmount,
        'subtotalAmount': sale.subtotalAmount,
        'paymentReference': sale.paymentReference,
        'customerDocumentType': sale.customerDocumentType,
        'customerDocumentNumber': sale.customerDocumentNumber,
        'customerAddress': sale.customerAddress,
        // Multimoneda
        'currencyCode': sale.currencyCode,
        'exchangeRate': sale.exchangeRate,
        'totalAmountBase': sale.totalAmountBase,
        'subtotalAmountBase': sale.subtotalAmountBase,
        'taxAmountBase': sale.taxAmountBase,
        'items':
            sale.items
                .map(
                  (item) => {
                    'productId': item.productId,
                    'variantId': item.variantId,
                    'quantity': item.quantity,
                    'unitCost': item.unitCost,
                    'appliedPrice': item.appliedPrice,
                    'subtotal': item.subtotal,
                    'netProfit': item.netProfit,
                    'batchAssignments':
                        item.batchAssignments
                            ?.map(
                              (b) => {
                                'batchId': b.batchId,
                                'take': b.assigned,
                                'batchNumber': b.batchNumber,
                              },
                            )
                            .toList(),
                  },
                )
                .toList(),
      };

      final response = await _supabase
          .rpc('process_pos_sale', params: {'payload': saleJson})
          .timeout(_timeout);

      final orderId = response as String;
      if (sale.customerId != null) {
        _clientCreditCache.remove(sale.customerId);
        _clientsSearchCache.clear();
      }
      return right(orderId);
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en processSale RPC',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: _mapSaleError(e), code: e.code));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en processSale RPC',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  String _mapSaleError(PostgrestException e) {
    switch (e.code) {
      case 'P0010':
        return 'El cliente no tiene línea de crédito registrada.';
      case 'P0011':
        return 'La línea de crédito del cliente no está activa.';
      case 'P0012':
        return e.message.isNotEmpty
            ? e.message
            : 'Crédito insuficiente para completar la venta.';
      case 'P0013':
        return e.message.isNotEmpty
            ? e.message
            : 'Puntos insuficientes en la billetera del cliente.';
    }
    if (e.message.contains('turno de caja') ||
        e.message.contains('cash_shifts')) {
      return 'No hay un turno de caja abierto para registrar esta venta en efectivo. Por favor, abre un turno.';
    }
    if (e.message.contains('stock') || e.message.contains('insuficiente')) {
      return 'Stock insuficiente en el almacén seleccionado para completar la venta.';
    }
    if (e.message.isNotEmpty) {
      return e.message;
    }
    return 'Ocurrió un error al procesar la venta en la base de datos.';
  }

  @override
  Future<Either<Failure, ({OrderModel order, List<OrderItemModel> items})>>
  fetchOrderForReceipt(String orderId) async {
    try {
      final orderResp = await _supabase
          .from('orders')
          .select(
            'id, customer_name, customer_id, total_amount, total_profit, discount_amount, payment_method, payment_status, amount_paid, status, points_used, points_earned, created_at, warehouse_id, document_type, document_series, document_number, document_date, tax_amount, subtotal_amount, payment_reference, customer_document_type, customer_document_number, customer_address, currency_code, exchange_rate, total_amount_base, subtotal_amount_base, tax_amount_base, profiles!orders_customer_id_fkey(full_name, phone), warehouses(name)',
          )
          .eq('id', orderId)
          .single()
          .timeout(_timeout);

      final itemsResp = await _supabase
          .from('order_items')
          .select(
            'id, order_id, product_id, variant_id, quantity, unit_cost, applied_price, net_profit, created_at, products(name), product_variants(sku, variant_attribute_values(attribute_values(value, attributes(name))))',
          )
          .eq('order_id', orderId)
          .timeout(_timeout);

      final result = await IsolateUtils.run(() {
        final order = OrderModel.fromJson(orderResp);
        final items =
            List<Map<String, dynamic>>.from(
              itemsResp,
            ).map((x) => OrderItemModel.fromJson(x)).toList();
        return (order: order, items: items);
      });

      return right(result);
    } catch (e, stack) {
      LoggerService.e(
        'Error en fetchOrderForReceipt',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<OrderModel>>> fetchRecentOrders({
    int limit = 20,
    int offset = 0,
    String? searchQuery,
  }) async {
    try {
      await _ensureProfileLoaded();
      var query = _supabase
          .from('orders')
          .select(
            'id, total_amount, created_at, customer_name, status, payment_method, payment_status, document_type, document_series, document_number',
          );

      if (_cachedRole != 'admin' && _cachedProfileId != null) {
        query = query.eq('created_by', _cachedProfileId!);
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final clean = searchQuery.trim();
        final orParts = <String>[
          'customer_name.ilike.%$clean%',
          'document_number.ilike.%$clean%',
        ];
        if (_uuidRegex.hasMatch(clean)) {
          orParts.add('id.eq.$clean');
        }
        query = query.or(orParts.join(','));
      }

      final res = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1)
          .timeout(_timeout);

      final rawRows = List<Map<String, dynamic>>.from(res as List);
      final List<OrderModel> orders = await IsolateUtils.run(() {
        return rawRows.map((e) => OrderModel.fromJson(e)).toList();
      });

      return Right(orders);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'PostgrestException en fetchRecentOrders',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return Left(
        ServerFailure(
          message: 'Error al cargar ventas: ${e.message}',
          code: e.code,
        ),
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en fetchRecentOrders',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, ({double totalAmount, int totalCount})>>
  fetchDailySalesSummary() async {
    final now = DateTime.now();
    final startOfDay =
        DateTime(now.year, now.month, now.day).toUtc().toIso8601String();

    try {
      final rpcRes = await _supabase
          .rpc(
            'get_pos_daily_sales_summary_rpc',
            params: {'p_start_of_day': startOfDay},
          )
          .timeout(_timeout);

      final rows = List<Map<String, dynamic>>.from(rpcRes as List);
      if (rows.isEmpty) {
        return const Right((totalAmount: 0.0, totalCount: 0));
      }
      final row = rows.first;
      return Right((
        totalAmount: (row['total_amount'] as num?)?.toDouble() ?? 0.0,
        totalCount: (row['total_count'] as num?)?.toInt() ?? 0,
      ));
    } on PostgrestException catch (e, st) {
      if (_isMissingRpc(e)) {
        LoggerService.w(
          'RPC get_pos_daily_sales_summary_rpc no disponible (${e.code}); usando fallback',
          tag: 'PosRepositoryImpl',
          error: e,
          stackTrace: st,
        );
        return _fetchDailySalesSummaryLegacy(startOfDay);
      }
      LoggerService.e(
        'PostgrestException en fetchDailySalesSummary',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return Left(
        ServerFailure(
          message: 'Error al obtener resumen de ventas del día: ${e.message}',
          code: e.code,
        ),
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en fetchDailySalesSummary',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, ({double totalAmount, int totalCount})>>
  _fetchDailySalesSummaryLegacy(String startOfDay) async {
    try {
      await _ensureProfileLoaded();
      var query = _supabase
          .from('orders')
          .select('total_amount')
          .gte('created_at', startOfDay)
          .neq('status', 'CANCELLED');

      if (_cachedRole != 'admin' && _cachedProfileId != null) {
        query = query.eq('created_by', _cachedProfileId!);
      }

      final res = await query.timeout(_timeout);
      final list = res as List;
      var total = 0.0;
      for (final item in list) {
        final amount = (item['total_amount'] as num?)?.toDouble() ?? 0.0;
        total += amount;
      }

      return Right((totalAmount: total, totalCount: list.length));
    } catch (e, st) {
      LoggerService.e(
        'Error en fallback de fetchDailySalesSummary',
        tag: 'PosRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    }
  }
}
