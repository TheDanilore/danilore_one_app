import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/network/network_cubit.dart';
import 'package:danilore_one_app/core/network/network_state.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/admin_kpi_metrics_bar.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/overlay/admin_pro_floating_bulk_bar.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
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
import 'package:danilore_one_app/features/catalog/presentation/screens/admin/admin_products_screen.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_status_states.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/desktop/products_desktop_cells.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_mobile_sliver_list.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_screen_widgets.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/quick_view/product_quick_view_sheet.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/tablet/products_tablet_master_detail.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell_layout.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit()
    : super(
        const AuthState(
          authStatus: AuthStatus.authenticated,
          viewState: ViewState.success,
          currentUser: AuthUserEntity(
            id: 'u-admin',
            authUserId: 'auth-admin',
            email: 'admin@test.com',
            role: 'admin',
            fullName: 'Admin QA',
            phone: '999999999',
            documentType: 'DNI',
            documentNumber: '12345678',
            isActive: true,
          ),
        ),
      );

  @override
  bool hasPermission(String permissionCode) =>
      state.currentUser?.hasPermission(permissionCode) ?? false;

  @override
  bool hasAnyPermission(Iterable<String> permissionCodes) =>
      state.currentUser?.hasAnyPermission(permissionCodes) ?? false;

  @override
  bool hasRole(String roleName) =>
      state.currentUser?.hasRole(roleName) ?? false;

  @override
  bool get isAdmin => state.currentUser?.isAdmin ?? false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppConfigCubit extends Cubit<AppConfigState>
    implements AppConfigCubit {
  _FakeAppConfigCubit() : super(const AppConfigState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNetworkCubit extends Cubit<NetworkState> implements NetworkCubit {
  _FakeNetworkCubit() : super(const NetworkConnected());

  @override
  bool get isOnline => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProductsRepo implements ProductsRepository {
  List<ProductEntity> allProducts;
  CatalogMetricsSummary metrics;
  bool shouldFail = false;
  bool isNetworkFailure = false;
  List<String> lastBulkIds = const [];
  bool? lastBulkActive;
  int bulkCalls = 0;
  int getProductsCalls = 0;

  _FakeProductsRepo({required this.allProducts, required this.metrics});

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
    if (shouldFail) {
      return left(
        isNetworkFailure
            ? const NetworkFailure(message: 'Sin conexión a internet')
            : const ServerFailure(message: 'Error del servidor'),
      );
    }

    var filtered =
        allProducts.where((p) {
          if (searchQuery != null && searchQuery.trim().isNotEmpty) {
            final q = searchQuery.trim().toLowerCase();
            final matchName = p.name.toLowerCase().contains(q);
            final matchSku = p.productVariants.any(
              (v) => (v.sku ?? '').toLowerCase().contains(q),
            );
            if (!matchName && !matchSku) return false;
          }
          if (categoryId != null && p.categoryId != categoryId) return false;
          if (brandId != null && p.brandId != brandId) return false;
          if (isActive != null && p.isActive != isActive) return false;
          if (stockFilter == CatalogStockFilter.inStock && p.totalStock <= 0) {
            return false;
          }
          if (stockFilter == CatalogStockFilter.outOfStock &&
              p.totalStock > 0) {
            return false;
          }
          return true;
        }).toList();

    final total = filtered.length;
    final page = filtered.skip(offset).take(limit).toList();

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
    CatalogLruCache.instance.putPage(key, page, total, metrics: metrics);
    return right((products: page, totalCount: total));
  }

  @override
  Future<Either<Failure, int>> bulkSetProductsActive({
    required List<String> productIds,
    required bool isActive,
  }) async {
    bulkCalls++;
    lastBulkIds = List.of(productIds);
    lastBulkActive = isActive;
    allProducts =
        allProducts
            .map(
              (p) =>
                  productIds.contains(p.id)
                      ? ProductEntity(
                        id: p.id,
                        name: p.name,
                        categoryId: p.categoryId,
                        categoryName: p.categoryName,
                        brandId: p.brandId,
                        brandName: p.brandName,
                        isActive: isActive,
                        totalStock: p.totalStock,
                        productType: p.productType,
                        productVariants: p.productVariants,
                      )
                      : p,
            )
            .toList();
    return right(productIds.length);
  }

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    allProducts =
        allProducts
            .map(
              (p) =>
                  p.id == productId
                      ? ProductEntity(
                        id: p.id,
                        name: p.name,
                        categoryId: p.categoryId,
                        categoryName: p.categoryName,
                        brandId: p.brandId,
                        brandName: p.brandName,
                        isActive: isActive,
                        totalStock: p.totalStock,
                        productType: p.productType,
                        productVariants: p.productVariants,
                      )
                      : p,
            )
            .toList();
    return right(null);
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
  }) => metrics;

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() => metrics;

  @override
  void invalidateCatalogCache() => CatalogLruCache.instance.invalidateCatalog();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoriesRepo implements CategoriesRepository {
  final List<CategoryEntity> items;

  const _FakeCategoriesRepo(this.items);

  @override
  List<CategoryEntity>? getCachedCategories({
    bool activeOnly = false,
    bool includeProductCount = false,
  }) => items;

  @override
  Future<Either<Failure, List<CategoryEntity>>> getCategories({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = false,
  }) async => right(items);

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

List<ProductEntity> _sampleProducts() {
  return const [
    ProductEntity(
      id: 'p1',
      name: 'Powerfol Potasio xLt',
      categoryId: 'cat-fert',
      categoryName: 'Fertilizantes',
      brandId: 'br-1',
      brandName: 'Farmex Agroindustrial Ultra',
      isActive: true,
      totalStock: 243,
      productVariants: [
        ProductVariantEntity(
          id: 'v1',
          productId: 'p1',
          sku: 'POW-001',
          barcode: '775000001',
          unitCost: 15.0,
          salePrice: 25.0,
          isActive: true,
        ),
      ],
    ),
    ProductEntity(
      id: 'p2',
      name: 'Ibuprofeno + Ácido Clavulánico 875/125mg Caja x 100',
      categoryId: 'cat-med',
      categoryName: 'Antiinflamatorios',
      brandId: 'br-2',
      brandName: 'MK',
      isActive: true,
      totalStock: 2786,
      productVariants: [
        ProductVariantEntity(
          id: 'v2a',
          productId: 'p2',
          sku: 'IBU-400',
          barcode: '77777777',
          unitCost: 8.5,
          salePrice: 1250.0,
          isActive: true,
        ),
        ProductVariantEntity(
          id: 'v2b',
          productId: 'p2',
          sku: 'IBU-600',
          unitCost: 12.0,
          salePrice: 1680.0,
          isActive: true,
        ),
      ],
    ),
    ProductEntity(
      id: 'p3',
      name: 'Polo Gsunk Deportivo',
      categoryId: 'cat-ropa',
      categoryName: 'Ropa',
      isActive: false,
      totalStock: 0,
      productVariants: [
        ProductVariantEntity(
          id: 'v3',
          productId: 'p3',
          sku: 'POL-003',
          unitCost: 16.0,
          salePrice: 25.0,
          isActive: false,
        ),
      ],
    ),
  ];
}

AdminCatalogCubit _buildCubit(_FakeProductsRepo repo) {
  const categoriesRepo = _FakeCategoriesRepo([
    CategoryEntity(id: 'cat-fert', name: 'Fertilizantes'),
    CategoryEntity(id: 'cat-med', name: 'Antiinflamatorios'),
    CategoryEntity(id: 'cat-ropa', name: 'Ropa'),
  ]);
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

Widget _wrapScreen({
  required AdminCatalogCubit catalogCubit,
  required AuthCubit authCubit,
  required AppConfigCubit appConfigCubit,
  required NetworkCubit networkCubit,
  required ValueNotifier<AdminHeaderConfig> headerNotifier,
  required bool isDesktopShell,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AdminCatalogCubit>.value(value: catalogCubit),
      BlocProvider<AuthCubit>.value(value: authCubit),
      BlocProvider<AppConfigCubit>.value(value: appConfigCubit),
      BlocProvider<NetworkCubit>.value(value: networkCubit),
    ],
    child: MaterialApp(
      home: AdminShellScope(
        headerNotifier: headerNotifier,
        isDesktop: isDesktopShell,
        updateHeader: (cfg) => headerNotifier.value = cfg,
        child: Scaffold(
          body: const AdminProductsScreen(),
          floatingActionButton: ValueListenableBuilder<AdminHeaderConfig>(
            valueListenable: headerNotifier,
            builder:
                (_, cfg, _) =>
                    cfg.floatingActionButton ?? const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => CatalogLruCache.instance.clear());

  group('AdminProductsScreen QA Completo (Flujos + Responsive + Estados)', () {
    testWidgets(
      'Desktop 1440x900: búsqueda, filtros, selección múltiple, acciones de fila y toggle tabla/grid con 0 overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeProductsRepo(
          allProducts: _sampleProducts(),
          metrics: const CatalogMetricsSummary(
            totalCount: 3,
            inStockCount: 2,
            outOfStockCount: 1,
            lowStockCount: 0,
            totalUnits: 3029,
          ),
        );
        final cubit = _buildCubit(repo);
        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Inventario de Productos'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await cubit.close();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapScreen(
            catalogCubit: cubit,
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Catálogo de Productos'), findsOneWidget);
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);
        expect(find.text('Polo Gsunk Deportivo'), findsOneWidget);

        // 1. Flujo de búsqueda y limpieza
        await tester.enterText(find.byType(TextField).first, 'Powerfol');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(cubit.state.searchTerm, 'Powerfol');
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);
        expect(find.text('Polo Gsunk Deportivo'), findsNothing);

        await tester.tap(find.byTooltip('Limpiar búsqueda (Atajo: Esc)'));
        await tester.pumpAndSettle();
        expect(cubit.state.searchTerm, '');
        expect(find.text('Polo Gsunk Deportivo'), findsOneWidget);

        // 2. Filtros de categoría, estado y stock
        await tester.tap(find.text('Todas las Categorías'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fertilizantes').last);
        await tester.pumpAndSettle();
        expect(cubit.state.selectedCategoryId, 'cat-fert');
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);
        expect(find.text('Polo Gsunk Deportivo'), findsNothing);

        // Volver a Todas las Categorías
        await tester.tap(find.text('Categoría: Fertilizantes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Todas las Categorías').last);
        await tester.pumpAndSettle();
        expect(cubit.state.selectedCategoryId, isNull);

        // Filtro por Estado
        await tester.tap(find.text('Todos los Estados'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Solo Inactivos'));
        await tester.pumpAndSettle();
        expect(cubit.state.filterIsActive, false);
        expect(find.text('Polo Gsunk Deportivo'), findsOneWidget);
        expect(find.text('Powerfol Potasio xLt'), findsNothing);

        await tester.tap(find.text('Solo Inactivos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Todos los Estados'));
        await tester.pumpAndSettle();

        // Filtro por Stock
        await tester.tap(find.text('Cualquier Stock'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Agotados / Críticos'));
        await tester.pumpAndSettle();
        expect(cubit.state.stockFilter, CatalogStockFilter.outOfStock);
        expect(find.text('Polo Gsunk Deportivo'), findsOneWidget);

        await tester.tap(find.text('Agotados'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cualquier Stock').last);
        await tester.pumpAndSettle();

        // 3. Selección múltiple y acción masiva + limpieza automática al cambiar filtro
        final checkboxes = find.byType(Checkbox);
        expect(checkboxes, findsNWidgets(4)); // SelectAll + 3 filas
        await tester.tap(checkboxes.at(1));
        await tester.pumpAndSettle();
        expect(find.text('Copiar Nombres'), findsOneWidget);
        expect(find.text('Desactivar'), findsOneWidget);

        await tester.tap(find.text('Desactivar'));
        await tester.pumpAndSettle();
        expect(repo.bulkCalls, 1);
        expect(repo.lastBulkIds, ['p1']);
        expect(repo.lastBulkActive, false);

        // SelectAll y verificar que cambiar filtro limpia la selección
        await tester.tap(checkboxes.at(0));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AdminProFloatingBulkBar>(
                find.byType(AdminProFloatingBulkBar),
              )
              .visible,
          isTrue,
        );
        await tester.tap(find.text('Todos los Estados'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Solo Activos'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AdminProFloatingBulkBar>(
                find.byType(AdminProFloatingBulkBar),
              )
              .visible,
          isFalse,
        );

        // Restablecer estado para probar acciones de fila
        await tester.tap(find.text('Solo Activos'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Todos los Estados'));
        await tester.pumpAndSettle();

        // 4. Acciones por fila: Vista Rápida y menú Más acciones
        await tester.tap(find.byTooltip('Vista Rápida').first);
        await tester.pumpAndSettle();
        expect(find.byType(ProductQuickViewContent), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(ProductQuickViewContent),
            matching: find.byIcon(Icons.close_rounded),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Más acciones').first);
        await tester.pumpAndSettle();
        expect(find.text('Ver Código QR'), findsOneWidget);
        expect(find.text('Eliminar producto'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // 5. Toggle Tabla -> Tarjetas Grid
        await tester.tap(find.byTooltip('Vista en Tarjetas (Atajo: V)'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);
      },
    );

    testWidgets(
      'Tablet 768x1024: KPIs en 2x2 sin truncamiento, toolbar en 2 filas sin overflow y tabla/tarjetas funcionales',
      (tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeProductsRepo(
          allProducts: _sampleProducts(),
          metrics: const CatalogMetricsSummary(
            totalCount: 24,
            inStockCount: 13,
            outOfStockCount: 11,
            lowStockCount: 1,
            totalUnits: 6452,
          ),
        );
        final cubit = _buildCubit(repo);
        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Inventario de Productos'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await cubit.close();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapScreen(
            catalogCubit: cubit,
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AdminKpiCard), findsNWidgets(4));
        expect(find.byType(AdminProViewToggle), findsOneWidget);
        expect(find.byType(ProductsTabletMasterDetail), findsOneWidget);
        expect(find.byType(ProductQuickViewContent), findsOneWidget);
        expect(find.text('Todas las Categorías'), findsOneWidget);
        expect(find.text('Todos los Estados'), findsOneWidget);
        expect(find.text('Cualquier Stock'), findsOneWidget);
        expect(find.text('Recientes'), findsOneWidget);

        // Seleccionar segundo producto en el panel master actualiza el detail
        final ibuMasterFinder =
            find
                .descendant(
                  of: find.byType(ProductsTabletMasterDetail),
                  matching: find.textContaining('Ibuprofeno'),
                )
                .first;
        await tester.ensureVisible(ibuMasterFinder);
        await tester.pumpAndSettle();
        await tester.tap(ibuMasterFinder);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ProductQuickViewContent),
            matching: find.textContaining('Ibuprofeno'),
          ),
          findsOneWidget,
        );

        // Alternar a Grid 2 columnas en Tablet
        final toggleFinder = find.byTooltip('Vista en Tarjetas (Atajo: V)');
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();
        expect(find.byType(ProductsTabletMasterDetail), findsNothing);
        expect(find.byType(ProductDesktopGridCard), findsNWidgets(3));
      },
    );

    testWidgets(
      'Mobile 390x844: KPIs Bento compactos, buscador sin aplastamiento, tarjetas sin overflow y sheet de filtros funcional',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeProductsRepo(
          allProducts: _sampleProducts(),
          metrics: const CatalogMetricsSummary(
            totalCount: 24,
            inStockCount: 13,
            outOfStockCount: 11,
            lowStockCount: 1,
            totalUnits: 6452,
          ),
        );
        final cubit = _buildCubit(repo);
        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Inventario de Productos'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await cubit.close();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapScreen(
            catalogCubit: cubit,
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AdminProViewToggle), findsNothing);
        expect(find.byType(ProductsMobileFab), findsOneWidget);
        expect(find.text('Buscar producto, SKU...'), findsOneWidget);
        expect(find.text('2,786 unid.'), findsOneWidget);
        expect(find.text('Desde S/ 1,250.00'), findsOneWidget);

        // Verificar target táctil Apple HIG >= 44x44pt en botón ⋮ de tarjetas móviles
        final menuBtn =
            find
                .descendant(
                  of: find.byType(ProductsMobileCardItem).first,
                  matching: find.byType(PopupMenuButton<String>),
                )
                .first;
        final menuSize = tester.getSize(menuBtn);
        expect(menuSize.width, greaterThanOrEqualTo(44.0));
        expect(menuSize.height, greaterThanOrEqualTo(44.0));

        // Abrir modal de filtros móviles y filtrar por Agotados
        await tester.tap(find.byTooltip('Filtros (Atajo: F)'));
        await tester.pumpAndSettle();
        expect(find.text('OPCIONES DE BÚSQUEDA'), findsOneWidget);
        expect(find.text('FECHAS'), findsNothing);
        await tester.tap(find.text('Agotados'));
        await tester.pumpAndSettle();
        expect(cubit.state.stockFilter, CatalogStockFilter.outOfStock);

        // Cerrar modal de filtros
        await tester.tap(find.textContaining('Ver '));
        await tester.pumpAndSettle();
        expect(find.text('Polo Gsunk Deportivo'), findsOneWidget);
      },
    );

    testWidgets(
      'Estados Vacío, Error y SWR Offline Banner funcionan y permiten recuperarse',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeProductsRepo(
          allProducts: const [],
          metrics: const CatalogMetricsSummary(
            totalCount: 0,
            inStockCount: 0,
            outOfStockCount: 0,
            lowStockCount: 0,
            totalUnits: 0,
          ),
        );
        final cubit = _buildCubit(repo);
        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Inventario de Productos'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await cubit.close();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapScreen(
            catalogCubit: cubit,
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        // Estado vacío
        expect(find.byType(ProductsEmptyState), findsOneWidget);
        expect(find.text('No se encontraron productos'), findsOneWidget);

        // Restablecer filtros con datos cargados luego
        repo.allProducts = _sampleProducts();
        await tester.tap(find.text('Restablecer Filtros'));
        await tester.pumpAndSettle();
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);

        // Banner SWR Offline con productos visibles en caché
        repo.shouldFail = true;
        repo.isNetworkFailure = true;
        await cubit.refreshProducts(forceRefresh: true);
        await tester.pumpAndSettle();
        expect(find.byType(ProductsOfflineBanner), findsOneWidget);
        expect(find.text('Powerfol Potasio xLt'), findsOneWidget);

        // Estado de error bloqueante cuando no hay productos
        cubit.emit(
          const AdminCatalogState(
            catalogState: ViewState.error,
            errorMessage: 'Error del servidor',
            isNetworkError: false,
            products: [],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CatalogErrorState), findsOneWidget);
        expect(find.text('Error del servidor'), findsOneWidget);
      },
    );

    testWidgets(
      'Checkbox maestro indeterminado selecciona todos los visibles y atajos se silencian en TextField',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeProductsRepo(
          allProducts: _sampleProducts(),
          metrics: const CatalogMetricsSummary(
            totalCount: 3,
            inStockCount: 2,
            outOfStockCount: 1,
            lowStockCount: 0,
            totalUnits: 3029,
          ),
        );
        final cubit = _buildCubit(repo);
        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Inventario de Productos'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await cubit.close();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapScreen(
            catalogCubit: cubit,
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Seleccionar solo 1 fila -> cabecera pasa a indeterminado (null)
        final checkboxes = find.byType(Checkbox);
        await tester.tap(checkboxes.at(1));
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(checkboxes.at(0)).value, isNull);

        // Al hacer clic en cabecera indeterminada debe seleccionar TODOS los 3 visibles
        await tester.tap(checkboxes.at(0));
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(checkboxes.at(0)).value, isTrue);
        expect(tester.widget<Checkbox>(checkboxes.at(1)).value, isTrue);
        expect(tester.widget<Checkbox>(checkboxes.at(2)).value, isTrue);
        expect(tester.widget<Checkbox>(checkboxes.at(3)).value, isTrue);

        // 2. Enfocar TextField de búsqueda y enviar tecla 'V' -> NO cambia vista
        await tester.tap(find.byType(TextField).first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
        await tester.pumpAndSettle();
        expect(find.byType(ProductDesktopGridCard), findsNothing);

        // Esc desenfoca el TextField y luego 'V' alterna vista 1 sola vez (sin doble listener)
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
        await tester.pumpAndSettle();
        expect(find.byType(ProductDesktopGridCard), findsNWidgets(3));
      },
    );

    testWidgets(
      'AdaptiveDetailSheet muta en 3 niveles: Móvil BottomSheet, Tablet Dialog <= 640px y Desktop SideSheet',
      (tester) async {
        Future<void> openSheetAt(Size size) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          AdaptiveDetailSheet.show(
                            ctx,
                            builder:
                                (_) => const DetailSheetFrame(
                                  title: 'Detalle Test',
                                  body: Text('Contenido Adaptativo'),
                                ),
                          );
                        },
                        child: const Text('Abrir'),
                      ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Abrir'));
          await tester.pumpAndSettle();
        }

        addTearDown(tester.view.resetPhysicalSize);

        // Móvil 390x844 -> BottomSheet
        await openSheetAt(const Size(390, 844));
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Tablet 820x1024 -> Diálogo centrado <= 640px
        await openSheetAt(const Size(820, 1024));
        expect(find.byType(BottomSheet), findsNothing);
        final dialogCard = find.ancestor(
          of: find.byType(DetailSheetFrame),
          matching: find.byType(Material),
        );
        expect(tester.getSize(dialogCard.first).width, lessThanOrEqualTo(640));
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        // Desktop 1440x900 -> SideSheet derecho
        await openSheetAt(const Size(1440, 900));
        final sheetBox = tester.getRect(
          find
              .ancestor(
                of: find.byType(DetailSheetFrame),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(sheetBox.right, greaterThan(1400));
      },
    );
  });
}
