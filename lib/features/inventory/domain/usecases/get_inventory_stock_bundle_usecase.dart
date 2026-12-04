import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_repository.dart';

@injectable
class GetInventoryStockBundleUseCase {
  final InventoryRepository _repository;

  GetInventoryStockBundleUseCase(this._repository);

  Future<Either<Failure, InventoryStockPageBundle>> call({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
    bool forceRefresh = false,
  }) {
    return _repository.getStockPageBundle(
      page: page,
      pageSize: pageSize,
      search: search,
      categoryName: categoryName,
      stockStatus: stockStatus,
      warehouseId: warehouseId,
      forceRefresh: forceRefresh,
    );
  }

  InventoryStockPageBundle? getCached({
    required int page,
    required int pageSize,
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
  }) {
    return _repository.getCachedStockPageBundle(
      page: page,
      pageSize: pageSize,
      search: search,
      categoryName: categoryName,
      stockStatus: stockStatus,
      warehouseId: warehouseId,
    );
  }

  List<WarehouseEntity>? getCachedWarehouses() =>
      _repository.getCachedWarehouses();

  void cacheWarehouses(List<WarehouseEntity> warehouses) =>
      _repository.cacheWarehouses(warehouses);

  List<String>? getCachedCategories() => _repository.getCachedCategories();

  void cacheCategories(List<String> categories) =>
      _repository.cacheCategories(categories);

  bool get hasAnyCachedStock => _repository.hasAnyCachedStock;

  void invalidateCache() => _repository.invalidateCache();

  void trimCacheForMemoryPressure() => _repository.trimCacheForMemoryPressure();
}
