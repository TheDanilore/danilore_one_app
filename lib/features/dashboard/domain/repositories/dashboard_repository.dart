import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';

abstract class DashboardRepository {
  /// Carga consolidada 1-RTT del Dashboard completo vía `get_dashboard_bundle_rpc`.
  Future<Either<Failure, DashboardBundleEntity>> getDashboardBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int daysThreshold = 30,
    int limit = 5,
    bool forceRefresh = false,
  });

  /// Carga consolidada 1-RTT solo de métricas de ventas + best sellers vía
  /// `get_dashboard_sales_bundle_rpc` al cambiar el filtro de tiempo.
  Future<Either<Failure, DashboardSalesBundleEntity>> getDashboardSalesBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  });

  /// Ranking VIP filtrado por período vía `get_top_customers_rpc`.
  Future<Either<Failure, List<CustomerEntity>>> getTopCustomersForPeriod({
    required TopCustomersPeriod period,
    int limit = 5,
    bool forceRefresh = false,
  });

  /// Limpia la caché en memoria del Dashboard (ej. en cierre de sesión).
  void clearCache();

  Future<Either<Failure, InventoryMetricsEntity>> getInventoryMetrics({
    bool forceRefresh = false,
    String? warehouseId,
  });

  Future<Either<Failure, SalesMetricsEntity>> getSalesMetrics({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    bool forceRefresh = false,
    String? warehouseId,
  });

  /// Serie temporal real + actividad semanal para el rango (from/to null = histórico).
  Future<Either<Failure, SalesOverview>> getSalesOverview({
    required DateTime? from,
    required DateTime? to,
    String? warehouseId,
  });

  Future<Either<Failure, List<Map<String, dynamic>>>> getCriticalBatches({
    int daysThreshold = 30,
    int limit = 15,
    bool forceRefresh = false,
    String? warehouseId,
  });

  /// Productos sin rotación o que no salen (estancados) con capital inmovilizado
  Future<Either<Failure, List<StagnantProductEntity>>> getStagnantProducts({
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  });

  /// Clientes con créditos vigentes y tiempo que se demoran en pagar
  Future<Either<Failure, List<CustomerCreditAgingEntity>>>
  getActiveCreditsAging({int limit = 5, bool forceRefresh = false});
}
