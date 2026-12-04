import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entries_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';

abstract class InventoryEntriesRepository {
  Future<Either<Failure, String>> createInventoryEntry({
    required List<InventoryEntryItemEntity> items,
    required String warehouseId,
    required String? supplierId,
    required String? purchaseOrderId,
    required String paymentMode,
    required String? accountId,
    required String? activeShiftId,
    required String documentType,
    required String? documentNumber,
    required DateTime? documentDate,
    required String notes,
    String? idempotencyKey,
  });

  Future<Either<Failure, InventoryEntriesPageEntity>> getEntries({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
    bool sortAscending = false,
  });

  Future<Either<Failure, List<InventoryEntryItemEntity>>> getEntryItems(
    String entryId,
  );

  Future<Either<Failure, InventoryEntryEntity?>> getEntryById(String entryId);

  Future<Either<Failure, Map<String, String>>> getOpenCashShifts();
}
