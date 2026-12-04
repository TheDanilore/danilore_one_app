import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/data/cache/entry_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_entry_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entries_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_entry_items_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_entries_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_entry_by_id_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeInventoryEntriesRepo implements InventoryEntriesRepository {
  Future<Either<Failure, InventoryEntriesPageEntity>> Function({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
    bool sortAscending,
  })?
  onGetEntries;

  Future<Either<Failure, List<InventoryEntryItemEntity>>> Function(
    String entryId,
  )?
  onGetEntryItems;

  int getEntryItemsCalls = 0;

  @override
  Future<Either<Failure, InventoryEntriesPageEntity>> getEntries({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
    bool sortAscending = false,
  }) {
    if (onGetEntries != null) {
      return onGetEntries!(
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
    return Future.value(
      const Right(
        InventoryEntriesPageEntity(
          items: [],
          totalCount: 0,
          totalInvestment: 0.0,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, List<InventoryEntryItemEntity>>> getEntryItems(
    String entryId,
  ) {
    getEntryItemsCalls++;
    if (onGetEntryItems != null) {
      return onGetEntryItems!(entryId);
    }
    return Future.value(const Right([]));
  }

  @override
  Future<Either<Failure, InventoryEntryEntity?>> getEntryById(String entryId) =>
      Future.value(const Right(null));

  @override
  Future<Either<Failure, Map<String, String>>> getOpenCashShifts() =>
      Future.value(const Right({}));

  @override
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
  }) => Future.value(const Right('entry-new'));
}

class _FakeGetActiveWarehousesUseCase implements GetActiveWarehousesUseCase {
  @override
  Future<List<WarehouseEntity>> call({bool forceRefresh = false}) async {
    return const [
      WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InventoryEntryEntity _sampleEntry(String id, double amount) {
  return InventoryEntryEntity(
    id: id,
    warehouseId: 'wh-1',
    warehouseName: 'Tienda Principal',
    supplierName: 'AgroProveedor SAC',
    totalAmount: amount,
    documentType: 'FACTURA',
    documentNumber: 'F001-123',
    paymentMode: 'CONTADO',
    itemCount: 2,
    totalQuantity: 10,
    createdAt: DateTime.utc(2026, 11, 30, 23, 48),
  );
}

void main() {
  late _FakeInventoryEntriesRepo repo;
  late InventoryEntriesCubit cubit;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    EntryProductCache.instance.clear();
    repo = _FakeInventoryEntriesRepo();
    cubit = InventoryEntriesCubit(
      getInventoryEntries: GetInventoryEntriesUseCase(repo),
      getActiveWarehouses: _FakeGetActiveWarehousesUseCase(),
      getInventoryEntryById: GetInventoryEntryByIdUseCase(repo),
      getEntryItems: GetEntryItemsUseCase(repo),
      draftService: InventoryEntryDraftService(),
    );
  });

  tearDown(() async {
    EntryProductCache.instance.clear();
    await cubit.close();
  });

  test(
    'init carga páginas y conserva totalInvestment global del servidor',
    () async {
      repo.onGetEntries = ({
        required start,
        required end,
        searchQuery,
        warehouseFilter,
        startDate,
        endDate,
        sortBy,
        sortAscending = false,
      }) async {
        return Right(
          InventoryEntriesPageEntity(
            items: [_sampleEntry('e-1', 1200.0)],
            totalCount: 16,
            totalInvestment: 25842.50,
          ),
        );
      };

      await cubit.init();

      expect(cubit.state, isA<InventoryEntriesLoaded>());
      final loaded = cubit.state as InventoryEntriesLoaded;
      expect(loaded.entries.length, 1);
      expect(loaded.totalCount, 16);
      expect(loaded.totalPages, 2);
      expect(loaded.totalInvestment, 25842.50);
    },
  );

  test(
    'en error inicial emite InventoryEntriesError explícito (no empty state)',
    () async {
      repo.onGetEntries = ({
        required start,
        required end,
        searchQuery,
        warehouseFilter,
        startDate,
        endDate,
        sortBy,
        sortAscending = false,
      }) async {
        return const Left(NetworkFailure());
      };

      await cubit.init();

      expect(cubit.state, isA<InventoryEntriesError>());
      expect(
        (cubit.state as InventoryEntriesError).message,
        contains('conexión'),
      );
    },
  );

  test(
    'respuestas obsoletas de búsquedas lentas son descartadas por _requestId',
    () async {
      final firstCompleter =
          Completer<Either<Failure, InventoryEntriesPageEntity>>();
      final secondCompleter =
          Completer<Either<Failure, InventoryEntriesPageEntity>>();
      var callCount = 0;

      repo.onGetEntries = ({
        required start,
        required end,
        searchQuery,
        warehouseFilter,
        startDate,
        endDate,
        sortBy,
        sortAscending = false,
      }) {
        callCount++;
        if (callCount == 1) {
          return Future.value(
            Right(
              InventoryEntriesPageEntity(
                items: [_sampleEntry('initial', 100)],
                totalCount: 1,
                totalInvestment: 100,
              ),
            ),
          );
        }
        if (callCount == 2) return firstCompleter.future;
        return secondCompleter.future;
      };

      await cubit.init();

      final reqSlow = cubit.loadEntries(searchQuery: 'lento');
      final reqFast = cubit.loadEntries(searchQuery: 'rapido');

      // Resuelve primero el segundo request (más reciente)
      secondCompleter.complete(
        Right(
          InventoryEntriesPageEntity(
            items: [_sampleEntry('fast-entry', 500)],
            totalCount: 1,
            totalInvestment: 500,
          ),
        ),
      );
      await reqFast;

      // Ahora llega tarde el primero
      firstCompleter.complete(
        Right(
          InventoryEntriesPageEntity(
            items: [_sampleEntry('stale-entry', 999)],
            totalCount: 1,
            totalInvestment: 999,
          ),
        ),
      );
      await reqSlow;

      final loaded = cubit.state as InventoryEntriesLoaded;
      expect(loaded.searchQuery, 'rapido');
      expect(loaded.entries.first.id, 'fast-entry');
    },
  );

  test('fetchEntryItems usa caché LRU en llamadas repetidas', () async {
    repo.onGetEntryItems =
        (_) async => const Right([
          InventoryEntryItemEntity(
            productId: 'p-1',
            productName: 'Urea',
            variantId: 'v-1',
            variantLabel: 'Saco 50kg',
            usesBatches: false,
            quantity: 5,
            unitCost: 120,
            batchNumber: 'DEFAULT',
          ),
        ]);

    final res1 = await cubit.fetchEntryItems('entry-1');
    final res2 = await cubit.fetchEntryItems('entry-1');

    expect(res1.isRight(), true);
    expect(res2.isRight(), true);
    expect(repo.getEntryItemsCalls, 1);
  });

  test('markDirtyAndReload recarga la página 0 en segundo plano', () async {
    var version = 1;
    repo.onGetEntries = ({
      required start,
      required end,
      searchQuery,
      warehouseFilter,
      startDate,
      endDate,
      sortBy,
      sortAscending = false,
    }) async {
      return Right(
        InventoryEntriesPageEntity(
          items: [_sampleEntry('e-v$version', 100.0 * version)],
          totalCount: version,
          totalInvestment: 100.0 * version,
        ),
      );
    };

    await cubit.init();
    expect((cubit.state as InventoryEntriesLoaded).entries.first.id, 'e-v1');

    version = 2;
    await cubit.markDirtyAndReload();

    final loaded = cubit.state as InventoryEntriesLoaded;
    expect(loaded.entries.first.id, 'e-v2');
    expect(loaded.totalInvestment, 200.0);
  });
}
