import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';

@injectable
class GetExitItemsUseCase {
  final InventoryExitsRepository repository;

  GetExitItemsUseCase(this.repository);

  Future<Either<Failure, List<InventoryExitItemModel>>> call(String exitId) {
    return repository.getExitItems(exitId);
  }
}
