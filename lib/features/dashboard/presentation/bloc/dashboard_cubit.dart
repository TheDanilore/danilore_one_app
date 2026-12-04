import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/usecases/get_dashboard_bundle_usecase.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';

@lazySingleton
class DashboardCubit extends Cubit<DashboardState> {
  final GetDashboardBundleUseCase getDashboardBundle;
  final GetDashboardSalesBundleUseCase getDashboardSalesBundle;
  final GetTopCustomersPeriodUseCase getTopCustomersPeriod;
  final ClearDashboardCacheUseCase clearDashboardCache;

  int _activeLoadId = 0;
  int _topCustomersLoadId = 0;

  DashboardCubit({
    required this.getDashboardBundle,
    required this.getDashboardSalesBundle,
    required this.getTopCustomersPeriod,
    required this.clearDashboardCache,
  }) : super(const DashboardInitial());

  /// Carga o refresca el Dashboard completo en 1 único RTT (`get_dashboard_bundle_rpc`).
  Future<void> loadDashboardData({
    bool forceRefresh = false,
    bool background = false,
  }) async {
    final loadId = ++_activeLoadId;
    final currentState = state;
    final hasExistingData = currentState is DashboardLoaded;

    if (hasExistingData) {
      _safeEmit(
        currentState.copyWith(
          isBackgroundLoading: true,
          clearBackgroundError: true,
        ),
      );
    } else if (!background) {
      _safeEmit(const DashboardLoading());
    }

    final activeFilter =
        hasExistingData ? currentState.salesFilter : SalesTimeFilter.today;
    final activeStartDate =
        hasExistingData ? currentState.customStartDate : null;
    final activeEndDate = hasExistingData ? currentState.customEndDate : null;
    final activeWarehouseId =
        hasExistingData ? currentState.selectedWarehouseId : null;
    final activeWarehouseName =
        hasExistingData ? currentState.selectedWarehouseName : null;

    final result = await getDashboardBundle(
      filter: activeFilter,
      customStartDate: activeStartDate,
      customEndDate: activeEndDate,
      warehouseId: activeWarehouseId,
      forceRefresh: forceRefresh,
    );

    if (loadId != _activeLoadId || isClosed) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Error cargando bundle de dashboard: ${failure.message}',
          tag: 'DASHBOARD_CUBIT',
        );
        if (hasExistingData) {
          _safeEmit(
            currentState.copyWith(
              isBackgroundLoading: false,
              backgroundError: failure.message,
            ),
          );
        } else {
          _safeEmit(
            DashboardError(
              failure.message,
              isNetworkError: failure is NetworkFailure,
            ),
          );
        }
      },
      (bundle) {
        _safeEmit(
          DashboardLoaded(
            inventory: bundle.inventory,
            sales: bundle.sales,
            overview: bundle.overview,
            criticalBatches: bundle.criticalBatches,
            topCustomers: bundle.topCustomers,
            topCustomersPeriod: TopCustomersPeriod.allTime,
            isTopCustomersLoading: false,
            stagnantProducts: bundle.stagnantProducts,
            activeCredits: bundle.activeCredits,
            supplierCredits: bundle.supplierCredits,
            financialSummary: bundle.financialSummary,
            salesFilter: activeFilter,
            customStartDate: activeStartDate,
            customEndDate: activeEndDate,
            selectedWarehouseId: activeWarehouseId,
            selectedWarehouseName: activeWarehouseName,
            isSalesLoading: false,
            isBackgroundLoading: false,
          ),
        );
      },
    );
  }

  /// Cambia el almacén activo y recarga en 1 RTT sin race conditions.
  Future<void> updateWarehouseFilter({
    String? warehouseId,
    String? warehouseName,
  }) async {
    final currentState = state;
    if (currentState is! DashboardLoaded) return;
    if (currentState.selectedWarehouseId == warehouseId) return;

    final loadId = ++_activeLoadId;

    _safeEmit(
      currentState.copyWith(
        selectedWarehouseId: warehouseId,
        selectedWarehouseName: warehouseName,
        clearWarehouse: warehouseId == null,
        isBackgroundLoading: true,
        clearBackgroundError: true,
      ),
    );

    final result = await getDashboardBundle(
      filter: currentState.salesFilter,
      customStartDate: currentState.customStartDate,
      customEndDate: currentState.customEndDate,
      warehouseId: warehouseId,
      forceRefresh: true,
    );

    if (loadId != _activeLoadId || isClosed) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Fallo al cambiar almacén en dashboard: ${failure.message}',
          tag: 'DASHBOARD_CUBIT',
        );
        final latest = state;
        if (latest is DashboardLoaded) {
          _safeEmit(
            latest.copyWith(
              isBackgroundLoading: false,
              backgroundError: failure.message,
            ),
          );
        }
      },
      (bundle) {
        _safeEmit(
          DashboardLoaded(
            inventory: bundle.inventory,
            sales: bundle.sales,
            overview: bundle.overview,
            criticalBatches: bundle.criticalBatches,
            topCustomers:
                bundle.topCustomers.isNotEmpty
                    ? bundle.topCustomers
                    : currentState.topCustomers,
            topCustomersPeriod: TopCustomersPeriod.allTime,
            isTopCustomersLoading: false,
            stagnantProducts: bundle.stagnantProducts,
            activeCredits: bundle.activeCredits,
            supplierCredits: bundle.supplierCredits,
            financialSummary: bundle.financialSummary,
            salesFilter: currentState.salesFilter,
            customStartDate: currentState.customStartDate,
            customEndDate: currentState.customEndDate,
            selectedWarehouseId: warehouseId,
            selectedWarehouseName: warehouseName,
            isSalesLoading: false,
            isBackgroundLoading: false,
          ),
        );
      },
    );
  }

  /// Cambia únicamente el filtro temporal de ventas en 1 RTT (`get_dashboard_sales_bundle_rpc`).
  Future<void> updateSalesFilter(
    SalesTimeFilter filter, {
    DateTime? customStartDate,
    DateTime? customEndDate,
  }) async {
    final currentState = state;
    if (currentState is! DashboardLoaded) return;

    final loadId = ++_activeLoadId;

    _safeEmit(
      currentState.copyWith(
        salesFilter: filter,
        customStartDate: customStartDate,
        customEndDate: customEndDate,
        isSalesLoading: true,
        clearBackgroundError: true,
      ),
    );

    final result = await getDashboardSalesBundle(
      filter: filter,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
      warehouseId: currentState.selectedWarehouseId,
    );

    if (loadId != _activeLoadId || isClosed) return;

    final latest = state;
    if (latest is! DashboardLoaded) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Fallo al actualizar filtro de ventas: ${failure.message}',
          tag: 'DASHBOARD_CUBIT',
        );
        _safeEmit(
          latest.copyWith(
            isSalesLoading: false,
            backgroundError: failure.message,
          ),
        );
      },
      (salesBundle) {
        _safeEmit(
          latest.copyWith(
            sales: salesBundle.sales,
            overview: salesBundle.overview,
            clearOverview: salesBundle.overview == null,
            financialSummary: latest.financialSummary.copyWith(
              periodExpenses: salesBundle.periodExpenses,
              periodPurchases: salesBundle.periodPurchases,
            ),
            isSalesLoading: false,
            clearBackgroundError: true,
          ),
        );
      },
    );
  }

  /// Cambia el período del ranking VIP de clientes respetando Clean Architecture.
  Future<void> loadTopCustomersForPeriod(TopCustomersPeriod period) async {
    final currentState = state;
    if (currentState is! DashboardLoaded) return;
    if (currentState.topCustomersPeriod == period &&
        !currentState.isTopCustomersLoading) {
      return;
    }

    final loadId = ++_topCustomersLoadId;

    _safeEmit(
      currentState.copyWith(
        topCustomersPeriod: period,
        isTopCustomersLoading: true,
      ),
    );

    final result = await getTopCustomersPeriod(period: period, limit: 5);

    if (loadId != _topCustomersLoadId || isClosed) return;
    final latest = state;
    if (latest is! DashboardLoaded) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Fallo al cargar top clientes ($period): ${failure.message}',
          tag: 'DASHBOARD_CUBIT',
        );
        _safeEmit(
          latest.copyWith(
            isTopCustomersLoading: false,
            backgroundError: failure.message,
          ),
        );
      },
      (customers) {
        _safeEmit(
          latest.copyWith(
            topCustomers: customers,
            topCustomersPeriod: period,
            isTopCustomersLoading: false,
          ),
        );
      },
    );
  }

  Future<void> refresh() => loadDashboardData(forceRefresh: true);

  /// Limpia caché y reinicia el estado del singleton (ej. en cierre de sesión).
  void resetSession() {
    _activeLoadId++;
    _topCustomersLoadId++;
    clearDashboardCache();
    _safeEmit(const DashboardInitial());
  }

  void _safeEmit(DashboardState next) {
    if (!isClosed) {
      emit(next);
    }
  }
}
