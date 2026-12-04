import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_financial_accounts_usecase.dart';
import 'package:danilore_one_app/features/inventory/data/cache/entry_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_entry_catalog_cache.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_entry_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entries_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/create_inventory_entry_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_open_cash_shifts_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entry_form/inventory_entry_form_cubit.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_order_items_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_active_suppliers_uc.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_by_id_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFormEntriesRepo implements InventoryEntriesRepository {
  final List<Map<String, dynamic>> createCalls = [];
  bool failNextCreate = false;
  bool failShifts = false;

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
  }) async {
    createCalls.add({
      'paymentMode': paymentMode,
      'accountId': accountId,
      'activeShiftId': activeShiftId,
      'idempotencyKey': idempotencyKey,
    });
    if (failNextCreate) {
      failNextCreate = false;
      return const Left(NetworkFailure());
    }
    return const Right('entry-created-1');
  }

  @override
  Future<Either<Failure, Map<String, String>>> getOpenCashShifts() async {
    if (failShifts) return const Left(NetworkFailure());
    return const Right({'acc-caja': 'shift-open-1'});
  }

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
  }) async => const Right(
    InventoryEntriesPageEntity(items: [], totalCount: 0, totalInvestment: 0),
  );

  @override
  Future<Either<Failure, InventoryEntryEntity?>> getEntryById(
    String entryId,
  ) async => const Right(null);

  @override
  Future<Either<Failure, List<InventoryEntryItemEntity>>> getEntryItems(
    String entryId,
  ) async => const Right([]);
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

class _FakeSuppliersUC implements GetActiveSuppliersUseCase {
  @override
  Future<Either<Failure, List<SupplierEntity>>> call({
    bool forceRefresh = false,
  }) async => const Right([
    SupplierEntity(id: 'sup-1', name: 'Proveedor Test', isActive: true),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountsUC implements GetFinancialAccountsUseCase {
  @override
  Future<List<FinancialAccountEntity>> call({
    required int page,
    required int pageSize,
    bool force = false,
  }) async => [
    FinancialAccountEntity(
      id: 'acc-caja',
      name: 'Caja Principal',
      type: 'CAJA',
      balance: 500.0,
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetPoByIdUC implements GetPurchaseOrderByIdUseCase {
  @override
  Future<Either<Failure, Map<String, dynamic>>> call(String id) async =>
      const Right({
        'id': 'po-1',
        'warehouse_id': 'wh-1',
        'supplier_id': 'sup-1',
      });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFetchPoItemsUC implements FetchPurchaseOrderItemsUseCase {
  @override
  Future<Either<Failure, List<PurchaseOrderItemEntity>>> call(
    String poId, {
    bool forceRefresh = false,
  }) async => const Right([
    PurchaseOrderItemEntity(
      productId: 'p-1',
      variantId: 'v-1',
      productName: 'Urea Saco',
      variantAttrs: 'Saco 50kg',
      quantityOrdered: 10,
      quantityReceived: 0,
      unitCost: 50,
      batchNumber: 'DEFAULT',
      usesBatches: false,
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeFormEntriesRepo repo;
  late InventoryEntryDraftService draftService;
  late InventoryEntryFormCubit cubit;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    InventoryEntryCatalogCache.instance.clear();
    EntryProductCache.instance.clear();
    repo = _FakeFormEntriesRepo();
    draftService = InventoryEntryDraftService();
    cubit = InventoryEntryFormCubit(
      getActiveWarehouses: _FakeWarehousesUC(),
      getActiveSuppliers: _FakeSuppliersUC(),
      getActiveAccounts: _FakeAccountsUC(),
      createInventoryEntry: CreateInventoryEntryUseCase(repo),
      getPurchaseOrderById: _FakeGetPoByIdUC(),
      getOpenCashShifts: GetOpenCashShiftsUseCase(repo),
      fetchPurchaseOrderItems: _FakeFetchPoItemsUC(),
      draftService: draftService,
    );
  });

  tearDown(() async {
    InventoryEntryCatalogCache.instance.clear();
    EntryProductCache.instance.clear();
    await cubit.close();
  });

  test(
    'InventoryEntryDraftService.hasDraft retorna false si items está vacío',
    () async {
      SharedPreferences.setMockInitialValues({
        'inventory_entry_draft': jsonEncode({
          'warehouseId': 'wh-1',
          'items': [],
        }),
      });

      expect(await draftService.hasDraft(), false);
    },
  );

  test(
    'handleScannedProduct asigna batchNumber DEFAULT cuando el producto no usa lotes',
    () async {
      await cubit.init();
      const product = ProductEntity(
        id: 'p-1',
        name: 'Urea 50kg',
        usesBatches: false,
        productVariants: [
          ProductVariantEntity(id: 'v-1', productId: 'p-1', unitCost: 120.0),
        ],
      );

      final added = cubit.handleScannedProduct(product: product);

      expect(added, true);
      expect(cubit.state.items.length, 1);
      expect(cubit.state.items.first.batchNumber, 'DEFAULT');
    },
  );

  test(
    'saveEntry reutiliza idempotencyKey en reintentos de red y limpia cuenta en AJUSTE',
    () async {
      await cubit.init();
      cubit.setPaymentMode('AJUSTE');
      cubit.addItem(
        const InventoryEntryItemEntity(
          productId: 'p-1',
          productName: 'Urea 50kg',
          variantId: 'v-1',
          variantLabel: 'Estándar',
          usesBatches: false,
          quantity: 2,
          unitCost: 100,
          batchNumber: 'DEFAULT',
        ),
      );

      repo.failNextCreate = true;
      await cubit.saveEntry('Primer intento');
      expect(cubit.state.isSuccess, false);
      expect(cubit.state.errorMessage, isNotEmpty);

      // Reintento tras error de red: debe mantener la misma llave
      await cubit.saveEntry('Segundo intento');
      expect(cubit.state.isSuccess, true);
      expect(repo.createCalls.length, 2);
      expect(
        repo.createCalls[0]['idempotencyKey'],
        equals(repo.createCalls[1]['idempotencyKey']),
      );
      expect(repo.createCalls[1]['idempotencyKey'], isNotNull);
      expect(repo.createCalls[1]['paymentMode'], 'AJUSTE');
      expect(repo.createCalls[1]['accountId'], isNull);
      expect(repo.createCalls[1]['activeShiftId'], isNull);
    },
  );

  test(
    'saveEntry en recepción de Orden de Compra envía ORDEN_COMPRA sin accountId ni shiftId',
    () async {
      await cubit.init(purchaseOrderId: 'po-1');
      await cubit.saveEntry('Recepción parcial');

      expect(cubit.state.isSuccess, true);
      expect(repo.createCalls.single['paymentMode'], 'ORDEN_COMPRA');
      expect(repo.createCalls.single['accountId'], isNull);
      expect(repo.createCalls.single['activeShiftId'], isNull);
    },
  );

  test(
    'validate informa error de conexión cuando falló la carga de turnos de caja',
    () async {
      repo.failShifts = true;
      await cubit.init();
      cubit.addItem(
        const InventoryEntryItemEntity(
          productId: 'p-1',
          productName: 'Urea 50kg',
          variantId: 'v-1',
          variantLabel: 'Estándar',
          usesBatches: false,
          quantity: 1,
          unitCost: 50,
          batchNumber: 'DEFAULT',
        ),
      );

      final isValid = cubit.validate('');
      expect(isValid, false);
      expect(cubit.state.errorMessage, contains('falta de conexión'));
    },
  );
}
