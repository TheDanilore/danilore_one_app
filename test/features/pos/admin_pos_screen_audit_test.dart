import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/features/app_config/data/models/currency_model.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_state.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/pos/presentation/screens/admin_pos_screen.dart';
import 'package:danilore_one_app/features/pos/presentation/services/pos_quick_add_handler.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_navigation_shell.dart';

class _FakeGetCategoriesUC implements GetCategoriesUC {
  @override
  List<CategoryEntity>? getCached({bool activeOnly = false}) => const [];

  @override
  Future<Either<Failure, List<CategoryEntity>>> call({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetBrandsUC implements GetBrandsUC {
  @override
  List<BrandEntity>? getCached({bool activeOnly = false}) => const [];

  @override
  Future<Either<Failure, List<BrandEntity>>> call({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetProductsUC implements GetProductsUC {
  int callCount = 0;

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
    bool sortByPriceAsc = true,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) async {
    callCount++;
    return const Right((products: <ProductEntity>[], totalCount: 0));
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
  }) => CatalogLruCache.instance.getPage(
    CatalogLruCache.buildKey(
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
    ),
  );

  @override
  ({List<ProductEntity> products, int totalCount})? getAnyCached() =>
      CatalogLruCache.instance.getAnyPage();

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
  }) => CatalogLruCache.instance.getMetrics(
    CatalogLruCache.buildKey(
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
    ),
  );

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() =>
      CatalogLruCache.instance.getAnyMetrics();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSetProductActiveUC implements SetProductActiveUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDeleteProductUC implements DeleteProductUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeClearCatalogCacheUC implements ClearCatalogCacheUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeExportCatalogPdfUC implements ExportCatalogPdfUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBulkSetProductsActiveUC implements BulkSetProductsActiveUC {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() {
    CatalogLruCache.instance.invalidateCatalog();
  });

  group('CurrencyModel (Fix HTTP 400 PostgreSQL schema)', () {
    test('parsea code sin id y suggested_exchange_rate reales', () {
      final model = CurrencyModel.fromJson(const {
        'code': 'USD',
        'name': 'Dólares Americanos',
        'symbol': '\$',
        'suggested_exchange_rate': 3.725,
        'is_base': false,
        'is_active': true,
        'updated_at': '2026-11-25T12:00:00Z',
      });

      expect(model.id, 'USD');
      expect(model.code, 'USD');
      expect(model.exchangeRate, 3.725);
      expect(model.toJson()['suggested_exchange_rate'], 3.725);
    });

    test('mantiene compatibilidad legacy si llega exchange_rate en caché', () {
      final model = CurrencyModel.fromJson(const {
        'id': 'eur-legacy',
        'code': 'eur',
        'name': 'Euro',
        'symbol': '€',
        'exchange_rate': 4.05,
        'is_base': false,
        'is_active': true,
      });

      expect(model.id, 'eur-legacy');
      expect(model.code, 'EUR');
      expect(model.exchangeRate, 4.05);
    });
  });

  group('PosQuickAddHandler.evaluateDirectAdd', () {
    ProductVariantEntity variant(String id) => ProductVariantEntity(
      id: id,
      productId: 'prod-1',
      salePrice: 12.0,
      unitCost: 8.0,
    );

    test('retorna requiresVariantSelection cuando hay > 1 variante', () {
      final product = ProductEntity(
        id: 'prod-1',
        name: 'Fertilizante',
        productVariants: [variant('v1'), variant('v2')],
      );

      final decision = PosQuickAddHandler.evaluateDirectAdd(
        product: product,
        warehouseId: 'wh-1',
        cartState: const CartState(),
      );

      expect(decision.outcome, PosQuickAddOutcome.requiresVariantSelection);
    });

    test(
      'retorna missingWarehouse si control stock activo y warehouse null',
      () {
        final product = ProductEntity(
          id: 'prod-1',
          name: 'Fertilizante',
          stockControl: true,
          totalStock: 10,
          productVariants: [variant('v1')],
        );

        final decision = PosQuickAddHandler.evaluateDirectAdd(
          product: product,
          warehouseId: null,
          cartState: const CartState(),
        );

        expect(decision.outcome, PosQuickAddOutcome.missingWarehouse);
      },
    );

    test('retorna outOfStock cuando totalStock == 0', () {
      final product = ProductEntity(
        id: 'prod-1',
        name: 'Fertilizante',
        stockControl: true,
        totalStock: 0,
        productVariants: [variant('v1')],
      );

      final decision = PosQuickAddHandler.evaluateDirectAdd(
        product: product,
        warehouseId: 'wh-1',
        cartState: const CartState(),
      );

      expect(decision.outcome, PosQuickAddOutcome.outOfStock);
    });

    test('retorna insufficientStock si carrito ya alcanzó availableStock', () {
      final product = ProductEntity(
        id: 'prod-1',
        name: 'Fertilizante',
        stockControl: true,
        totalStock: 2,
        productVariants: [variant('v1')],
      );

      final decision = PosQuickAddHandler.evaluateDirectAdd(
        product: product,
        warehouseId: 'wh-1',
        cartState: const CartState(
          items: {
            'v1': CartItemEntity(
              productId: 'prod-1',
              productName: 'Fertilizante',
              cartKey: 'v1',
              variantId: 'v1',
              quantity: 2,
              unitPrice: 12.0,
              unitCost: 8.0,
              availableStock: 2,
              usesBatches: false,
            ),
          },
        ),
      );

      expect(decision.outcome, PosQuickAddOutcome.insufficientStock);
      expect(decision.availableStock, 2);
      expect(decision.currentInCart, 2);
    });

    test('retorna readyToAdd cuando hay stock disponible en almacén', () {
      final product = ProductEntity(
        id: 'prod-1',
        name: 'Fertilizante',
        stockControl: true,
        totalStock: 5,
        productVariants: [variant('v1')],
      );

      final decision = PosQuickAddHandler.evaluateDirectAdd(
        product: product,
        warehouseId: 'wh-1',
        cartState: const CartState(),
      );

      expect(decision.outcome, PosQuickAddOutcome.readyToAdd);
      expect(decision.availableStock, 5);
    });
  });

  group('AdminCatalogCubit.ensurePosActiveCatalog (Zero-Shimmer)', () {
    test(
      'cambia de filterIsActive null a true usando CatalogLruCache sin emitir ViewState.loading',
      () async {
        const activeProduct = ProductEntity(
          id: 'p-active-1',
          name: 'Semilla Maíz',
          isActive: true,
        );
        final activeKey = CatalogLruCache.buildKey(
          searchQuery: '',
          categoryId: null,
          brandId: null,
          isActive: true,
          searchByIngredient: false,
          forCustomer: false,
          limit: 15,
          offset: 0,
          sortOption: CatalogSortOption.recent,
          stockFilter: CatalogStockFilter.all,
        );
        CatalogLruCache.instance.putPage(activeKey, [activeProduct], 1);

        final fakeGetProducts = _FakeGetProductsUC();
        final cubit = AdminCatalogCubit(
          getCategoriesUC: _FakeGetCategoriesUC(),
          getBrandsUC: _FakeGetBrandsUC(),
          getProductsUC: fakeGetProducts,
          setProductActiveUC: _FakeSetProductActiveUC(),
          bulkSetProductsActiveUC: _FakeBulkSetProductsActiveUC(),
          deleteProductUC: _FakeDeleteProductUC(),
          clearCatalogCacheUC: _FakeClearCatalogCacheUC(),
          exportCatalogPdfUC: _FakeExportCatalogPdfUC(),
        );
        addTearDown(cubit.close);

        final emitted = <AdminCatalogState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);

        await cubit.ensurePosActiveCatalog();

        expect(cubit.state.filterIsActive, isTrue);
        expect(cubit.state.catalogState, ViewState.success);
        expect(cubit.state.products, hasLength(1));
        expect(cubit.state.products.first.id, 'p-active-1');
        expect(
          emitted.any((s) => s.catalogState == ViewState.loading),
          isFalse,
        );
        expect(fakeGetProducts.callCount, 0);
      },
    );
  });

  group('AdminPosScreen.shouldListenCartChange & PosMobileBottomBar', () {
    test('suprime feedback durante hidratación y sincronización inicial', () {
      const item = CartItemEntity(
        productId: 'p1',
        productName: 'Producto',
        cartKey: 'p1',
        quantity: 1,
        unitPrice: 10.0,
        unitCost: 5.0,
        availableStock: 10,
        usesBatches: false,
      );

      // Hidratación desde caché: isLoading true -> false con items
      expect(
        AdminPosScreen.shouldListenCartChange(
          const CartState(isLoading: true, items: {}),
          const CartState(isLoading: false, items: {'p1': item}),
        ),
        isFalse,
      );

      // Sincronización en la nube: isSyncing true -> false con items
      expect(
        AdminPosScreen.shouldListenCartChange(
          const CartState(isSyncing: true, items: {}),
          const CartState(isSyncing: false, items: {'p1': item}),
        ),
        isFalse,
      );

      // Agregado interactivo del usuario: ambos en reposo
      expect(
        AdminPosScreen.shouldListenCartChange(
          const CartState(isLoading: false, isSyncing: false, items: {}),
          const CartState(
            isLoading: false,
            isSyncing: false,
            items: {'p1': item},
          ),
        ),
        isTrue,
      );

      //Nuevo mensaje de error también notifica
      expect(
        AdminPosScreen.shouldListenCartChange(
          const CartState(),
          const CartState(errorMessage: 'Stock insuficiente'),
        ),
        isTrue,
      );
    });

    test(
      'AppFeedbackService.lightImpact no lanza excepción sin interacción',
      () {
        expect(() => AppFeedbackService.lightImpact(), returnsNormally);
      },
    );

    testWidgets('PosMobileBottomBar renderiza 4 pestañas sin overflows', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            bottomNavigationBar: PosMobileBottomBar(
              selectedIndex: selected,
              onDestinationSelected: (idx) => selected = idx,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Venta'), findsOneWidget);
      expect(find.text('Lotes/Stock'), findsOneWidget);
      expect(find.text('Ventas'), findsOneWidget);
      expect(find.text('Turnos'), findsOneWidget);

      await tester.tap(find.text('Ventas'));
      await tester.pump();
      expect(selected, 2);
    });
  });
}
