import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_repository.dart';

@injectable
class GetInventoryBatchesBundleUseCase {
  final InventoryRepository _repository;

  GetInventoryBatchesBundleUseCase(this._repository);

  Future<Either<Failure, InventoryBatchesPageBundle>> call({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
    bool forceRefresh = false,
  }) {
    return _repository.getBatchesPageBundle(
      page: page,
      pageSize: pageSize,
      search: search,
      statusFilter: statusFilter,
      warehouseId: warehouseId,
      forceRefresh: forceRefresh,
    );
  }

  InventoryBatchesPageBundle? getCached({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
  }) {
    return _repository.getCachedBatchesPageBundle(
      page: page,
      pageSize: pageSize,
      search: search,
      statusFilter: statusFilter,
      warehouseId: warehouseId,
    );
  }
}
