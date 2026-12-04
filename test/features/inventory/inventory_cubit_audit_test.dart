import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_lru_cache.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_batches_bundle_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_stock_bundle_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory/inventory_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory/inventory_state.dart';

class _FakeInventoryRepo implements InventoryRepository {
  final InventoryLruCache cache = InventoryLruCache.instance;

  Future<Either<Failure, InventoryStockPageBundle>> Function({
    required int page,
    required int pageSize,
    required String search,
    required String categoryName,
    required String stockStatus,
    String? warehouseId,
    required bool forceRefresh,
  })?
  onGetStockBundle;

  Future<Either<Failure, InventoryBatchesPageBundle>> Function({
    required int page,
    required int pageSize,
    required String search,
    required String statusFilter,
    String? warehouseId,
    required bool forceRefresh,
  })?
  onGetBatchesBundle;

  @override
  Future<Either<Failure, InventoryStockPageBundle>> getStockPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
    bool forceRefresh = false,
  }) async {
    if (onGetStockBundle != null) {
      return onGetStockBundle!(
        page: page,
        pageSize: pageSize,
        search: search,
        categoryName: categoryName,
        stockStatus: stockStatus,
        warehouseId: warehouseId,
        forceRefresh: forceRefresh,
      );
    }
    return const Right(
      InventoryStockPageBundle(
        items: [],
        totalCount: 0,
        totalPages: 1,
        metrics: InventoryStockMetrics.empty,
      ),
    );
  }

  @override
  Future<Either<Failure, InventoryBatchesPageBundle>> getBatchesPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
    bool forceRefresh = false,
  }) async {
    if (onGetBatchesBundle != null) {
      return onGetBatchesBundle!(
        page: page,
        pageSize: pageSize,
        search: search,
        statusFilter: statusFilter,
        warehouseId: warehouseId,
        forceRefresh: forceRefresh,
      );
    }
    return const Right(
      InventoryBatchesPageBundle(
        items: [],
        totalCount: 0,
        totalPages: 1,
        metrics: InventoryBatchMetrics.empty,
      ),
    );
  }

  @override
  InventoryStockPageBundle? getCachedStockPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
  }) {
    final key = InventoryLruCache.buildStockKey(
      search: search,
      categoryName: categoryName,
      stockStatus: stockStatus,
      warehouseId: warehouseId,
      page: page,
      pageSize: pageSize,
    );
    final p = cache.getStockPage(key);
    final m = cache.getStockMetrics(warehouseId);
    if (p == null || m == null) return null;
    return InventoryStockPageBundle(
      items: p.stockItems,
      totalCount: p.totalCount,
      totalPages: p.totalPages,
      metrics: m,
    );
  }

  @override
  InventoryBatchesPageBundle? getCachedBatchesPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
  }) {
    final key = InventoryLruCache.buildBatchKey(
      search: search,
      statusFilter: statusFilter,
      warehouseId: warehouseId,
      page: page,
      pageSize: pageSize,
    );
    final p = cache.getBatchPage(key);
    final m = cache.getBatchMetrics(search: search, warehouseId: warehouseId);
    if (p == null || m == null) return null;
    return InventoryBatchesPageBundle(
      items: p.batchItems,
      totalCount: p.totalCount,
      totalPages: p.totalPages,
      metrics: m,
    );
  }

  @override
  List<WarehouseEntity>? getCachedWarehouses() => cache.getWarehouses();

  @override
  void cacheWarehouses(List<WarehouseEntity> warehouses) =>
      cache.putWarehouses(warehouses);

  @override
  List<String>? getCachedCategories() => cache.getCategories();

  @override
  void cacheCategories(List<String> categories) =>
      cache.putCategories(categories);

  @override
  bool get hasAnyCachedStock => cache.hasAnyStock;

  @override
  void invalidateCache() => cache.invalidateStock();

  @override
  void trimCacheForMemoryPressure() => cache.trimForMemoryPressure();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetCategoriesUC implements GetCategoriesUC {
  @override
  Future<Either<Failure, List<CategoryEntity>>> call({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async {
    return const Right([
      CategoryEntity(id: 'cat-1', name: 'Fertilizantes'),
      CategoryEntity(id: 'cat-2', name: 'Herbicidas'),
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetWarehousesUseCase implements GetWarehousesUseCase {
  @override
  Future<({List<WarehouseEntity> data, int count})> call({
    required int start,
    required int end,
    String searchQuery = '',
  }) async {
    return (
      data: const [
        WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
      ],
      count: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InventoryStockItem _makeStockItem({
  String id = 'var-1',
  String name = 'Producto Test',
  double unitCost = 10,
  double salePrice = 20,
  int stock = 15,
  int reorderPoint = 3,
}) {
  return InventoryStockItem(
    productId: 'prod-$id',
    productName: name,
    category: 'Fertilizantes',
    productType: 'good',
    usesBatches: true,
    stockControl: true,
    unitCost: unitCost,
    salePrice: salePrice,
    wholesaleMinQty: 1,
    variantId: id,
    sku: 'SKU-$id',
    attrsText: '',
    reorderPoint: reorderPoint,
    stock: stock,
    batches: const [],
    isLowStock: stock <= reorderPoint,
  );
}

InventoryBatchItem _makeBatchItem({
  String id = 'b-1',
  String? expiryDate,
  String status = 'sin_vencimiento',
  bool computeStatus = true,
}) {
  return InventoryBatchItem(
    id: id,
    batchNumber: 'L-$id',
    expiryDate: expiryDate,
    availableQuantity: 10,
    warehouseId: 'wh-1',
    warehouseName: 'Tienda Principal',
    variantId: 'var-1',
    productId: 'prod-1',
    productName: 'DIONAL',
    usesBatches: true,
    status: status,
    computeStatus: computeStatus,
  );
}

InventoryCubit _createCubit(_FakeInventoryRepo repo) {
  return InventoryCubit(
    getStockBundle: GetInventoryStockBundleUseCase(repo),
    getBatchesBundle: GetInventoryBatchesBundleUseCase(repo),
    getCategories: _FakeGetCategoriesUC(),
    getWarehouses: _FakeGetWarehousesUseCase(),
  );
}

void main() {
  setUp(() {
    InventoryLruCache.instance.invalidateAll();
  });

  group('InventoryCubit & Data Integrity Audit Tests', () {
    test(
      'cerrar una instancia POS no afecta otra instancia de /inventory',
      () async {
        final repo = _FakeInventoryRepo();
        repo.onGetStockBundle = ({
          required page,
          required pageSize,
          required search,
          required categoryName,
          required stockStatus,
          warehouseId,
          required forceRefresh,
        }) async {
          return Right(
            InventoryStockPageBundle(
              items: [_makeStockItem()],
              totalCount: 1,
              totalPages: 1,
              metrics: const InventoryStockMetrics(
                totalVariants: 1,
                totalStock: 15,
                lowStockCount: 0,
                totalCost: 150,
              ),
            ),
          );
        };

        final posCubit = _createCubit(repo);
        await posCubit.initStockTab();
        await posCubit.close();
        expect(posCubit.isClosed, isTrue);

        final inventoryCubit = _createCubit(repo);
        expect(inventoryCubit.isClosed, isFalse);
        await inventoryCubit.initStockTab();
        expect(inventoryCubit.state, isA<InventoryLoaded>());
        final loaded = inventoryCubit.state as InventoryLoaded;
        expect(loaded.stockItems.length, 1);
        await inventoryCubit.close();
      },
    );

    test(
      'initBatchesTab marca hasLoadedBatches=true incluso cuando la lista viene vacía (sin bucle infinito)',
      () async {
        final repo = _FakeInventoryRepo();
        int batchCalls = 0;
        repo.onGetBatchesBundle = ({
          required page,
          required pageSize,
          required search,
          required statusFilter,
          warehouseId,
          required forceRefresh,
        }) async {
          batchCalls++;
          return const Right(
            InventoryBatchesPageBundle(
              items: [],
              totalCount: 0,
              totalPages: 1,
              metrics: InventoryBatchMetrics.empty,
            ),
          );
        };

        final cubit = _createCubit(repo);
        await cubit.initStockTab();
        await cubit.initBatchesTab();

        final loaded = cubit.state as InventoryLoaded;
        expect(loaded.batchItems, isEmpty);
        expect(loaded.hasLoadedBatches, isTrue);
        expect(loaded.isSearchingBatches, isFalse);
        expect(batchCalls, 1);
        await cubit.close();
      },
    );

    test(
      'Estado de Lotes contabiliza sinVencimiento consistentemente con totalBatchCount',
      () async {
        final repo = _FakeInventoryRepo();
        repo.onGetBatchesBundle = ({
          required page,
          required pageSize,
          required search,
          required statusFilter,
          warehouseId,
          required forceRefresh,
        }) async {
          return Right(
            InventoryBatchesPageBundle(
              items: [
                _makeBatchItem(id: 'b-1', expiryDate: null),
                _makeBatchItem(
                  id: 'b-2',
                  expiryDate: '2026-07-08',
                  status: 'vencido',
                  computeStatus: false,
                ),
              ],
              totalCount: 24,
              totalPages: 2,
              metrics: const InventoryBatchMetrics(
                totalBatches: 24,
                vencido: 3,
                critico: 0,
                proximo: 0,
                normal: 10,
                sinVencimiento: 11,
              ),
            ),
          );
        };

        final cubit = _createCubit(repo);
        await cubit.initStockTab();
        await cubit.initBatchesTab();

        final loaded = cubit.state as InventoryLoaded;
        final sumKpi =
            loaded.countVencido +
            loaded.countCritico +
            loaded.countProximo +
            loaded.countNormal +
            loaded.countSinVencimiento;
        expect(sumKpi, 24);
        expect(loaded.totalBatchCount, 24);
        expect(loaded.countSinVencimiento, 11);
        await cubit.close();
      },
    );

    test(
      'Solicitudes concurrentes descartan respuestas obsoletas y no sobrescriben la otra pestaña',
      () async {
        final repo = _FakeInventoryRepo();
        final firstCompleter =
            Completer<Either<Failure, InventoryStockPageBundle>>();
        int stockCalls = 0;

        repo.onGetStockBundle = ({
          required page,
          required pageSize,
          required search,
          required categoryName,
          required stockStatus,
          warehouseId,
          required forceRefresh,
        }) {
          stockCalls++;
          if (stockCalls == 1) {
            return firstCompleter.future;
          }
          return Future.value(
            Right(
              InventoryStockPageBundle(
                items: [_makeStockItem(id: 'new-item', name: 'Nuevo')],
                totalCount: 1,
                totalPages: 1,
                metrics: const InventoryStockMetrics(
                  totalVariants: 1,
                  totalStock: 15,
                  lowStockCount: 0,
                  totalCost: 150,
                ),
              ),
            ),
          );
        };

        repo.onGetBatchesBundle = ({
          required page,
          required pageSize,
          required search,
          required statusFilter,
          warehouseId,
          required forceRefresh,
        }) async {
          return Right(
            InventoryBatchesPageBundle(
              items: [_makeBatchItem(id: 'batch-live')],
              totalCount: 1,
              totalPages: 1,
              metrics: const InventoryBatchMetrics(
                totalBatches: 1,
                vencido: 0,
                critico: 0,
                proximo: 0,
                normal: 0,
                sinVencimiento: 1,
              ),
            ),
          );
        };

        final cubit = _createCubit(repo);
        // Dispara solicitud 1 (lenta) y luego solicitud 2 (rápida) + carga de lotes
        final slowInit = cubit.initStockTab();
        cubit.setStockSearch('Nuevo');
        await cubit.initBatchesTab();

        // Resuelve la primera solicitud vieja después de que la segunda y batches ya emitieron
        firstCompleter.complete(
          Right(
            InventoryStockPageBundle(
              items: [_makeStockItem(id: 'stale-item', name: 'Viejo')],
              totalCount: 1,
              totalPages: 1,
              metrics: InventoryStockMetrics.empty,
            ),
          ),
        );
        await slowInit;

        final loaded = cubit.state as InventoryLoaded;
        expect(loaded.stockItems.single.variantId, 'new-item');
        expect(loaded.batchItems.single.id, 'batch-live');
        expect(loaded.hasLoadedBatches, isTrue);
        await cubit.close();
      },
    );

    test(
      'Error de red en InventoryLoaded conserva los datos y emite actionError no destructivo',
      () async {
        final repo = _FakeInventoryRepo();
        int callCount = 0;
        repo.onGetStockBundle = ({
          required page,
          required pageSize,
          required search,
          required categoryName,
          required stockStatus,
          warehouseId,
          required forceRefresh,
        }) async {
          callCount++;
          if (callCount == 1) {
            return Right(
              InventoryStockPageBundle(
                items: [_makeStockItem(id: 'keep-me')],
                totalCount: 30,
                totalPages: 2,
                metrics: const InventoryStockMetrics(
                  totalVariants: 30,
                  totalStock: 100,
                  lowStockCount: 2,
                  totalCost: 500,
                ),
              ),
            );
          }
          return const Left(NetworkFailure(message: 'Sin conexión a internet'));
        };

        final cubit = _createCubit(repo);
        await cubit.initStockTab();
        await cubit.fetchStockPage(1);

        final loaded = cubit.state as InventoryLoaded;
        expect(loaded.stockItems.single.variantId, 'keep-me');
        expect(loaded.isSearchingStock, isFalse);
        expect(loaded.actionError, 'Sin conexión a internet');
        expect(loaded.actionErrorSeq, 1);

        cubit.clearActionError();
        expect((cubit.state as InventoryLoaded).actionError, isNull);
        await cubit.close();
      },
    );

    test(
      'setStockPageSize y setBatchPageSize actualizan tamaño real de página',
      () async {
        final repo = _FakeInventoryRepo();
        int? lastRequestedSize;
        repo.onGetStockBundle = ({
          required page,
          required pageSize,
          required search,
          required categoryName,
          required stockStatus,
          warehouseId,
          required forceRefresh,
        }) async {
          lastRequestedSize = pageSize;
          return const Right(
            InventoryStockPageBundle(
              items: [],
              totalCount: 0,
              totalPages: 1,
              metrics: InventoryStockMetrics.empty,
            ),
          );
        };

        final cubit = _createCubit(repo);
        await cubit.initStockTab();
        expect((cubit.state as InventoryLoaded).stockPageSize, 15);

        cubit.setStockPageSize(24);
        await Future<void>.delayed(Duration.zero);
        expect(lastRequestedSize, 24);
        expect((cubit.state as InventoryLoaded).stockPageSize, 24);
        await cubit.close();
      },
    );

    test(
      'InventoryStockItem.margin no retorna NaN ni Infinity cuando salePrice es 0',
      () {
        final item = _makeStockItem(unitCost: 25.0, salePrice: 0.0);
        expect(item.margin.isFinite, isTrue);
        expect(item.margin, 0.0);
      },
    );

    test(
      'InventoryLruCache.trimForMemoryPressure reduce páginas a máximo 2 y mantiene catálogos',
      () {
        final cache = InventoryLruCache.instance;
        cache.putCategories(['Todos', 'Herbicidas']);
        for (int i = 0; i < 6; i++) {
          cache.putStockPage(
            InventoryLruCache.buildStockKey(page: i),
            stockItems: [_makeStockItem(id: 'v-$i')],
            totalCount: 90,
            totalPages: 6,
          );
          cache.putBatchPage(
            InventoryLruCache.buildBatchKey(page: i),
            batchItems: [_makeBatchItem(id: 'b-$i')],
            totalCount: 90,
            totalPages: 6,
          );
        }
        expect(cache.stockPageCount, 6);
        expect(cache.batchPageCount, 6);

        cache.trimForMemoryPressure();
        expect(cache.stockPageCount, 2);
        expect(cache.batchPageCount, 2);
        expect(cache.getCategories(), ['Todos', 'Herbicidas']);
      },
    );
  });
}
