import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/brands_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/categories_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/desktop/products_desktop_table.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_filter_dropdowns.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_metrics_bar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_mobile_sliver_list.dart';

class _FakeProductsRepo implements ProductsRepository {
  int getProductsCalls = 0;
  CatalogMetricsSummary? nextMetrics;
  List<ProductEntity> nextProducts = const [];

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
    final key = CatalogLruCache.buildKey(
      searchQuery: searchQuery,
      categoryId: categoryId,
      brandId: brandId,
      isActive: isActive,
      searchByIngredient: searchByIngredient,
      forCustomer: forCustomer,
      limit: limit,
      offset: offset,
      sortOption: sortOption,
      stockFilter: stockFilter,
    );
    CatalogLruCache.instance.putPage(
      key,
      nextProducts,
      nextMetrics?.totalCount ?? nextProducts.length,
      metrics: nextMetrics,
    );
    return right((
      products: nextProducts,
      totalCount: nextMetrics?.totalCount ?? nextProducts.length,
    ));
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
  }) => null;

  @override
  ({List<ProductEntity> products, int totalCount})? getAnyCachedProducts() =>
      null;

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
  }) => nextMetrics;

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() => nextMetrics;

  @override
  void invalidateCatalogCache() => CatalogLruCache.instance.invalidateCatalog();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoriesRepo implements CategoriesRepository {
  @override
  List<CategoryEntity>? getCachedCategories({
    bool activeOnly = false,
    bool includeProductCount = false,
  }) => const [];

  @override
  Future<Either<Failure, List<CategoryEntity>>> getCategories({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = false,
  }) async => right(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBrandsRepo implements BrandsRepository {
  @override
  List<BrandEntity>? getCachedBrands({
    bool activeOnly = false,
    bool includeProductCount = false,
  }) => const [];

  @override
  Future<Either<Failure, List<BrandEntity>>> getBrands({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = false,
  }) async => right(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeExportUC implements ExportCatalogPdfUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductEntity _makeProduct({
  required String id,
  required String name,
  bool isActive = true,
  int totalStock = 120,
  List<ProductVariantEntity>? variants,
}) {
  return ProductEntity(
    id: id,
    name: name,
    categoryName: 'Fertilizantes',
    brandName: 'Farmex',
    isActive: isActive,
    totalStock: totalStock,
    productVariants:
        variants ??
        [
          ProductVariantEntity(
            id: 'v-$id',
            productId: id,
            sku: 'SKU-$id',
            barcode: '775000$id',
            unitCost: 15.0,
            salePrice: 25.0,
            isActive: true,
          ),
        ],
  );
}

AdminCatalogCubit _createCubit(_FakeProductsRepo repo) {
  final categoriesRepo = _FakeCategoriesRepo();
  final brandsRepo = _FakeBrandsRepo();
  return AdminCatalogCubit(
    getCategoriesUC: GetCategoriesUC(categoriesRepo),
    getBrandsUC: GetBrandsUC(brandsRepo),
    getProductsUC: GetProductsUC(repo),
    setProductActiveUC: SetProductActiveUC(repo),
    bulkSetProductsActiveUC: BulkSetProductsActiveUC(repo),
    deleteProductUC: DeleteProductUC(repo),
    clearCatalogCacheUC: ClearCatalogCacheUC(repo, categoriesRepo, brandsRepo),
    exportCatalogPdfUC: _FakeExportUC(),
  );
}

void main() {
  setUp(() => CatalogLruCache.instance.clear());

  group('CatalogFormatters', () {
    test('formatea montos, enteros, costos y precios null-safe', () {
      expect(CatalogFormatters.formatMoney(5128.5), 'S/ 5,128.50');
      expect(
        CatalogFormatters.formatMoney(1250.25, symbol: r'$'),
        r'$ 1,250.25',
      );
      expect(CatalogFormatters.formatInt(5128), '5,128');

      final multi = _makeProduct(
        id: 'multi',
        name: 'Ibuprofeno',
        variants: const [
          ProductVariantEntity(
            id: 'v1',
            productId: 'multi',
            unitCost: 0.30,
            salePrice: 0.80,
            isActive: true,
          ),
          ProductVariantEntity(
            id: 'v2',
            productId: 'multi',
            unitCost: 0.45,
            salePrice: 1.20,
            isActive: true,
          ),
        ],
      );
      expect(
        CatalogFormatters.formatSalePrice(multi, symbol: 'S/'),
        'Desde S/ 0.80',
      );
      expect(
        CatalogFormatters.formatCostPrice(multi, symbol: 'S/'),
        'Desde S/ 0.30',
      );

      // Sin permiso de costos (unitCost enmascarado como null desde SQL)
      final masked = _makeProduct(
        id: 'masked',
        name: 'Producto Protegido',
        variants: const [
          ProductVariantEntity(
            id: 'v-m',
            productId: 'masked',
            unitCost: null,
            salePrice: 10.0,
            isActive: true,
          ),
        ],
      );
      expect(CatalogFormatters.formatCostPrice(masked), isNull);
    });
  });

  group('ProductsDesktopTable (0 Overflow, RBAC y Bulk atómico)', () {
    testWidgets(
      'renderiza en 1280×800 sin RenderFlex overflow en columna ACCIONES y oculta P. COMPRA sin permiso',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final products = [
          _makeProduct(id: 'p1', name: 'Powerfol Potasio xLt', totalStock: 243),
          _makeProduct(id: 'p2', name: 'Paracetamol 500mg', totalStock: 2786),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProductsDesktopTable(
                  products: products,
                  selectedProductIds: const {},
                  matchedIngredients: const {},
                  currencySymbol: r'$',
                  canViewCosts: false,
                  canEdit: true,
                  canDelete: true,
                  onProductSelected: (_, _) {},
                  onSelectAllPage: (_) {},
                  onBulkSetActive: (_, _) {},
                  onRowTap: (_) {},
                  onToggleActive: (_) {},
                  onEdit: (_) {},
                  onDelete: (_) {},
                  onShowQr: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('P. COMPRA'), findsNothing);
        expect(find.text('2,786 unid.'), findsOneWidget);
        expect(find.text(r'$ 25.00'), findsNWidgets(2));
        expect(find.byTooltip('Vista Rápida'), findsNWidgets(2));
        expect(find.byTooltip('Editar Producto'), findsNWidgets(2));
        expect(find.byTooltip('Más acciones'), findsNWidgets(2));
      },
    );

    testWidgets(
      'acción masiva Desactivar invoca onBulkSetActive 1 sola vez con todos los IDs seleccionados',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final products = [
          _makeProduct(id: 'p1', name: 'Prod 1', isActive: true),
          _makeProduct(id: 'p2', name: 'Prod 2', isActive: true),
          _makeProduct(id: 'p3', name: 'Prod 3', isActive: true),
        ];

        var bulkCalls = 0;
        List<String> capturedIds = const [];
        bool? capturedActive;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProductsDesktopTable(
                  products: products,
                  selectedProductIds: const {'p1', 'p2', 'p3'},
                  matchedIngredients: const {},
                  canEdit: true,
                  onProductSelected: (_, _) {},
                  onSelectAllPage: (_) {},
                  onBulkSetActive: (ids, active) {
                    bulkCalls++;
                    capturedIds = ids;
                    capturedActive = active;
                  },
                  onRowTap: (_) {},
                  onToggleActive: (_) {},
                  onEdit: (_) {},
                  onDelete: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Desactivar'));
        await tester.pumpAndSettle();

        expect(bulkCalls, 1);
        expect(capturedIds, ['p1', 'p2', 'p3']);
        expect(capturedActive, false);
      },
    );

    testWidgets(
      'forceCardLayout renderiza grid multi-columna sin overflow con selección funcional',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final multiPriceProduct = _makeProduct(
          id: 'p1',
          name: 'Amoxicilina + Ácido Clavulánico 875/125mg',
          totalStock: 1270,
          variants: const [
            ProductVariantEntity(
              id: 'v1',
              productId: 'p1',
              unitCost: 8.5,
              salePrice: 1250.0,
              isActive: true,
            ),
            ProductVariantEntity(
              id: 'v2',
              productId: 'p1',
              unitCost: 12.0,
              salePrice: 1680.0,
              isActive: true,
            ),
          ],
        );

        String? toggledId;
        bool? toggledValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProductsDesktopTable(
                  products: [
                    multiPriceProduct,
                    _makeProduct(id: 'p2', name: 'Ibuprofeno', totalStock: 3),
                    _makeProduct(id: 'p3', name: 'Paracetamol', totalStock: 0),
                  ],
                  selectedProductIds: const {'p2'},
                  matchedIngredients: const {},
                  currencySymbol: 'S/',
                  forceCardLayout: true,
                  canViewCosts: true,
                  canEdit: true,
                  canDelete: true,
                  onProductSelected: (id, selected) {
                    toggledId = id;
                    toggledValue = selected;
                  },
                  onSelectAllPage: (_) {},
                  onRowTap: (_) {},
                  onToggleActive: (_) {},
                  onEdit: (_) {},
                  onDelete: (_) {},
                  onShowQr: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Desde S/ 1,250.00'), findsOneWidget);
        expect(find.text('1,270 unid.'), findsOneWidget);

        final checkboxes = find.byType(Checkbox);
        // 0: Seleccionar todos, 1: p1, 2: p2, 3: p3
        expect(checkboxes, findsNWidgets(4));
        await tester.tap(checkboxes.at(1));
        await tester.pumpAndSettle();

        expect(toggledId, 'p1');
        expect(toggledValue, true);
      },
    );
  });

  group('ProductsFilterDropdowns (regresión value: null)', () {
    testWidgets(
      'permite volver a "Todas las Categorías" y "Todos los Estados" emitiendo null',
      (tester) async {
        String? lastCategory = 'cat-1';
        bool? lastStatus = true;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  ProductsCategoryDropdown(
                    selectedCategoryId: 'cat-1',
                    categories: const [
                      CategoryEntity(id: 'cat-1', name: 'Fertilizantes'),
                    ],
                    onCategoryChanged: (val) => lastCategory = val,
                  ),
                  const SizedBox(width: 12),
                  ProductsStatusDropdown(
                    filterIsActive: true,
                    onStatusChanged: (val) => lastStatus = val,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Categoría: Fertilizantes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Todas las Categorías'));
        await tester.pumpAndSettle();
        expect(lastCategory, isNull);

        await tester.tap(find.text('Solo Activos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Todos los Estados'));
        await tester.pumpAndSettle();
        expect(lastStatus, isNull);
      },
    );
  });

  group('ProductsMobileCardItem (seguridad null-check)', () {
    testWidgets(
      'no lanza crash cuando displaySalePrice es null y usa símbolo dinámico',
      (tester) async {
        final productNoPrice = _makeProduct(
          id: 'p-empty',
          name: 'Producto Sin Precio',
          variants: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomScrollView(
                slivers: [
                  ProductsMobileSliverList(
                    products: [productNoPrice],
                    matchedIngredients: const {},
                    currencySymbol: r'$',
                    canEdit: false,
                    canDelete: false,
                    onTapProduct: (_) {},
                    onToggleActive: (_) {},
                    onEdit: (_) {},
                    onDelete: (_) {},
                    onOpenFullDetail: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Producto Sin Precio'), findsOneWidget);
      },
    );
  });

  group(
    'AdminCatalogCubit & ProductsMetricsBar (métricas globales + 1 RTT reset)',
    () {
      test(
        'resetAllFilters limpia todos los filtros en 1 solo request',
        () async {
          final repo =
              _FakeProductsRepo()
                ..nextProducts = [_makeProduct(id: 'p1', name: 'A')]
                ..nextMetrics = const CatalogMetricsSummary(
                  totalCount: 22,
                  inStockCount: 14,
                  outOfStockCount: 8,
                  lowStockCount: 2,
                  totalUnits: 5128,
                );
          final cubit = _createCubit(repo);

          cubit.emit(
            const AdminCatalogState(
              searchTerm: 'urea',
              searchByIngredient: true,
              selectedCategoryId: 'cat-1',
              selectedBrandId: 'br-1',
              filterIsActive: true,
              stockFilter: CatalogStockFilter.outOfStock,
              currentPage: 2,
            ),
          );

          cubit.resetAllFilters();
          await Future<void>.delayed(Duration.zero);

          expect(repo.getProductsCalls, 1);
          expect(cubit.state.searchTerm, '');
          expect(cubit.state.searchByIngredient, false);
          expect(cubit.state.selectedCategoryId, isNull);
          expect(cubit.state.selectedBrandId, isNull);
          expect(cubit.state.filterIsActive, isNull);
          expect(cubit.state.stockFilter, CatalogStockFilter.all);
          expect(cubit.state.currentPage, 0);
          expect(cubit.state.metrics?.totalUnits, 5128);

          await cubit.close();
        },
      );

      testWidgets(
        'ProductsMetricsBar muestra métricas globales formateadas sin etiqueta (PÁG)',
        (tester) async {
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final repo = _FakeProductsRepo();
          final cubit = _createCubit(repo);
          cubit.emit(
            const AdminCatalogState(
              totalCount: 22,
              metrics: CatalogMetricsSummary(
                totalCount: 22,
                inStockCount: 14,
                outOfStockCount: 8,
                lowStockCount: 1,
                totalUnits: 5128,
              ),
            ),
          );

          await tester.pumpWidget(
            MaterialApp(
              home: BlocProvider<AdminCatalogCubit>.value(
                value: cubit,
                child: const Scaffold(
                  body: ProductsMetricsBar(isMobile: false, isTablet: false),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('EN STOCK (PÁG)'), findsNothing);
          expect(find.text('AGOTADOS (PÁG)'), findsNothing);
          expect(find.text('EN STOCK DISPONIBLE'), findsOneWidget);
          expect(find.text('AGOTADOS / CRÍTICOS'), findsOneWidget);
          expect(find.text('5,128 unid.'), findsOneWidget);
          expect(find.text('22'), findsOneWidget);
          expect(find.text('14'), findsOneWidget);
          expect(find.text('8'), findsOneWidget);

          await cubit.close();
        },
      );

      test('CatalogLruCache ejecuta clearListeners al purgar en logout', () {
        var cleared = false;
        CatalogLruCache.instance.registerClearListener(() => cleared = true);
        CatalogLruCache.instance.clear();
        expect(cleared, true);
      });

      test(
        'CatalogLruCache actualiza CatalogMetricsSummary en removeProductFromPages y decrementStock',
        () {
          final cache = CatalogLruCache.instance;
          final key = CatalogLruCache.buildKey();
          final pLow = _makeProduct(id: 'p-low', name: 'Bajo', totalStock: 4);
          final pHigh = _makeProduct(id: 'p-high', name: 'Alto', totalStock: 8);

          cache.putPage(
            key,
            [pLow, pHigh],
            2,
            metrics: const CatalogMetricsSummary(
              totalCount: 2,
              inStockCount: 2,
              outOfStockCount: 0,
              lowStockCount: 1,
              totalUnits: 12,
            ),
          );

          // Descontar 4 unidades de pHigh (8 -> 4, entra a stock bajo) y 4 de pLow (4 -> 0, sale de stock bajo y pasa a agotado)
          cache.decrementStock({'p-high': 4, 'p-low': 4});
          final afterSale = cache.getMetrics(key)!;
          expect(afterSale.inStockCount, 1);
          expect(afterSale.outOfStockCount, 1);
          expect(afterSale.lowStockCount, 1);
          expect(afterSale.totalUnits, 4);

          // Remover pHigh (que quedó con 4 unidades en stock bajo)
          cache.removeProductFromPages('p-high');
          final afterRemove = cache.getMetrics(key)!;
          expect(afterRemove.totalCount, 1);
          expect(afterRemove.inStockCount, 0);
          expect(afterRemove.outOfStockCount, 1);
          expect(afterRemove.lowStockCount, 0);
          expect(afterRemove.totalUnits, 0);
        },
      );
    },
  );
}
