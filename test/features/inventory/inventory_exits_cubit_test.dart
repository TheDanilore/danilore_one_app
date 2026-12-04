import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_exit_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exits_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_exit_items_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_exit_by_id_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_exits_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exits/inventory_exits_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeExitsRepo implements InventoryExitsRepository {
  Future<Either<Failure, InventoryExitsPageEntity>> Function({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy,
    bool sortAscending,
  })?
  onGetExits;

  Future<Either<Failure, List<InventoryExitItemModel>>> Function(String exitId)?
  onGetExitItems;

  int getExitItemsCalls = 0;

  @override
  Future<Either<Failure, InventoryExitsPageEntity>> getExits({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
    bool sortAscending = false,
  }) {
    if (onGetExits != null) {
      return onGetExits!(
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
        InventoryExitsPageEntity(
          items: [],
          totalCount: 0,
          totalCost: 0.0,
          totalUnits: 0,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, InventoryExitEntity?>> getExitById(String exitId) =>
      Future.value(const Right(null));

  @override
  Future<Either<Failure, List<InventoryExitItemModel>>> getExitItems(
    String exitId,
  ) {
    getExitItemsCalls++;
    if (onGetExitItems != null) {
      return onGetExitItems!(exitId);
    }
    return Future.value(const Right([]));
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getBatchesForVariant(
    String variantId,
    String warehouseId,
  ) => Future.value(const Right([]));

  @override
  Future<Either<Failure, void>> saveExitTransaction({
    required String warehouseId,
    required String reason,
    required String? notes,
    required String? createdByProfileId,
    required List items,
    String? idempotencyKey,
  }) => Future.value(const Right(null));
}

class _FakeWarehousesUC implements GetActiveWarehousesUseCase {
  @override
  Future<List<WarehouseEntity>> call({bool forceRefresh = false}) async =>
      const [
        WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InventoryExitEntity _sampleExit(String id, {double totalCost = 45.0}) =>
    InventoryExitEntity(
      id: id,
      warehouseId: 'wh-1',
      warehouseName: 'Tienda Principal',
      reason: 'MERMA',
      createdAt: DateTime(2026, 12, 1, 10),
      totalCost: totalCost,
      itemCount: 1,
      totalUnits: 3,
    );

void main() {
  late _FakeExitsRepo repo;
  late InventoryExitsCubit cubit;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _FakeExitsRepo();
    cubit = InventoryExitsCubit(
      getExitsUseCase: GetInventoryExitsUseCase(repo),
      getItemsUseCase: GetExitItemsUseCase(repo),
      getExitByIdUseCase: GetInventoryExitByIdUseCase(repo),
      getActiveWarehouses: _FakeWarehousesUC(),
      draftService: InventoryExitDraftService(),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('initLoad carga salidas con KPIs globales del servidor', () async {
    repo.onGetExits = ({
      required int start,
      required int end,
      String? searchQuery,
      String? warehouseFilter,
      DateTime? startDate,
      DateTime? endDate,
      String sortBy = 'created_at',
      bool sortAscending = false,
    }) async {
      return Right(
        InventoryExitsPageEntity(
          items: [_sampleExit('exit-1', totalCost: 80.0)],
          totalCount: 18,
          totalCost: 1450.5,
          totalUnits: 92,
        ),
      );
    };

    await cubit.initLoad();

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.exits.length, equals(1));
    expect(cubit.state.totalRecords, equals(18));
    expect(cubit.state.totalCost, equals(1450.5));
    expect(cubit.state.totalUnits, equals(92));
    expect(cubit.state.availableWarehouses, contains('Tienda Principal'));
  });

  test(
    'descarta respuestas obsoletas de búsquedas rápidas (_requestId)',
    () async {
      final firstCompleter =
          Completer<Either<Failure, InventoryExitsPageEntity>>();
      final secondCompleter =
          Completer<Either<Failure, InventoryExitsPageEntity>>();
      var callCount = 0;

      repo.onGetExits = ({
        required int start,
        required int end,
        String? searchQuery,
        String? warehouseFilter,
        DateTime? startDate,
        DateTime? endDate,
        String sortBy = 'created_at',
        bool sortAscending = false,
      }) {
        callCount++;
        return callCount == 1 ? firstCompleter.future : secondCompleter.future;
      };

      final f1 = cubit.loadExits(isRefresh: true);
      final f2 = cubit.loadExits(isRefresh: true);

      secondCompleter.complete(
        Right(
          InventoryExitsPageEntity(
            items: [_sampleExit('fresh')],
            totalCount: 1,
            totalCost: 45,
            totalUnits: 3,
          ),
        ),
      );
      await f2;

      firstCompleter.complete(
        Right(
          InventoryExitsPageEntity(
            items: [_sampleExit('stale')],
            totalCount: 99,
            totalCost: 999,
            totalUnits: 50,
          ),
        ),
      );
      await f1;

      expect(cubit.state.exits.first.id, equals('fresh'));
      expect(cubit.state.totalRecords, equals(1));
    },
  );

  test(
    'loadExitItems usa caché LRU acotado (máx 20) sin RTT repetido',
    () async {
      repo.onGetExitItems = (exitId) async {
        return Right([
          InventoryExitItemModel(
            id: 'item-$exitId',
            exitId: exitId,
            productId: 'prod-1',
            variantId: 'var-1',
            quantity: 2,
            productName: 'Producto $exitId',
          ),
        ]);
      };

      final r1 = await cubit.loadExitItems('e-0');
      final r2 = await cubit.loadExitItems('e-0');
      expect(r1.isRight(), isTrue);
      expect(r2.isRight(), isTrue);
      expect(repo.getExitItemsCalls, equals(1));

      for (var i = 1; i <= 20; i++) {
        await cubit.loadExitItems('e-$i');
      }
      expect(repo.getExitItemsCalls, equals(21));

      // e-0 fue expulsado al superar el límite LRU de 20 entradas
      await cubit.loadExitItems('e-0');
      expect(repo.getExitItemsCalls, equals(22));
    },
  );

  test(
    'setSort actualiza columna y ordenamiento y expone error explícito',
    () async {
      String? capturedSortBy;
      bool? capturedAsc;

      repo.onGetExits = ({
        required int start,
        required int end,
        String? searchQuery,
        String? warehouseFilter,
        DateTime? startDate,
        DateTime? endDate,
        String sortBy = 'created_at',
        bool sortAscending = false,
      }) async {
        capturedSortBy = sortBy;
        capturedAsc = sortAscending;
        return const Left(NetworkFailure());
      };

      cubit.setSort('total', true);
      await Future<void>.delayed(Duration.zero);

      expect(capturedSortBy, equals('total'));
      expect(capturedAsc, isTrue);
      expect(cubit.state.sortBy, equals('total'));
      expect(cubit.state.sortAscending, isTrue);
      expect(cubit.state.errorMessage, contains('Sin conexión'));
    },
  );
}
