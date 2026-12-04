import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exits_page_entity.dart';

abstract class InventoryExitsRepository {
  Future<Either<Failure, InventoryExitsPageEntity>> getExits({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
    bool sortAscending = false,
  });

  Future<Either<Failure, InventoryExitEntity?>> getExitById(String exitId);

  Future<Either<Failure, List<InventoryExitItemModel>>> getExitItems(
    String exitId,
  );

  Future<Either<Failure, List<Map<String, dynamic>>>> getBatchesForVariant(
    String variantId,
    String warehouseId,
  );

  Future<Either<Failure, void>> saveExitTransaction({
    required String warehouseId,
    required String reason,
    required String? notes,
    required String? createdByProfileId,
    required List<dynamic> items,
    String? idempotencyKey,
  });
}
