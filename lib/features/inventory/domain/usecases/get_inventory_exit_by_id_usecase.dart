import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';

@injectable
class GetInventoryExitByIdUseCase {
  final InventoryExitsRepository repository;

  GetInventoryExitByIdUseCase(this.repository);

  Future<Either<Failure, InventoryExitEntity?>> call(String exitId) {
    return repository.getExitById(exitId);
  }
}
