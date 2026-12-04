import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entries_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';

@injectable
class GetInventoryEntriesUseCase {
  final InventoryEntriesRepository repository;

  GetInventoryEntriesUseCase(this.repository);

  Future<Either<Failure, InventoryEntriesPageEntity>> call({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
    bool sortAscending = false,
  }) {
    return repository.getEntries(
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
