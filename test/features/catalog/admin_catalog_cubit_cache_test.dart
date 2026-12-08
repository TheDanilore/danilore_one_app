import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';

class MockGetProductsUC implements GetProductsUC {
  int callCount = 0;
  List<ProductEntity> returnProducts = [];
  final Map<String, ({List<ProductEntity> products, int totalCount})> _cache =
      {};

  String _key({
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
  }) => CatalogLruCache.buildKey(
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

  @override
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
    bool sortByPriceAsc = false,
    CatalogStockFilter? stockFilter = CatalogStockFilter.all,
    CatalogSortOption? sortOption = CatalogSortOption.recent,
  }) async {
    callCount++;
    final data = (products: returnProducts, totalCount: returnProducts.length);
    _cache[_key(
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
        )] =
        data;
    return Right(data);
  }

  @override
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
  }) =>
      _cache[_key(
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
      )];

  @override
  ({List<ProductEntity> products, int totalCount})? getAnyCached() =>
      _cache.isEmpty ? null : _cache.values.last;

  @override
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
  }) => null;

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() => null;

  @override
  void invalidateCatalogCache() => _cache.clear();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSetProductActiveUC implements SetProductActiveUC {
  final MockGetProductsUC getProductsUC;
  int callCount = 0;

  MockSetProductActiveUC(this.getProductsUC);

  @override
  Future<Either<Failure, void>> call(String productId, bool isActive) async {
    callCount++;
    getProductsUC.invalidateCatalogCache();
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockDeleteProductUC implements DeleteProductUC {
  final MockGetProductsUC getProductsUC;
  int callCount = 0;

  MockDeleteProductUC(this.getProductsUC);

  @override
  Future<Either<Failure, void>> call(String id) async {
    callCount++;
    getProductsUC.invalidateCatalogCache();
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DummyGetCategoriesUC implements GetCategoriesUC {
  @override
  List<CategoryEntity>? getCached({bool activeOnly = false}) => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DummyGetBrandsUC implements GetBrandsUC {
  @override
  List<BrandEntity>? getCached({bool activeOnly = false}) => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DummyClearCatalogCacheUC implements ClearCatalogCacheUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DummyExportCatalogPdfUC implements ExportCatalogPdfUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DummyBulkSetProductsActiveUC implements BulkSetProductsActiveUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductEntity _createDummyProduct(
  String id,
  String name, {
  bool isActive = true,
}) {
  return ProductEntity(
    id: id,
    name: name,
    isActive: isActive,
    stockControl: true,
    usesBatches: false,
    productType: 'STANDARD',
    details: const {},
    images: const [],
    totalStock: 10,
    productVariants: const [],
    warehouseStockBatches: const [],
  );
}

void main() {
  late MockGetProductsUC mockGetProductsUC;
  late MockSetProductActiveUC mockSetActiveUC;
  late MockDeleteProductUC mockDeleteProductUC;
  late AdminCatalogCubit cubit;

  setUp(() {
    mockGetProductsUC = MockGetProductsUC();
    mockSetActiveUC = MockSetProductActiveUC(mockGetProductsUC);
    mockDeleteProductUC = MockDeleteProductUC(mockGetProductsUC);

    mockGetProductsUC.returnProducts = [
      _createDummyProduct('p-1', 'Paracetamol 500mg'),
      _createDummyProduct('p-2', 'Ibuprofeno 400mg'),
    ];

    cubit = AdminCatalogCubit(
      getCategoriesUC: DummyGetCategoriesUC(),
      getBrandsUC: DummyGetBrandsUC(),
      getProductsUC: mockGetProductsUC,
      setProductActiveUC: mockSetActiveUC,
      bulkSetProductsActiveUC: DummyBulkSetProductsActiveUC(),
      deleteProductUC: mockDeleteProductUC,
      clearCatalogCacheUC: DummyClearCatalogCacheUC(),
      exportCatalogPdfUC: DummyExportCatalogPdfUC(),
    );
  });

  tearDown(() {
    cubit.close();
  });

  test(
    'L1 cache avoids repeated network calls for identical queries and pages',
    () async {
      // 1st fetch: Cache MISS -> calls usecase
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 1);
      expect(cubit.state.products.length, 2);

      // 2nd fetch with same state: Cache HIT -> does NOT call usecase
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 1); // Still 1!
      expect(cubit.state.products.length, 2);
    },
  );

  test(
    'refreshProducts(forceRefresh: true) invalidates L1 cache and re-queries',
    () async {
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 1);

      // Force refresh clears cache
      await cubit.refreshProducts(forceRefresh: true);
      expect(mockGetProductsUC.callCount, 2);
    },
  );

  test(
    'toggleProductActive invalidates cache and updates local product state',
    () async {
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 1);

      final product = cubit.state.products.first;
      final toggled = await cubit.toggleProductActive(product);
      expect(toggled, true);
      expect(mockSetActiveUC.callCount, 1);
      expect(cubit.state.products.first.isActive, false);

      // Subsequent refresh queries again because cache was invalidated
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 2);
    },
  );

  test(
    'deleteProduct invalidates cache and removes product from local state',
    () async {
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 1);
      expect(cubit.state.products.length, 2);

      final deleted = await cubit.deleteProduct('p-1');
      expect(deleted, true);
      expect(mockDeleteProductUC.callCount, 1);
      expect(cubit.state.products.length, 1);
      expect(cubit.state.products.first.id, 'p-2');

      // Subsequent refresh queries again because cache was invalidated
      await cubit.refreshProducts();
      expect(mockGetProductsUC.callCount, 2);
    },
  );

  test('submitSearch trims whitespace and queries immediately', () async {
    expect(cubit.state.searchTerm, '');

    cubit.submitSearch('  Paracetamol  ');
    await pumpEventQueue();

    expect(cubit.state.searchTerm, 'Paracetamol');
    expect(mockGetProductsUC.callCount, 1);
  });

  test(
    'submitSearch with identical term is a no-op (anti-redundancy check)',
    () async {
      cubit.submitSearch('Ibuprofeno');
      await pumpEventQueue();
      expect(mockGetProductsUC.callCount, 1);

      // Call submitSearch with exact same term (or extra whitespace)
      cubit.submitSearch('  Ibuprofeno  ');
      await pumpEventQueue();

      // Call count remains 1 because redundant execution was blocked
      expect(mockGetProductsUC.callCount, 1);
    },
  );

  test(
    'clearSearch resets searchTerm to empty string and reloads base catalog',
    () async {
      cubit.submitSearch('Antibiotico');
      await pumpEventQueue();
      expect(cubit.state.searchTerm, 'Antibiotico');
      expect(mockGetProductsUC.callCount, 1);

      cubit.clearSearch();
      await pumpEventQueue();
      expect(cubit.state.searchTerm, '');
      // Initial fetch was empty search (not performed), then 'Antibiotico' (1), then clearSearch (2)
      expect(mockGetProductsUC.callCount, 2);
    },
  );
}
