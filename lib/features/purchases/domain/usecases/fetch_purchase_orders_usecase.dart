import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_orders_page_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';

@lazySingleton
class FetchPurchaseOrdersUseCase {
  final PurchaseOrdersRepository repository;

  FetchPurchaseOrdersUseCase(this.repository);

  Future<Either<Failure, PurchaseOrdersPageEntity>> call({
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
  }) {
    return repository.fetchOrders(
      page: page,
      pageSize: pageSize,
      searchText: searchText,
      statusFilter: statusFilter,
      warehouseFilter: warehouseFilter,
      startDate: startDate,
      endDate: endDate,
      sortBy: sortBy,
      sortAscending: sortAscending,
      forceRefresh: forceRefresh,
    );
  }
}
