import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' as http;
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/brands_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/categories_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/services/catalog_export_service.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/stock_batch_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─── Fakes deterministas sin dependencias externas ──────────────────────────

class _FakeProductsRepository implements ProductsRepository {
  int getProductsCalls = 0;
  int bulkSetActiveCalls = 0;
  int clearCacheCalls = 0;
  Either<Failure, ({List<ProductEntity> products, int totalCount})>? nextPage;
  Either<Failure, int>? nextBulkResult;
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
  getProducts({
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
    getProductsCalls++;
    final res = nextPage ?? right((products: <ProductEntity>[], totalCount: 0));
    res.fold((_) {}, (data) {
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
    });
    return res;
  }

  @override
  ({List<ProductEntity> products, int totalCount})? getCachedProducts({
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
  ({List<ProductEntity> products, int totalCount})? getAnyCachedProducts() =>
      _cache.isEmpty ? null : _cache.values.last;

  @override
  void invalidateCatalogCache() => _cache.clear();

  @override
  void patchStockInCache(
    Map<String, int> soldQuantities, {
    String? warehouseId,
  }) {}

  @override
  Future<Either<Failure, int>> bulkSetProductsActive({
    required List<String> productIds,
    required bool isActive,
  }) async {
    bulkSetActiveCalls++;
    return nextBulkResult ?? right(productIds.length);
  }

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async => right(null);

  @override
  Future<Either<Failure, void>> clearCache() async {
    clearCacheCalls++;
    _cache.clear();
    return right(null);
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async => right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoriesRepository implements CategoriesRepository {
  int clearCacheCalls = 0;
  int getCalls = 0;
  bool? lastForceRefresh;
  bool? lastIncludeCount;

  @override
  Future<Either<Failure, List<CategoryEntity>>> getCategories({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async {
    getCalls++;
    lastForceRefresh = forceRefresh;
    lastIncludeCount = includeProductCount;
    return right(const [CategoryEntity(id: 'cat-1', name: 'Analgésicos')]);
  }

  @override
  List<CategoryEntity>? getCachedCategories({bool activeOnly = false}) => null;

  @override
  void clearCache() => clearCacheCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBrandsRepository implements BrandsRepository {
  int clearCacheCalls = 0;
  int getCalls = 0;
  bool? lastForceRefresh;
  bool? lastIncludeCount;

  @override
  Future<Either<Failure, List<BrandEntity>>> getBrands({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async {
    getCalls++;
    lastForceRefresh = forceRefresh;
    lastIncludeCount = includeProductCount;
    return right(const [BrandEntity(id: 'br-1', name: 'Bayer')]);
  }

  @override
  List<BrandEntity>? getCachedBrands({bool activeOnly = false}) => null;

  @override
  void clearCache() => clearCacheCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCatalogExportService implements CatalogExportService {
  int exportCalls = 0;
  CatalogExportFormat? lastFormat;
  int lastCount = 0;
  String? lastCurrency;

  @override
  Future<Either<Failure, CatalogExportOutcome>> exportCatalog({
    required CatalogExportFormat format,
    required List<ProductEntity> products,
    String currencySymbol = 'S/',
  }) async {
    exportCalls++;
    lastFormat = format;
    lastCount = products.length;
    lastCurrency = currencySymbol;
    return right(CatalogExportOutcome.saved);
  }
}

ProductEntity _sampleProduct(
  String id, {
  bool isActive = true,
  int totalStock = 20,
  String warehouseId = 'wh-1',
}) {
  return ProductEntity(
    id: id,
    name: 'Producto $id',
    isActive: isActive,
    totalStock: totalStock,
    stockControl: true,
    productVariants: [
      ProductVariantEntity(
        id: 'var-$id',
        productId: id,
        sku: 'SKU-$id',
        salePrice: 12.50,
      ),
    ],
    warehouseStockBatches: [
      StockBatchEntity(
        id: 'batch-$id',
        variantId: 'var-$id',
        warehouseId: warehouseId,
        batchNumber: 'DEFAULT',
        availableQuantity: totalStock.toDouble(),
        productId: id,
      ),
    ],
  );
}

void main() {
  group('Failure.from contrato tipado', () {
    test('mapea http.ClientException y TimeoutException a NetworkFailure', () {
      expect(
        Failure.from(http.ClientException('Failed host lookup')),
        isA<NetworkFailure>(),
      );
      expect(
        Failure.from(TimeoutException('timed out')),
        isA<NetworkFailure>(),
      );
    });

    test('mapea PostgrestException 42501 a UnauthorizedFailure', () {
      final failure = Failure.from(
        const PostgrestException(message: 'permission denied', code: '42501'),
      );
      expect(failure, isA<UnauthorizedFailure>());
    });
  });

  group('CatalogLruCache (Low-RAM y Patch-in-Place)', () {
    setUp(() => CatalogLruCache.instance.clear());

    test('respeta el límite estricto de 12 páginas (evicción LRU)', () {
      final cache = CatalogLruCache.instance;
      for (var i = 0; i < 15; i++) {
        cache.putPage('key|$i|0|null', [_sampleProduct('p$i')], 1);
      }
      expect(cache.getPage('key|0|0|null'), isNull);
      expect(cache.getPage('key|2|0|null'), isNull);
      expect(cache.getPage('key|14|0|null'), isNotNull);
    });

    test(
      'patchProductsActive actualiza páginas sin filtro y purga páginas filtradas',
      () {
        final cache = CatalogLruCache.instance;
        final unfilteredKey = CatalogLruCache.buildKey(isActive: null);
        final activeOnlyKey = CatalogLruCache.buildKey(isActive: true);
        final p1 = _sampleProduct('p1', isActive: true);

        cache.putPage(unfilteredKey, [p1], 1);
        cache.putPage(activeOnlyKey, [p1], 1);

        cache.patchProductsActive({'p1'}, false);

        final updated = cache.getPage(unfilteredKey);
        expect(updated, isNotNull);
        expect(updated!.products.first.isActive, isFalse);
        expect(cache.getPage(activeOnlyKey), isNull);
      },
    );

    test(
      'decrementStock actualiza totalStock y lotes del almacén indicado',
      () {
        final cache = CatalogLruCache.instance;
        final key = CatalogLruCache.buildKey();
        final p1 = _sampleProduct('p1', totalStock: 10, warehouseId: 'wh-A');
        cache.putPage(key, [p1], 1);

        cache.decrementStock({'p1': 3}, warehouseId: 'wh-A');

        final page = cache.getPage(key)!;
        expect(page.products.first.totalStock, 7);
        expect(page.products.first.getStockForWarehouse('wh-A'), 7);
      },
    );
  });

  group('AdminCatalogCubit (Auditoría Clean Architecture y Egress)', () {
    late _FakeProductsRepository productsRepo;
    late _FakeCategoriesRepository categoriesRepo;
    late _FakeBrandsRepository brandsRepo;
    late _FakeCatalogExportService exportService;
    late AdminCatalogCubit cubit;

    setUp(() {
      productsRepo = _FakeProductsRepository();
      categoriesRepo = _FakeCategoriesRepository();
      brandsRepo = _FakeBrandsRepository();
      exportService = _FakeCatalogExportService();
      cubit = AdminCatalogCubit(
        getCategoriesUC: GetCategoriesUC(categoriesRepo),
        getBrandsUC: GetBrandsUC(brandsRepo),
        getProductsUC: GetProductsUC(productsRepo),
        setProductActiveUC: SetProductActiveUC(productsRepo),
        bulkSetProductsActiveUC: BulkSetProductsActiveUC(productsRepo),
        deleteProductUC: DeleteProductUC(productsRepo),
        clearCatalogCacheUC: ClearCatalogCacheUC(
          productsRepo,
          categoriesRepo,
          brandsRepo,
        ),
        exportCatalogPdfUC: ExportCatalogPdfUseCase(exportService),
      );
    });

    tearDown(() => cubit.close());

    test(
      'bulkSetProductsActive actualiza múltiples productos en 1 solo RPC',
      () async {
        productsRepo.nextPage = right((
          products: [
            _sampleProduct('p1', isActive: true),
            _sampleProduct('p2', isActive: true),
            _sampleProduct('p3', isActive: true),
          ],
          totalCount: 3,
        ));
        await cubit.refreshProducts();

        final updated = await cubit.bulkSetProductsActive(['p1', 'p2'], false);

        expect(updated, 2);
        expect(productsRepo.bulkSetActiveCalls, 1);
        expect(cubit.state.products[0].isActive, isFalse);
        expect(cubit.state.products[1].isActive, isFalse);
        expect(cubit.state.products[2].isActive, isTrue);
      },
    );

    test(
      'exportCatalog en modo 0 (Solo esta página) NO consulta Supabase',
      () async {
        productsRepo.nextPage = right((
          products: [_sampleProduct('p1'), _sampleProduct('p2')],
          totalCount: 2,
        ));
        await cubit.refreshProducts();
        final callsBeforeExport = productsRepo.getProductsCalls;

        await cubit.exportCatalog(
          format: CatalogExportFormat.excel,
          optionsMode: 0,
          selectedIds: const [],
          currencySymbol: r'$',
        );

        expect(productsRepo.getProductsCalls, callsBeforeExport);
        expect(exportService.exportCalls, 1);
        expect(exportService.lastFormat, CatalogExportFormat.excel);
        expect(exportService.lastCount, 2);
        expect(exportService.lastCurrency, r'$');
        expect(cubit.state.actionState, ViewState.success);
      },
    );

    test(
      'forceSync limpia cachés de productos, categorías y marcas y omite productCount',
      () async {
        productsRepo.nextPage = right((
          products: [_sampleProduct('p1')],
          totalCount: 1,
        ));

        await cubit.forceSync();

        expect(productsRepo.clearCacheCalls, 1);
        expect(categoriesRepo.clearCacheCalls, 1);
        expect(brandsRepo.clearCacheCalls, 1);
        expect(categoriesRepo.lastForceRefresh, isTrue);
        expect(brandsRepo.lastForceRefresh, isTrue);
        expect(categoriesRepo.lastIncludeCount, isFalse);
        expect(brandsRepo.lastIncludeCount, isFalse);
      },
    );

    test('NetworkFailure emite mensaje UTF-8 limpio (sin mojibake)', () async {
      productsRepo.nextPage = left(const NetworkFailure());

      await cubit.refreshProducts(forceRefresh: true);

      expect(cubit.state.catalogState, ViewState.error);
      expect(cubit.state.errorMessage, 'Sin conexión a internet.');
    });

    test('ProductEntity soporta igualdad por valor (Equatable)', () {
      expect(_sampleProduct('p1'), equals(_sampleProduct('p1')));
      expect(_sampleProduct('p1'), isNot(equals(_sampleProduct('p2'))));
    });
  });
}
