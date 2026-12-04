import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/repositories/dashboard_repository.dart';

@lazySingleton
class GetDashboardBundleUseCase {
  final DashboardRepository _repository;

  GetDashboardBundleUseCase(this._repository);

  Future<Either<Failure, DashboardBundleEntity>> call({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int daysThreshold = 30,
    int limit = 5,
    bool forceRefresh = false,
  }) {
    return _repository.getDashboardBundle(
      filter: filter,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
      warehouseId: warehouseId,
      daysThreshold: daysThreshold,
      limit: limit,
      forceRefresh: forceRefresh,
    );
  }
}

@lazySingleton
class GetDashboardSalesBundleUseCase {
  final DashboardRepository _repository;

  GetDashboardSalesBundleUseCase(this._repository);

  Future<Either<Failure, DashboardSalesBundleEntity>> call({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  }) {
    return _repository.getDashboardSalesBundle(
      filter: filter,
      customStartDate: customStartDate,
      customEndDate: customEndDate,
      warehouseId: warehouseId,
      limit: limit,
      forceRefresh: forceRefresh,
    );
  }
}

@lazySingleton
class GetTopCustomersPeriodUseCase {
  final DashboardRepository _repository;

  GetTopCustomersPeriodUseCase(this._repository);

  Future<Either<Failure, List<CustomerEntity>>> call({
    required TopCustomersPeriod period,
    int limit = 5,
    bool forceRefresh = false,
  }) {
    return _repository.getTopCustomersForPeriod(
      period: period,
      limit: limit,
      forceRefresh: forceRefresh,
    );
  }
}

@lazySingleton
class ClearDashboardCacheUseCase {
  final DashboardRepository _repository;

  ClearDashboardCacheUseCase(this._repository);

  void call() => _repository.clearCache();
}
