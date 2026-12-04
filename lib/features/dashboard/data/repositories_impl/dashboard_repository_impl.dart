import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/data/cache/dashboard_lru_cache.dart';
import 'package:danilore_one_app/features/dashboard/data/parsers/dashboard_json_parser.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _defaultTimezone = 'America/Lima';

@LazySingleton(as: DashboardRepository)
class DashboardRepositoryImpl implements DashboardRepository {
  final SupabaseClient _supabase;
  final DashboardLruCache _cache;

  DashboardRepositoryImpl(this._supabase) : _cache = DashboardLruCache.instance;

  // ── 1. Consolidado 1-RTT del Dashboard completo ────────────────────────────

  @override
  Future<Either<Failure, DashboardBundleEntity>> getDashboardBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int daysThreshold = 30,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    final range = _dateRangeForFilter(filter, customStartDate, customEndDate);
    final cacheKey = _buildBundleKey(
      filter: filter,
      from: range.from,
      to: range.to,
      warehouseId: warehouseId,
      daysThreshold: daysThreshold,
      limit: limit,
    );

    if (!forceRefresh) {
      final cached = _cache.getBundle(cacheKey);
      if (cached != null) return right(cached);
    }

    try {
      final raw = await _supabase.rpc(
        'get_dashboard_bundle_rpc',
        params: {
          'p_from': _formatIsoDate(range.from),
          'p_to': _formatIsoDate(range.to),
          'p_warehouse_id': warehouseId,
          'p_tz': _defaultTimezone,
          'p_days_threshold': daysThreshold,
          'p_limit': limit,
        },
      );

      if (raw is! Map) {
        return left(
          const ServerFailure(
            message: 'Respuesta inválida del servidor al cargar el Dashboard.',
          ),
        );
      }

      final payload = DashboardJsonParser.safeMap(raw);
      final bundle = await IsolateUtils.run(
        () => DashboardJsonParser.parseDashboardBundle(payload),
      );

      _cache.putBundle(cacheKey, bundle);
      _cache.putInventory(warehouseId ?? 'all', bundle.inventory);
      _cache.putSalesBundle(
        _buildSalesKey(filter, range.from, range.to, warehouseId, limit),
        DashboardSalesBundleEntity(
          sales: bundle.sales,
          overview: bundle.overview,
          periodExpenses: bundle.financialSummary.periodExpenses,
          periodPurchases: bundle.financialSummary.periodPurchases,
        ),
      );
      if (bundle.topCustomers.isNotEmpty) {
        _cache.putTopCustomers(
          '${TopCustomersPeriod.allTime.name}_$limit',
          bundle.topCustomers,
        );
      }

      return right(bundle);
    } catch (e, st) {
      LoggerService.e(
        'Error al cargar get_dashboard_bundle_rpc',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  // ── 2. Consolidado 1-RTT de filtro de ventas + best sellers ────────────────

  @override
  Future<Either<Failure, DashboardSalesBundleEntity>> getDashboardSalesBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    final range = _dateRangeForFilter(filter, customStartDate, customEndDate);
    final cacheKey = _buildSalesKey(
      filter,
      range.from,
      range.to,
      warehouseId,
      limit,
    );

    if (!forceRefresh) {
      final cached = _cache.getSalesBundle(cacheKey);
      if (cached != null) return right(cached);
    }

    try {
      final raw = await _supabase.rpc(
        'get_dashboard_sales_bundle_rpc',
        params: {
          'p_from': _formatIsoDate(range.from),
          'p_to': _formatIsoDate(range.to),
          'p_warehouse_id': warehouseId,
          'p_tz': _defaultTimezone,
          'p_limit': limit,
        },
      );

      if (raw is! Map) {
        return left(
          const ServerFailure(
            message: 'Respuesta inválida del servidor al cargar ventas.',
          ),
        );
      }

      final payload = DashboardJsonParser.safeMap(raw);
      final salesBundle = await IsolateUtils.run(
        () => DashboardJsonParser.parseSalesBundle(payload),
      );

      _cache.putSalesBundle(cacheKey, salesBundle);
      return right(salesBundle);
    } catch (e, st) {
      LoggerService.e(
        'Error al cargar get_dashboard_sales_bundle_rpc',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  // ── 3. Top clientes VIP filtrado por período ───────────────────────────────

  @override
  Future<Either<Failure, List<CustomerEntity>>> getTopCustomersForPeriod({
    required TopCustomersPeriod period,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '${period.name}_$limit';
    if (!forceRefresh) {
      final cached = _cache.getTopCustomers(cacheKey);
      if (cached != null) return right(cached);
    }

    try {
      final now = DateTime.now();
      String? startDate;
      if (period == TopCustomersPeriod.thisMonth) {
        startDate = DateTime(now.year, now.month, 1).toUtc().toIso8601String();
      } else if (period == TopCustomersPeriod.thisYear) {
        startDate = DateTime(now.year, 1, 1).toUtc().toIso8601String();
      }

      final raw = await _supabase.rpc(
        'get_top_customers_rpc',
        params: {
          'p_limit': limit,
          'p_start_date': startDate,
          'p_end_date': null,
        },
      );

      final list = raw is Iterable ? raw.toList() : const <dynamic>[];
      final customers = DashboardJsonParser.parseTopCustomersList(list);
      _cache.putTopCustomers(cacheKey, customers);
      return right(customers);
    } catch (e, st) {
      LoggerService.e(
        'Error al cargar get_top_customers_rpc ($period)',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  @override
  void clearCache() => _cache.clear();

  // ── 4. Métodos individuales compatibles (sin full-table scans) ─────────────

  @override
  Future<Either<Failure, InventoryMetricsEntity>> getInventoryMetrics({
    bool forceRefresh = false,
    String? warehouseId,
  }) async {
    final cacheKey = warehouseId ?? 'all';
    if (!forceRefresh) {
      final cached = _cache.getInventory(cacheKey);
      if (cached != null) return right(cached);
    }

    try {
      final raw = await _supabase.rpc(
        'get_dashboard_inventory_metrics',
        params: {'p_warehouse_id': warehouseId},
      );
      if (raw is! Map) {
        return left(
          const ServerFailure(
            message: 'Respuesta inválida al calcular métricas de inventario.',
          ),
        );
      }
      final entity = DashboardJsonParser.parseInventoryMetrics(
        DashboardJsonParser.safeMap(raw),
      );
      _cache.putInventory(cacheKey, entity);
      return right(entity);
    } catch (e, st) {
      LoggerService.e(
        'Error al obtener get_dashboard_inventory_metrics',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, SalesMetricsEntity>> getSalesMetrics({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    bool forceRefresh = false,
    String? warehouseId,
  }) async {
    final res = await getDashboardSalesBundle(
      filter: filter,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
      warehouseId: warehouseId,
      forceRefresh: forceRefresh,
    );
    return res.map((b) => b.sales);
  }

  @override
  Future<Either<Failure, SalesOverview>> getSalesOverview({
    required DateTime? from,
    required DateTime? to,
    String? warehouseId,
  }) async {
    try {
      final raw = await _supabase.rpc(
        'get_dashboard_sales_overview',
        params: {
          'p_from': _formatIsoDate(from),
          'p_to': _formatIsoDate(to),
          'p_warehouse_id': warehouseId,
          'p_tz': _defaultTimezone,
        },
      );
      if (raw is! Map) {
        return left(
          const ServerFailure(
            message: 'Respuesta inválida al calcular resumen de ventas.',
          ),
        );
      }
      return right(SalesOverview.fromJson(DashboardJsonParser.safeMap(raw)));
    } catch (e, st) {
      LoggerService.e(
        'Error al obtener get_dashboard_sales_overview',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getCriticalBatches({
    int daysThreshold = 30,
    int limit = 15,
    bool forceRefresh = false,
    String? warehouseId,
  }) async {
    try {
      final thresholdDate = DateTime.now().add(Duration(days: daysThreshold));
      var query = _supabase
          .from('warehouse_stock_batches')
          .select('''
            id, batch_number, expiry_date, available_quantity, warehouse_id,
            warehouses(name),
            products(id, name, product_images(image_url, is_main)),
            product_variants(sku)
          ''')
          .not('expiry_date', 'is', null)
          .lte('expiry_date', _formatIsoDate(thresholdDate)!)
          .gt('available_quantity', 0);

      if (warehouseId != null) {
        query = query.eq('warehouse_id', warehouseId);
      }

      final rows = await query
          .order('expiry_date', ascending: true)
          .limit(limit);
      return right(rows.map(DashboardJsonParser.safeDeepMap).toList());
    } catch (e, st) {
      LoggerService.e(
        'Error al obtener lotes críticos FEFO',
        tag: 'DASHBOARD_REPO',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<StagnantProductEntity>>> getStagnantProducts({
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    final res = await getDashboardBundle(
      filter: SalesTimeFilter.today,
      warehouseId: warehouseId,
      limit: limit,
      forceRefresh: forceRefresh,
    );
    return res.map((b) => b.stagnantProducts);
  }

  @override
  Future<Either<Failure, List<CustomerCreditAgingEntity>>>
  getActiveCreditsAging({int limit = 5, bool forceRefresh = false}) async {
    final res = await getDashboardBundle(
      filter: SalesTimeFilter.today,
      limit: limit,
      forceRefresh: forceRefresh,
    );
    return res.map((b) => b.activeCredits);
  }

  // ── Helpers de rango y claves de caché ─────────────────────────────────────

  static ({DateTime? from, DateTime? to}) _dateRangeForFilter(
    SalesTimeFilter filter,
    DateTime? customStart,
    DateTime? customEnd,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (filter) {
      case SalesTimeFilter.today:
        return (from: today, to: today);
      case SalesTimeFilter.thisWeek:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return (from: monday, to: monday.add(const Duration(days: 6)));
      case SalesTimeFilter.thisMonth:
        return (
          from: DateTime(now.year, now.month, 1),
          to: DateTime(now.year, now.month + 1, 0),
        );
      case SalesTimeFilter.custom:
        return (from: customStart, to: customEnd);
      case SalesTimeFilter.allTime:
        return (from: null, to: null);
    }
  }

  static String? _formatIsoDate(DateTime? d) =>
      d == null
          ? null
          : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _buildBundleKey({
    required SalesTimeFilter filter,
    required DateTime? from,
    required DateTime? to,
    required String? warehouseId,
    required int daysThreshold,
    required int limit,
  }) =>
      '${filter.name}|${_formatIsoDate(from)}|${_formatIsoDate(to)}|${warehouseId ?? 'all'}|$daysThreshold|$limit';

  static String _buildSalesKey(
    SalesTimeFilter filter,
    DateTime? from,
    DateTime? to,
    String? warehouseId,
    int limit,
  ) =>
      '${filter.name}|${_formatIsoDate(from)}|${_formatIsoDate(to)}|${warehouseId ?? 'all'}|$limit';
}
