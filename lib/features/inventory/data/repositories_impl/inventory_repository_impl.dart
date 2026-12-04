import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_lru_cache.dart';
import 'package:danilore_one_app/features/inventory/data/datasources/inventory_remote_datasource.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_repository.dart';

@LazySingleton(as: InventoryRepository)
class InventoryRepositoryImpl implements InventoryRepository {
  final InventoryRemoteDataSource _remoteDataSource;
  final InventoryLruCache _cache;

  InventoryRepositoryImpl(this._remoteDataSource)
    : _cache = InventoryLruCache.instance;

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
    if (!forceRefresh) {
      final cached = getCachedStockPageBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        categoryName: categoryName,
        stockStatus: stockStatus,
        warehouseId: warehouseId,
      );
      if (cached != null) return Right(cached);
    }

    try {
      final bundle = await _remoteDataSource.fetchStockPageBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        categoryName: categoryName,
        stockStatus: stockStatus,
        warehouseId: warehouseId,
      );

      final key = InventoryLruCache.buildStockKey(
        search: search,
        categoryName: categoryName,
        stockStatus: stockStatus,
        warehouseId: warehouseId,
        page: page,
        pageSize: pageSize,
      );
      _cache.putStockPage(
        key,
        stockItems: bundle.items,
        totalCount: bundle.totalCount,
        totalPages: bundle.totalPages,
      );
      _cache.putStockMetrics(warehouseId, bundle.metrics);

      return Right(bundle);
    } catch (e, stack) {
      LoggerService.e(
        'Error en getStockPageBundle (warehouse=$warehouseId, page=$page)',
        error: e,
        stackTrace: stack,
      );
      return Left(Failure.from(e));
    }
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
    if (!forceRefresh) {
      final cached = getCachedBatchesPageBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        statusFilter: statusFilter,
        warehouseId: warehouseId,
      );
      if (cached != null) return Right(cached);
    }

    try {
      final bundle = await _remoteDataSource.fetchBatchesPageBundle(
        page: page,
        pageSize: pageSize,
        search: search,
        statusFilter: statusFilter,
        warehouseId: warehouseId,
      );

      final key = InventoryLruCache.buildBatchKey(
        search: search,
        statusFilter: statusFilter,
        warehouseId: warehouseId,
        page: page,
        pageSize: pageSize,
      );
      _cache.putBatchPage(
        key,
        batchItems: bundle.items,
        totalCount: bundle.totalCount,
        totalPages: bundle.totalPages,
      );
      _cache.putBatchMetrics(
        bundle.metrics,
        search: search,
        warehouseId: warehouseId,
      );

      return Right(bundle);
    } catch (e, stack) {
      LoggerService.e(
        'Error en getBatchesPageBundle (warehouse=$warehouseId, page=$page)',
        error: e,
        stackTrace: stack,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<InventoryStockItem>>> getAllStockForExport({
    String? warehouseId,
  }) async {
    try {
      final items = await _remoteDataSource.fetchAllStockForExport(
        warehouseId: warehouseId,
      );
      return Right(items);
    } catch (e, stack) {
      LoggerService.e(
        'Error en getAllStockForExport (warehouse=$warehouseId)',
        error: e,
        stackTrace: stack,
      );
      return Left(Failure.from(e));
    }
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
    final cachedPage = _cache.getStockPage(key);
    final cachedMetrics = _cache.getStockMetrics(warehouseId);
    if (cachedPage == null || cachedMetrics == null) return null;
    return InventoryStockPageBundle(
      items: cachedPage.stockItems,
      totalCount: cachedPage.totalCount,
      totalPages: cachedPage.totalPages,
      metrics: cachedMetrics,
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
    final cachedPage = _cache.getBatchPage(key);
    final cachedMetrics = _cache.getBatchMetrics(
      search: search,
      warehouseId: warehouseId,
    );
    if (cachedPage == null || cachedMetrics == null) return null;
    return InventoryBatchesPageBundle(
      items: cachedPage.batchItems,
      totalCount: cachedPage.totalCount,
      totalPages: cachedPage.totalPages,
      metrics: cachedMetrics,
    );
  }

  @override
  List<WarehouseEntity>? getCachedWarehouses() => _cache.getWarehouses();

  @override
  void cacheWarehouses(List<WarehouseEntity> warehouses) =>
      _cache.putWarehouses(warehouses);

  @override
  List<String>? getCachedCategories() => _cache.getCategories();

  @override
  void cacheCategories(List<String> categories) =>
      _cache.putCategories(categories);

  @override
  bool get hasAnyCachedStock => _cache.hasAnyStock;

  @override
  void invalidateCache() => _cache.invalidateStock();

  @override
  void trimCacheForMemoryPressure() => _cache.trimForMemoryPressure();
}
