import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';

@injectable
class CreateInventoryExitUseCase {
  final InventoryExitsRepository repository;

  CreateInventoryExitUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required String warehouseId,
    required String reason,
    required String? notes,
    required String? createdByProfileId,
    required List<dynamic> items,
    String? idempotencyKey,
  }) {
    return repository.saveExitTransaction(
      warehouseId: warehouseId,
      reason: reason,
      notes: notes,
      createdByProfileId: createdByProfileId,
      items: items,
      idempotencyKey: idempotencyKey,
    );
  }
}
