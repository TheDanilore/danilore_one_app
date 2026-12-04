import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';

@lazySingleton
class GetProductsUC {
  final ProductsRepository repository;

  GetProductsUC(this.repository);

  Future<Either<Failure, ({List<ProductEntity> products, int totalCount})>>
  call({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    bool sortByPriceAsc = true,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) async {
    return await repository.getProducts(
      searchQuery: searchQuery,
      categoryId: categoryId,
      brandId: brandId,
      isActive: isActive,
      searchByIngredient: searchByIngredient,
      forCustomer: forCustomer,
      limit: limit,
      offset: offset,
      sortByPriceAsc: sortByPriceAsc,
      stockFilter: stockFilter,
      sortOption: sortOption,
    );
  }

  ({List<ProductEntity> products, int totalCount})? getCached({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) => repository.getCachedProducts(
    searchQuery: searchQuery,
    categoryId: categoryId,
    brandId: brandId,
    isActive: isActive,
    searchByIngredient: searchByIngredient,
    forCustomer: forCustomer,
    limit: limit,
    offset: offset,
    stockFilter: stockFilter,
    sortOption: sortOption,
  );

  ({List<ProductEntity> products, int totalCount})? getAnyCached() =>
      repository.getAnyCachedProducts();

  CatalogMetricsSummary? getCachedMetrics({
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = 15,
    int offset = 0,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) => repository.getCachedMetrics(
    searchQuery: searchQuery,
    categoryId: categoryId,
    brandId: brandId,
    isActive: isActive,
    searchByIngredient: searchByIngredient,
    forCustomer: forCustomer,
    limit: limit,
    offset: offset,
    stockFilter: stockFilter,
    sortOption: sortOption,
  );

  CatalogMetricsSummary? getAnyCachedMetrics() =>
      repository.getAnyCachedMetrics();

  void invalidateCatalogCache() => repository.invalidateCatalogCache();

  void patchStockInCache(
    Map<String, int> soldQuantities, {
    String? warehouseId,
  }) => repository.patchStockInCache(soldQuantities, warehouseId: warehouseId);
}
