import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exits_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';

@injectable
class GetInventoryExitsUseCase {
  final InventoryExitsRepository repository;

  GetInventoryExitsUseCase(this.repository);

  Future<Either<Failure, InventoryExitsPageEntity>> call({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
    bool sortAscending = false,
  }) {
    return repository.getExits(
      start: start,
      end: end,
      searchQuery: searchQuery,
      warehouseFilter: warehouseFilter,
      startDate: startDate,
      endDate: endDate,
      sortBy: sortBy,
      sortAscending: sortAscending,
    );
  }
}
