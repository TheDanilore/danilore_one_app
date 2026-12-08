import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_exit_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exits_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/create_inventory_exit_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_exits_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_batches_for_variant_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/validators/inventory_exit_validator.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exit_form/inventory_exit_form_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exit_form/inventory_exit_form_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFormExitsRepo implements InventoryExitsRepository {
  List<Map<String, dynamic>> batches = [];
  bool failNextSave = false;
  final List<String?> capturedKeys = [];

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async => Right(batches);

  @override
  Future<Either<Failure, void>> saveExitTransaction({
    required String warehouseId,
    required String reason,
    required String? notes,
    required String? createdByProfileId,
    required List items,
    String? idempotencyKey,
  }) async {
    capturedKeys.add(idempotencyKey);
    if (failNextSave) {
      failNextSave = false;
      return const Left(NetworkFailure());
    }
    return const Right(null);
  }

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
  }) async => const Right(
    InventoryExitsPageEntity(
      items: [],
      totalCount: 0,
      totalCost: 0,
      totalUnits: 0,
    ),
  );

  @override
  Future<Either<Failure, InventoryExitEntity?>> getExitById(
    String exitId,
  ) async => const Right(null);

  @override
  Future<Either<Failure, List<InventoryExitItemModel>>> getExitItems(
    String exitId,
  ) async => const Right([]);
}

class _FakeWarehousesExitsUC implements GetActiveWarehousesExitsUseCase {
  @override
  Future<List<WarehouseEntity>> call() async => const [
    WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductModel _product({required bool usesBatches}) {
  const variant = ProductVariantModel(
    id: 'var-1',
    productId: 'prod-1',
    unitCost: 12.5,
  );
  return ProductModel(
    id: 'prod-1',
    name: 'Fertilizante NPK',
    usesBatches: usesBatches,
    productVariants: [variant],
  );
}

void main() {
  late _FakeFormExitsRepo repo;
  late InventoryExitFormCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = _FakeFormExitsRepo();
    cubit = InventoryExitFormCubit(
      getActiveWarehousesUseCase: _FakeWarehousesExitsUC(),
      createInventoryExitUseCase: CreateInventoryExitUseCase(repo),
      getBatchesForVariantUseCase: GetBatchesForVariantUseCase(repo),
      draftService: InventoryExitDraftService(),
    );
    await cubit.loadInitialData();
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'resolveScannedVariant auto-selecciona primer lote en producto sin lotes',
    () async {
      final p = _product(usesBatches: false);
      repo.batches = [
        {
          'id': 'batch-default',
          'batch_number': 'DEFAULT',
          'available_quantity': 10,
          'expiry_date': null,
        },
      ];

      final res = await cubit.resolveScannedVariant(p, p.defaultVariant!);
      expect(res, isA<ExitScanAutoAdded>());
      expect(cubit.state.items.length, equals(1));
      expect(
        cubit.state.items.first.selectedBatch?['id'],
        equals('batch-default'),
      );
    },
  );

  test(
    'resolveScannedVariant auto-selecciona lote FEFO cuando usesBatches=true y hay 1 lote',
    () async {
      final p = _product(usesBatches: true);
      repo.batches = [
        {
          'id': 'batch-l1',
          'batch_number': 'L-001',
          'available_quantity': 5,
          'expiry_date': '2027-01-15',
        },
      ];

      final res = await cubit.resolveScannedVariant(p, p.defaultVariant!);
      expect(res, isA<ExitScanAutoAdded>());
      expect(
        cubit.state.items.first.selectedBatch?['batch_number'],
        equals('L-001'),
      );
    },
  );

  test(
    'resolveScannedVariant solicita selección cuando usesBatches=true y >1 lote',
    () async {
      final p = _product(usesBatches: true);
      repo.batches = [
        {
          'id': 'batch-b',
          'batch_number': 'L-B',
          'available_quantity': 4,
          'expiry_date': '2027-06-01',
        },
        {
          'id': 'batch-a',
          'batch_number': 'L-A',
          'available_quantity': 3,
          'expiry_date': '2027-02-01',
        },
      ];

      final res = await cubit.resolveScannedVariant(p, p.defaultVariant!);
      expect(res, isA<ExitScanNeedsBatchSelection>());
      final batches = (res as ExitScanNeedsBatchSelection).batches;
      expect(batches.first['id'], equals('batch-a'));
      expect(cubit.state.items, isEmpty);
    },
  );

  test('resolveScannedVariant retorna noStock cuando no hay stock', () async {
    final p = _product(usesBatches: false);
    repo.batches = [];

    final res = await cubit.resolveScannedVariant(p, p.defaultVariant!);
    expect(res, isA<ExitScanNoStock>());
    expect(cubit.state.items, isEmpty);
  });

  test('InventoryExitValidator rechaza lote nulo y exceso de stock', () {
    final p = _product(usesBatches: false);
    final nullBatchItem = ExitItemUI(
      product: p,
      variant: p.defaultVariant!,
      selectedBatch: null,
      quantity: 1,
      unitCost: 12.5,
    );
    expect(
      InventoryExitValidator.validate(
        selectedWarehouseId: 'wh-1',
        selectedReason: 'MERMA',
        items: [nullBatchItem],
      ),
      isNotNull,
    );

    final excessItem = ExitItemUI(
      product: p,
      variant: p.defaultVariant!,
      selectedBatch: const {
        'id': 'batch-1',
        'batch_number': 'DEFAULT',
        'available_quantity': 2,
      },
      quantity: 5,
      unitCost: 12.5,
    );
    expect(
      InventoryExitValidator.validate(
        selectedWarehouseId: 'wh-1',
        selectedReason: 'MERMA',
        items: [excessItem],
      ),
      contains('supera el stock disponible'),
    );
  });

  test(
    'saveExit reutiliza idempotencyKey tras fallo de red y la limpia al éxito',
    () async {
      final p = _product(usesBatches: false);
      cubit.addItem(
        ExitItemUI(
          product: p,
          variant: p.defaultVariant!,
          selectedBatch: const {
            'id': 'batch-1',
            'batch_number': 'DEFAULT',
            'available_quantity': 10,
          },
          quantity: 2,
          unitCost: 12.5,
        ),
      );

      repo.failNextSave = true;
      await cubit.saveExit('Merma prueba');
      expect(cubit.state.isSuccess, isFalse);
      expect(repo.capturedKeys.length, equals(1));
      expect(repo.capturedKeys.first, isNotNull);

      await cubit.saveExit('Merma prueba');
      expect(cubit.state.isSuccess, isTrue);
      expect(repo.capturedKeys.length, equals(2));
      expect(repo.capturedKeys[1], equals(repo.capturedKeys[0]));
    },
  );
}
