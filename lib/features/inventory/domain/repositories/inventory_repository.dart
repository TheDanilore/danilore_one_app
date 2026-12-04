import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';

abstract class InventoryRepository {
  /// Carga en 1 RTT la página de Stock General + conteo filtrado + KPIs globales.
  Future<Either<Failure, InventoryStockPageBundle>> getStockPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
    bool forceRefresh = false,
  });

  /// Carga en 1 RTT la página de Estado de Lotes + conteo filtrado + KPIs consistentes.
  Future<Either<Failure, InventoryBatchesPageBundle>> getBatchesPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
    bool forceRefresh = false,
  });

  /// Obtiene todo el stock de productos activos para la exportación a CSV/Excel.
  Future<Either<Failure, List<InventoryStockItem>>> getAllStockForExport({
    String? warehouseId,
  });

  /// Consultas síncronas al caché LRU encapsulado en la capa Data.
  InventoryStockPageBundle? getCachedStockPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
  });

  InventoryBatchesPageBundle? getCachedBatchesPageBundle({
    required int page,
    required int pageSize,
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
  });

  List<WarehouseEntity>? getCachedWarehouses();
  void cacheWarehouses(List<WarehouseEntity> warehouses);

  List<String>? getCachedCategories();
  void cacheCategories(List<String> categories);

  bool get hasAnyCachedStock;

  void invalidateCache();
  void trimCacheForMemoryPressure();
}
