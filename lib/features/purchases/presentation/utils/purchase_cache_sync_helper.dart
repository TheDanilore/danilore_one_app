import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credits_repository.dart';

/// Sincroniza cachés de créditos de proveedores y dashboard tras registrar
/// un abono o modificar una orden de compra.
class PurchaseCacheSyncHelper {
  PurchaseCacheSyncHelper._();

  static void invalidateCreditsAndDashboard() {
    if (sl.isRegistered<SupplierCreditsRepository>()) {
      sl<SupplierCreditsRepository>().invalidateCache();
    }
    if (sl.isRegistered<DashboardRepository>()) {
      sl<DashboardRepository>().clearCache();
    }
    if (sl.isRegistered<DashboardCubit>()) {
      sl<DashboardCubit>().loadDashboardData(
        forceRefresh: true,
        background: true,
      );
    }
  }
}
