import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';

class GetFilteredOrdersParams {
  final String? customerIdFilter;
  final String statusFilter;
  final String paymentStatusFilter;
  final String? warehouseIdFilter;
  final String? warehouseFilter;
  final DateTime? startDate;
  final DateTime? endDate;
  final String searchQuery;
  final int limit;
  final int offset;
  final bool forceRefresh;

  GetFilteredOrdersParams({
    this.customerIdFilter,
    required this.statusFilter,
    required this.paymentStatusFilter,
    this.warehouseIdFilter,
    this.warehouseFilter,
    this.startDate,
    this.endDate,
    required this.searchQuery,
    required this.limit,
    required this.offset,
    this.forceRefresh = false,
  });
}

@lazySingleton
class GetFilteredOrdersUc {
  final OrdersRepository repository;

  GetFilteredOrdersUc(this.repository);

  Future<Either<Failure, OrdersPageBundle>> call(
    GetFilteredOrdersParams params,
  ) {
    return repository.getFilteredOrders(
      customerIdFilter: params.customerIdFilter,
      statusFilter: params.statusFilter,
      paymentStatusFilter: params.paymentStatusFilter,
      warehouseIdFilter: params.warehouseIdFilter,
      warehouseFilter: params.warehouseFilter,
      startDate: params.startDate,
      endDate: params.endDate,
      searchQuery: params.searchQuery,
      limit: params.limit,
      offset: params.offset,
      forceRefresh: params.forceRefresh,
    );
  }

  OrdersPageBundle? getCached(GetFilteredOrdersParams params) {
    return repository.getCachedFilteredOrders(
      customerIdFilter: params.customerIdFilter,
      statusFilter: params.statusFilter,
      paymentStatusFilter: params.paymentStatusFilter,
      warehouseIdFilter: params.warehouseIdFilter,
      warehouseFilter: params.warehouseFilter,
      startDate: params.startDate,
      endDate: params.endDate,
      searchQuery: params.searchQuery,
      limit: params.limit,
      offset: params.offset,
    );
  }
}
