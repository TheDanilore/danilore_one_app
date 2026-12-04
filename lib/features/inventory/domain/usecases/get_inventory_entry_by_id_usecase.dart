import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';

@injectable
class GetInventoryEntryByIdUseCase {
  final InventoryEntriesRepository repository;

  GetInventoryEntryByIdUseCase(this.repository);

  Future<Either<Failure, InventoryEntryEntity?>> call(String entryId) {
    return repository.getEntryById(entryId);
  }
}
