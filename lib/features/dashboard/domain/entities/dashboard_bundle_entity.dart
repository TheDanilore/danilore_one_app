import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_financial_summary_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';

/// Período del ranking VIP de clientes dentro del Dashboard.
enum TopCustomersPeriod { thisMonth, thisYear, allTime }

/// Paquete 1-RTT devuelto por `get_dashboard_sales_bundle_rpc` al cambiar el
/// filtro de fechas del Dashboard sin recargar inventario/créditos/lotes.
class DashboardSalesBundleEntity extends Equatable {
  final SalesMetricsEntity sales;
  final SalesOverview? overview;
  final double periodExpenses;
  final double periodPurchases;

  const DashboardSalesBundleEntity({
    required this.sales,
    required this.overview,
    this.periodExpenses = 0.0,
    this.periodPurchases = 0.0,
  });

  @override
  List<Object?> get props => [sales, overview, periodExpenses, periodPurchases];
}

/// Paquete consolidado 1-RTT devuelto por `get_dashboard_bundle_rpc` para
/// inicializar o refrescar todo el Dashboard en un único round-trip HTTP.
class DashboardBundleEntity extends Equatable {
  final InventoryMetricsEntity inventory;
  final SalesMetricsEntity sales;
  final SalesOverview? overview;
  final List<StagnantProductEntity> stagnantProducts;
  final List<CustomerCreditAgingEntity> activeCredits;
  final List<SupplierCreditPayableEntity> supplierCredits;
  final DashboardFinancialSummaryEntity financialSummary;
  final List<Map<String, dynamic>> criticalBatches;
  final List<CustomerEntity> topCustomers;

  const DashboardBundleEntity({
    required this.inventory,
    required this.sales,
    required this.overview,
    this.stagnantProducts = const [],
    this.activeCredits = const [],
    this.supplierCredits = const [],
    this.financialSummary = const DashboardFinancialSummaryEntity(),
    this.criticalBatches = const [],
    this.topCustomers = const [],
  });

  @override
  List<Object?> get props => [
    inventory,
    sales,
    overview,
    stagnantProducts,
    activeCredits,
    supplierCredits,
    financialSummary,
    criticalBatches,
    topCustomers,
  ];
}
