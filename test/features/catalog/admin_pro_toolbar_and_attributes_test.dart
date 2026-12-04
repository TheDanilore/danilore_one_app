import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/usecases/usecase.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/domain/usecases/get_current_user_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/brands_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/categories_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/ingredients_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/products_repository.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_ingredient_ucs.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_variant_ucs.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_current_profile_id_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_product_by_id_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_form/helpers/product_form_dto_mapper.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_form/product_form_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_form/product_form_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_toolbar_wrapper.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/attribute_search_dialog.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variant_draft_card.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/product_form/variant_draft_form_model.dart';

class _FakeProductsRepo implements ProductsRepository {
  final List<Map<String, dynamic>> attributes = [
    {'id': 'attr-talla', 'name': 'Talla'},
    {'id': 'attr-color', 'name': 'Color'},
  ];
  final Map<String, List<Map<String, dynamic>>> valuesByAttr = {
    'attr-talla': [
      {'id': 'val-m', 'value': 'M'},
      {'id': 'val-xl', 'value': 'XL'},
    ],
    'attr-color': [
      {'id': 'val-rojo', 'value': 'Rojo'},
    ],
  };
  int createdValueCalls = 0;

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchAttributes(
    String term,
  ) async {
    final q = term.trim().toLowerCase();
    if (q.isEmpty) return right(List.of(attributes));
    return right(
      attributes
          .where((a) => (a['name'] as String).toLowerCase().contains(q))
          .toList(),
    );
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchAttributeValues(
    String attributeId,
    String term,
  ) async {
    final list = valuesByAttr[attributeId] ?? const [];
    final q = term.trim().toLowerCase();
    if (q.isEmpty) return right(List.of(list));
    return right(
      list
          .where((v) => (v['value'] as String).toLowerCase().contains(q))
          .toList(),
    );
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOrCreateAttribute(
    String name,
  ) async {
    final clean = name.trim();
    for (final a in attributes) {
      if ((a['name'] as String).toLowerCase() == clean.toLowerCase()) {
        return right(a);
      }
    }
    final created = {'id': 'attr-${attributes.length + 1}', 'name': clean};
    attributes.add(created);
    return right(created);
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getOrCreateAttributeValue(
    String attributeId,
    String value,
  ) async {
    createdValueCalls++;
    final clean = value.trim();
    final list = valuesByAttr.putIfAbsent(attributeId, () => []);
    for (final v in list) {
      if ((v['value'] as String).toLowerCase() == clean.toLowerCase()) {
        return right(v);
      }
    }
    final created = {'id': 'val-${createdValueCalls + 10}', 'value': clean};
    list.add(created);
    return right(created);
  }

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
  }) async => right((products: const [], totalCount: 0));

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
  }) => null;

  @override
  CatalogMetricsSummary? getAnyCachedMetrics() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCategoriesRepo implements CategoriesRepository {
  @override
  List<CategoryEntity>? getCachedCategories({
    bool activeOnly = false,
    bool includeProductCount = false,
  }) => const [CategoryEntity(id: 'cat-1', name: 'Ropa')];

  @override
  Future<Either<Failure, List<CategoryEntity>>> getCategories({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = false,
  }) async => right(const [CategoryEntity(id: 'cat-1', name: 'Ropa')]);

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

class _FakeIngredientsRepo implements IngredientsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetCurrentUserUC implements GetCurrentUserUseCase {
  @override
  Future<Either<Failure, AuthUserEntity>> call(NoParams params) async =>
      left(const CacheFailure(message: 'no-user'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeExportUC implements ExportCatalogPdfUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AdminCatalogCubit _createCatalogCubit(_FakeProductsRepo repo) {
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

ProductFormCubit _createFormCubit(_FakeProductsRepo repo) {
  return ProductFormCubit(
    GetCategoriesUC(_FakeCategoriesRepo()),
    GetBrandsUC(_FakeBrandsRepo()),
    GetProductByIdUC(repo),
    GetProductIngredientsUC(_FakeIngredientsRepo()),
    HasVariantSalesUC(repo),
    GetCurrentProfileIdUseCase(_FakeGetCurrentUserUC()),
    SaveProductUseCase(repo),
  );
}

void main() {
  late _FakeProductsRepo fakeProductsRepo;

  setUp(() async {
    fakeProductsRepo = _FakeProductsRepo();
    if (sl.isRegistered<ProductsRepository>()) {
      await sl.unregister<ProductsRepository>();
    }
    sl.registerSingleton<ProductsRepository>(fakeProductsRepo);
  });

  tearDown(() async {
    if (sl.isRegistered<ProductsRepository>()) {
      await sl.unregister<ProductsRepository>();
    }
  });

  group('AdminProToolbar & ProductsToolbarWrapper responsive', () {
    testWidgets(
      'en 680px (móvil) oculta AdminProViewToggle y no genera overflow',
      (tester) async {
        tester.view.physicalSize = const Size(680, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final cubit = _createCatalogCubit(fakeProductsRepo);
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() async {
          searchCtrl.dispose();
          searchFocus.dispose();
          await cubit.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AdminCatalogCubit>.value(
              value: cubit,
              child: Scaffold(
                body: ProductsToolbarWrapper(
                  isDesktop: false,
                  isTablet: false,
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  isTableView: true,
                  onToggleTableView: (_) {},
                  onRefresh: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AdminProViewToggle), findsNothing);
      },
    );

    testWidgets(
      'en 800px (tablet) muestra AdminProViewToggle arriba y los 4 filtros completos en Wrap sin overflow',
      (tester) async {
        tester.view.physicalSize = const Size(800, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final cubit = _createCatalogCubit(fakeProductsRepo);
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() async {
          searchCtrl.dispose();
          searchFocus.dispose();
          await cubit.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AdminCatalogCubit>.value(
              value: cubit,
              child: Scaffold(
                body: ProductsToolbarWrapper(
                  isDesktop: false,
                  isTablet: true,
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  isTableView: true,
                  onToggleTableView: (_) {},
                  onRefresh: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AdminProViewToggle), findsOneWidget);
        expect(find.text('Todas las Categorías'), findsOneWidget);
        expect(find.text('Todos los Estados'), findsOneWidget);
        expect(find.text('Cualquier Stock'), findsOneWidget);
        expect(find.text('Recientes'), findsOneWidget);
      },
    );

    testWidgets(
      'en 1120px (desktop ajustado con 4 filtros) cae a layout de 2 niveles sin overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1120, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final cubit = _createCatalogCubit(fakeProductsRepo);
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() async {
          searchCtrl.dispose();
          searchFocus.dispose();
          await cubit.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AdminCatalogCubit>.value(
              value: cubit,
              child: Scaffold(
                body: ProductsToolbarWrapper(
                  isDesktop: true,
                  isTablet: false,
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  isTableView: true,
                  onToggleTableView: (_) {},
                  onRefresh: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AdminProViewToggle), findsOneWidget);
        expect(find.text('Cualquier Stock'), findsOneWidget);
        expect(find.text('Recientes'), findsOneWidget);
      },
    );
  });

  group('Atributos en VariantDraftCard y AttributeSearchDialog con teclado', () {
    test(
      'updateVariantDraft detecta cambios de valor con misma cantidad de atributos',
      () async {
        final cubit = _createFormCubit(fakeProductsRepo);
        addTearDown(cubit.close);

        cubit.hydrateSyncIfCached(null);
        cubit.setHasMultipleVariants(true);

        final initial = cubit.state.variantDrafts.first;
        cubit.updateVariantDraft(
          0,
          initial.copyWith(
            selectedAttributes: const [
              {
                'attribute_id': 'attr-talla',
                'attribute_name': 'Talla',
                'value_id': 'val-m',
                'value_name': 'M',
              },
            ],
          ),
          syncState: true,
        );

        expect(
          cubit
              .state
              .variantDrafts
              .first
              .selectedAttributes
              .first['value_name'],
          'M',
        );

        cubit.updateVariantDraft(
          0,
          cubit.state.variantDrafts.first.copyWith(
            selectedAttributes: const [
              {
                'attribute_id': 'attr-talla',
                'attribute_name': 'Talla',
                'value_id': 'val-xl',
                'value_name': 'XL',
              },
            ],
          ),
          syncState: true,
        );

        expect(
          cubit
              .state
              .variantDrafts
              .first
              .selectedAttributes
              .first['value_name'],
          'XL',
        );
      },
    );

    testWidgets(
      'seleccionar atributo y valor persiste incluso cuando un cambio de altura de teclado reconstruye VariantDraftCard',
      (tester) async {
        tester.view.physicalSize = const Size(620, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final cubit = _createFormCubit(fakeProductsRepo);
        addTearDown(cubit.close);

        cubit.hydrateSyncIfCached(null);
        cubit.setHasMultipleVariants(true);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<ProductFormCubit>.value(
              value: cubit,
              child: Scaffold(
                body: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: BlocBuilder<ProductFormCubit, ProductFormState>(
                        buildWhen: (p, c) => p.variantDrafts != c.variantDrafts,
                        builder: (context, state) {
                          final draft = state.variantDrafts.first;
                          return VariantDraftCard(
                            key: ValueKey(draft.clientTempId),
                            index: 0,
                            draft: draft,
                            onRemove: () {},
                            onDuplicate: () {},
                            onPickImage: () {},
                            onActiveChanged: (_) {},
                            onUpdate: (newDraft, {syncState = false}) {
                              cubit.updateVariantDraft(
                                0,
                                newDraft,
                                syncState: syncState,
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Añadir propiedad'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buscar propiedad...'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Talla'));
        await tester.pumpAndSettle();

        // Simular teclado abierto antes de elegir el valor
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();

        await tester.tap(find.text('Buscar valor...'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        await tester.tap(find.text('M'));
        await tester.pump();

        // Simular repliegue inmediato del teclado virtual que dispara LayoutBuilder
        tester.view.viewInsets = FakeViewPadding.zero;
        tester.view.physicalSize = const Size(620, 880);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Talla'), findsOneWidget);
        expect(find.text('M'), findsOneWidget);
        expect(
          cubit.state.variantDrafts.first.selectedAttributes,
          hasLength(1),
        );
        expect(
          cubit.state.variantDrafts.first.selectedAttributes.first['value_id'],
          'val-m',
        );
      },
    );

    testWidgets(
      'AttributeSearchDialog con teclado abierto (viewInsets.bottom = 320) no desborda y crea valor al enviar por teclado aunque exista coincidencia parcial',
      (tester) async {
        tester.view.physicalSize = const Size(480, 800);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetViewInsets();
        });

        Map<String, dynamic>? dialogResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          dialogResult = await showDialog<Map<String, dynamic>>(
                            context: context,
                            builder:
                                (_) => const AttributeSearchDialog(
                                  mode: AttributeSearchMode.value,
                                  parentAttributeId: 'attr-talla',
                                  parentAttributeName: 'Talla',
                                ),
                          );
                        },
                        child: const Text('Abrir'),
                      ),
                    ),
                  ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Valor para Talla'), findsOneWidget);

        // Buscar 'L' cuando existe coincidencia parcial 'XL'
        await tester.enterText(find.byType(TextField), 'L');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Crear "L"'), findsOneWidget);

        // Enviar desde la acción del teclado (sin esperar o incluso con debounce)
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(dialogResult, isNotNull);
        expect(dialogResult!['value'], 'L');
        expect(fakeProductsRepo.createdValueCalls, 1);
      },
    );
  });

  group('ProductFormCubit.addVariantDraft & herencia de precios/atributos', () {
    test(
      'addVariantDraft hereda precios, reorden y propiedades de atributos (sin valores) manteniendo SKU/barcode/imágenes vacíos',
      () async {
        final cubit = _createFormCubit(fakeProductsRepo);
        addTearDown(() => cubit.close());

        await cubit.loadInitialData(null);
        cubit.setHasMultipleVariants(true);

        // Configurar variante base (#1) con precios y atributo completo
        final base = cubit.state.variantDrafts.first.copyWith(
          sku: 'SKU-BASE-01',
          barcode: '77500001',
          unitCost: '16.00',
          price: '25.00',
          wholesalePrice: '22.00',
          wholesaleMinQuantity: '12',
          reorderPoint: '5',
          selectedAttributes: const [
            {
              'attribute_id': 'attr-talla',
              'attribute_name': 'Talla',
              'value_id': 'val-m',
              'value_name': 'M',
            },
          ],
        );
        cubit.updateVariantDraft(0, base, syncState: true);

        // Agregar variante #2 -> hereda precios, reorden y llave de Talla sin valor
        cubit.addVariantDraft();

        expect(cubit.state.variantDrafts, hasLength(2));
        final second = cubit.state.variantDrafts[1];
        expect(second.unitCost, '16.00');
        expect(second.price, '25.00');
        expect(second.wholesalePrice, '22.00');
        expect(second.wholesaleMinQuantity, '12');
        expect(second.reorderPoint, '5');
        expect(second.sku, isEmpty);
        expect(second.barcode, isEmpty);
        expect(second.urlsExistentes, isEmpty);
        expect(second.nuevasImagenes, isEmpty);
        expect(second.selectedAttributes, hasLength(1));
        expect(second.selectedAttributes.first['attribute_id'], 'attr-talla');
        expect(second.selectedAttributes.first['attribute_name'], 'Talla');
        expect(second.selectedAttributes.first['value_id'], isNull);
        expect(second.selectedAttributes.first['value_name'], '');
      },
    );

    test(
      'ProductFormDtoMapper.buildSavePayload ignora atributos heredados sin value_id sin lanzar excepción',
      () {
        final draftWithPartialAttr = VariantDraftFormModel(
          price: '25.00',
          unitCost: '16.00',
          selectedAttributes: const [
            {
              'attribute_id': 'attr-talla',
              'attribute_name': 'Talla',
              'value_id': null,
              'value_name': '',
            },
            {
              'attribute_id': 'attr-color',
              'attribute_name': 'Color',
              'value_id': 'val-rojo',
              'value_name': 'Rojo',
            },
          ],
        );

        final payload = ProductFormDtoMapper.buildSavePayload(
          productToEdit: null,
          nombre: 'Polo Prueba',
          desc: '',
          categoryId: 'cat-1',
          brandId: null,
          productType: 'good',
          stockControl: true,
          batchManagementEnabled: false,
          isActive: true,
          salesChannels: const {'web': true},
          slug: 'polo-prueba',
          seoTitle: 'Polo Prueba',
          seoDescription: '',
          changelog: const [],
          detailRows: const [],
          formImages: const [],
          variantDrafts: [draftWithPartialAttr],
          removedVariantIds: const [],
          ingredientsEnabled: false,
          ingredientRows: const [],
          profileId: 'u-1',
        );

        expect(payload.variants, hasLength(1));
        expect(payload.variants.first.attributeValueIds, ['val-rojo']);
      },
    );
  });
}
