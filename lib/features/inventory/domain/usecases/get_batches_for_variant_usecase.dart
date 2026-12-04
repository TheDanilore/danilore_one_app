import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';

@injectable
class GetBatchesForVariantUseCase {
  final InventoryExitsRepository repository;

  GetBatchesForVariantUseCase(this.repository);

  Future<Either<Failure, List<Map<String, dynamic>>>> call(
    String variantId,
    String warehouseId,
  ) {
    return repository.getBatchesForVariant(variantId, warehouseId);
  }
}
