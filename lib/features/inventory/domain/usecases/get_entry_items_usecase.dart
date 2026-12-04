import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';

@injectable
class GetEntryItemsUseCase {
  final InventoryEntriesRepository repository;

  GetEntryItemsUseCase(this.repository);

  Future<Either<Failure, List<InventoryEntryItemEntity>>> call(String entryId) {
    return repository.getEntryItems(entryId);
  }
}
