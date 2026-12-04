import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_financial_summary_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  final InventoryMetricsEntity inventory;
  final SalesMetricsEntity sales;

  /// Serie temporal + actividad por día de la semana (RPC). Null si no aplica.
  final SalesOverview? overview;
  final List<Map<String, dynamic>> criticalBatches;
  final List<CustomerEntity> topCustomers;
  final TopCustomersPeriod topCustomersPeriod;
  final bool isTopCustomersLoading;
  final List<StagnantProductEntity> stagnantProducts;
  final List<CustomerCreditAgingEntity> activeCredits;
  final List<SupplierCreditPayableEntity> supplierCredits;
  final DashboardFinancialSummaryEntity financialSummary;
  final SalesTimeFilter salesFilter;
  final DateTime? customStartDate;
  final DateTime? customEndDate;
  final String? selectedWarehouseId;
  final String? selectedWarehouseName;
  final bool isSalesLoading;
  final bool isBackgroundLoading;
  final String? backgroundError;

  const DashboardLoaded({
    required this.inventory,
    required this.sales,
    this.overview,
    required this.criticalBatches,
    this.topCustomers = const [],
    this.topCustomersPeriod = TopCustomersPeriod.allTime,
    this.isTopCustomersLoading = false,
    this.stagnantProducts = const [],
    this.activeCredits = const [],
    this.supplierCredits = const [],
    this.financialSummary = const DashboardFinancialSummaryEntity(),
    required this.salesFilter,
    this.customStartDate,
    this.customEndDate,
    this.selectedWarehouseId,
    this.selectedWarehouseName,
    this.isSalesLoading = false,
    this.isBackgroundLoading = false,
    this.backgroundError,
  });

  DashboardLoaded copyWith({
    InventoryMetricsEntity? inventory,
    SalesMetricsEntity? sales,
    SalesOverview? overview,
    bool clearOverview = false,
    List<Map<String, dynamic>>? criticalBatches,
    List<CustomerEntity>? topCustomers,
    TopCustomersPeriod? topCustomersPeriod,
    bool? isTopCustomersLoading,
    List<StagnantProductEntity>? stagnantProducts,
    List<CustomerCreditAgingEntity>? activeCredits,
    List<SupplierCreditPayableEntity>? supplierCredits,
    DashboardFinancialSummaryEntity? financialSummary,
    SalesTimeFilter? salesFilter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? selectedWarehouseId,
    String? selectedWarehouseName,
    bool clearWarehouse = false,
    bool? isSalesLoading,
    bool? isBackgroundLoading,
    String? backgroundError,
    bool clearBackgroundError = false,
  }) {
    return DashboardLoaded(
      inventory: inventory ?? this.inventory,
      sales: sales ?? this.sales,
      overview: clearOverview ? null : (overview ?? this.overview),
      criticalBatches: criticalBatches ?? this.criticalBatches,
      topCustomers: topCustomers ?? this.topCustomers,
      topCustomersPeriod: topCustomersPeriod ?? this.topCustomersPeriod,
      isTopCustomersLoading:
          isTopCustomersLoading ?? this.isTopCustomersLoading,
      stagnantProducts: stagnantProducts ?? this.stagnantProducts,
      activeCredits: activeCredits ?? this.activeCredits,
      supplierCredits: supplierCredits ?? this.supplierCredits,
      financialSummary: financialSummary ?? this.financialSummary,
      salesFilter: salesFilter ?? this.salesFilter,
      customStartDate: customStartDate ?? this.customStartDate,
      customEndDate: customEndDate ?? this.customEndDate,
      selectedWarehouseId:
          clearWarehouse
              ? null
              : (selectedWarehouseId ?? this.selectedWarehouseId),
      selectedWarehouseName:
          clearWarehouse
              ? null
              : (selectedWarehouseName ?? this.selectedWarehouseName),
      isSalesLoading: isSalesLoading ?? this.isSalesLoading,
      isBackgroundLoading: isBackgroundLoading ?? this.isBackgroundLoading,
      backgroundError:
          clearBackgroundError
              ? null
              : (backgroundError ?? this.backgroundError),
    );
  }

  @override
  List<Object?> get props => [
    inventory,
    sales,
    overview,
    criticalBatches,
    topCustomers,
    topCustomersPeriod,
    isTopCustomersLoading,
    stagnantProducts,
    activeCredits,
    supplierCredits,
    financialSummary,
    salesFilter,
    customStartDate,
    customEndDate,
    selectedWarehouseId,
    selectedWarehouseName,
    isSalesLoading,
    isBackgroundLoading,
    backgroundError,
  ];
}

class DashboardError extends DashboardState {
  final String message;
  final bool isNetworkError;

  const DashboardError(this.message, {this.isNetworkError = false});

  @override
  List<Object> get props => [message, isNetworkError];
}
