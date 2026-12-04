import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/services/catalog_export_service.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/catalog_form_mutations_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/delete_product_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/export_catalog_pdf_usecase.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_brands_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_products_uc.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';

@lazySingleton
class AdminCatalogCubit extends Cubit<AdminCatalogState> {
  final GetCategoriesUC getCategoriesUC;
  final GetBrandsUC getBrandsUC;
  final GetProductsUC getProductsUC;
  final SetProductActiveUC setProductActiveUC;
  final BulkSetProductsActiveUC bulkSetProductsActiveUC;
  final DeleteProductUC deleteProductUC;
  final ClearCatalogCacheUC clearCatalogCacheUC;
  final ExportCatalogPdfUseCase exportCatalogPdfUC;

  Timer? _debounce;
  int _loadRequestId = 0;

  static Map<String, String> _extractMatchedIngredients(
    List<ProductEntity> products,
  ) {
    final map = <String, String>{};
    for (final p in products) {
      final ingName =
          (p.details['active_ingredient'] ??
                  p.details['active_ingredients'] ??
                  p.details['principio_activo'] ??
                  p.details['formula'])
              ?.toString();
      if (ingName != null && ingName.isNotEmpty) {
        map[p.id] = ingName;
      }
    }
    return map;
  }

  static CatalogMetricsSummary? _safeGetCachedMetrics(
    GetProductsUC getProductsUC, {
    String? searchQuery,
    String? categoryId,
    String? brandId,
    bool? isActive,
    bool searchByIngredient = false,
    bool forCustomer = false,
    int limit = AdminCatalogState.pageSize,
    int offset = 0,
    CatalogStockFilter? stockFilter,
    CatalogSortOption? sortOption,
  }) {
    try {
      return getProductsUC.getCachedMetrics(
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
    } on NoSuchMethodError {
      return null;
    }
  }

  static CatalogMetricsSummary? _safeGetAnyCachedMetrics(
    GetProductsUC getProductsUC,
  ) {
    try {
      return getProductsUC.getAnyCachedMetrics();
    } on NoSuchMethodError {
      return null;
    }
  }

  static AdminCatalogState _resolveInitialState({
    required GetCategoriesUC getCategoriesUC,
    required GetBrandsUC getBrandsUC,
    required GetProductsUC getProductsUC,
  }) {
    final cachedCats = getCategoriesUC.getCached() ?? const [];
    final cachedBrands = getBrandsUC.getCached(activeOnly: true) ?? const [];

    final cachedPage =
        getProductsUC.getCached(
          searchQuery: '',
          categoryId: null,
          brandId: null,
          isActive: null,
          searchByIngredient: false,
          forCustomer: false,
          limit: AdminCatalogState.pageSize,
          offset: 0,
          sortOption: CatalogSortOption.recent,
          stockFilter: CatalogStockFilter.all,
        ) ??
        getProductsUC.getAnyCached();

    final cachedMetrics =
        _safeGetCachedMetrics(
          getProductsUC,
          searchQuery: '',
          categoryId: null,
          brandId: null,
          isActive: null,
          searchByIngredient: false,
          forCustomer: false,
          limit: AdminCatalogState.pageSize,
          offset: 0,
          sortOption: CatalogSortOption.recent,
          stockFilter: CatalogStockFilter.all,
        ) ??
        _safeGetAnyCachedMetrics(getProductsUC);

    if (cachedPage != null && cachedPage.products.isNotEmpty) {
      return AdminCatalogState(
        catalogState: ViewState.success,
        categories: cachedCats,
        brands: cachedBrands,
        products: cachedPage.products,
        totalCount: cachedPage.totalCount,
        metrics: cachedMetrics,
        matchedIngredients: _extractMatchedIngredients(cachedPage.products),
      );
    }

    return AdminCatalogState(
      catalogState: ViewState.initial,
      categories: cachedCats,
      brands: cachedBrands,
    );
  }

  AdminCatalogCubit({
    required this.getCategoriesUC,
    required this.getBrandsUC,
    required this.getProductsUC,
    required this.setProductActiveUC,
    required this.bulkSetProductsActiveUC,
    required this.deleteProductUC,
    required this.clearCatalogCacheUC,
    required this.exportCatalogPdfUC,
  }) : super(
         _resolveInitialState(
           getCategoriesUC: getCategoriesUC,
           getBrandsUC: getBrandsUC,
           getProductsUC: getProductsUC,
         ),
       );

  Future<void> loadInitialData() async {
    final futures = <Future<void>>[];
    if (state.categories.isEmpty) futures.add(_fetchCategories());
    if (state.brands.isEmpty) futures.add(_fetchBrands());

    if (state.products.isEmpty) {
      if (futures.isNotEmpty) {
        await Future.wait(futures);
      }
      await refreshProducts();
    } else {
      // Revalidación en segundo plano en paralelo (Stale-While-Revalidate)
      futures.add(_loadProducts(silent: true));
      await Future.wait(futures);
    }
  }

  /// Restablece el estado en cierre de sesión sin cerrar el singleton.
  Future<void> resetSession() async {
    _debounce?.cancel();
    _loadRequestId++;
    await clearCatalogCacheUC();
    if (!isClosed) {
      emit(const AdminCatalogState());
    }
  }

  // ─── Categorías y Marcas ───────────────────────────────────────────────────

  Future<void> _fetchCategories({bool forceRefresh = false}) async {
    final result = await getCategoriesUC(
      forceRefresh: forceRefresh,
      includeProductCount: false,
    );
    if (isClosed) return;
    result.fold((failure) {
      LoggerService.e(
        'Error al cargar categorías: ${failure.message}',
        tag: 'ADMIN_CATALOG_CUBIT',
        error: failure,
        stackTrace: StackTrace.current,
      );
    }, (cats) => emit(state.copyWith(categories: cats)));
  }

  Future<void> _fetchBrands({bool forceRefresh = false}) async {
    final result = await getBrandsUC(
      activeOnly: true,
      forceRefresh: forceRefresh,
      includeProductCount: false,
    );
    if (isClosed) return;
    result.fold((failure) {
      LoggerService.e(
        'Error al cargar marcas: ${failure.message}',
        tag: 'ADMIN_CATALOG_CUBIT',
        error: failure,
        stackTrace: StackTrace.current,
      );
    }, (brands) => emit(state.copyWith(brands: brands)));
  }

  // ─── Filtros y Paginación ──────────────────────────────────────────────────

  void submitSearch(String term, {bool force = false}) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    final cleaned = term.trim();
    if (!force && state.searchTerm == cleaned) return;

    emit(state.copyWith(searchTerm: cleaned, currentPage: 0));
    refreshProducts();
  }

  void clearSearch() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    submitSearch('', force: true);
  }

  void setSearchTerm(String term) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    final cleaned = term.trim();
    if (state.searchTerm == cleaned) return;

    // Debounce de 350ms para minimizar Egress y peticiones en Supabase
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (isClosed) return;
      emit(state.copyWith(searchTerm: cleaned, currentPage: 0));
      refreshProducts();
    });
  }

  void setCategory(String? categoryId) {
    if (state.selectedCategoryId == categoryId) return;
    emit(
      categoryId == null
          ? state.copyWith(clearCategory: true, currentPage: 0)
          : state.copyWith(selectedCategoryId: categoryId, currentPage: 0),
    );
    refreshProducts();
  }

  void setBrand(String? brandId) {
    if (state.selectedBrandId == brandId) return;
    emit(
      brandId == null
          ? state.copyWith(clearBrand: true, currentPage: 0)
          : state.copyWith(selectedBrandId: brandId, currentPage: 0),
    );
    refreshProducts();
  }

  void toggleSearchByIngredient(bool value) {
    if (state.searchByIngredient == value) return;
    emit(
      state.copyWith(
        searchByIngredient: value,
        clearCategory: value,
        currentPage: 0,
      ),
    );
    refreshProducts();
  }

  void setFilterIsActive(bool? value) {
    if (state.filterIsActive == value) return;
    emit(
      value == null
          ? state.copyWith(clearFilterIsActive: true, currentPage: 0)
          : state.copyWith(filterIsActive: value, currentPage: 0),
    );
    refreshProducts();
  }

  /// Sincroniza el filtro activo del POS desde caché L1 de forma síncrona
  /// (Zero-Shimmer) al retornar desde otra vista del catálogo.
  Future<void> ensurePosActiveCatalog() async {
    if (state.filterIsActive == true && state.products.isNotEmpty) {
      return;
    }

    final cached = getProductsUC.getCached(
      searchQuery: state.searchTerm,
      categoryId: state.selectedCategoryId,
      brandId: state.selectedBrandId,
      isActive: true,
      searchByIngredient: state.searchByIngredient,
      forCustomer: false,
      limit: state.itemsPerPage,
      offset: 0,
      sortOption: state.sortOption,
      stockFilter: state.stockFilter,
    );

    if (cached != null) {
      emit(
        state.copyWith(
          filterIsActive: true,
          currentPage: 0,
          catalogState:
              cached.products.isEmpty ? ViewState.empty : ViewState.success,
          products: cached.products,
          matchedIngredients: _extractMatchedIngredients(cached.products),
          totalCount: cached.totalCount,
          clearError: true,
        ),
      );
      return;
    }

    if (state.products.isNotEmpty) {
      emit(state.copyWith(filterIsActive: true, currentPage: 0));
      await _loadProducts(silent: true);
      return;
    }

    setFilterIsActive(true);
  }

  void setSortOption(CatalogSortOption option) {
    if (state.sortOption == option) return;
    emit(state.copyWith(sortOption: option, currentPage: 0));
    refreshProducts();
  }

  void setStockFilter(CatalogStockFilter filter) {
    if (state.stockFilter == filter) return;
    emit(state.copyWith(stockFilter: filter, currentPage: 0));
    refreshProducts();
  }

  void resetAllFilters() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    emit(
      state.copyWith(
        searchTerm: '',
        searchByIngredient: false,
        clearCategory: true,
        clearBrand: true,
        clearFilterIsActive: true,
        sortOption: CatalogSortOption.recent,
        stockFilter: CatalogStockFilter.all,
        currentPage: 0,
      ),
    );
    refreshProducts();
  }

  void setPage(int page) {
    if (state.currentPage == page || page < 0) return;
    emit(state.copyWith(currentPage: page));
    refreshProducts();
  }

  void setItemsPerPage(int count) {
    if (state.itemsPerPage == count) return;
    emit(state.copyWith(itemsPerPage: count, currentPage: 0));
    refreshProducts();
  }

  Future<void> refreshProducts({bool forceRefresh = false}) async {
    if (forceRefresh) {
      getProductsUC.invalidateCatalogCache();
    }
    await _loadProducts(bypassCache: forceRefresh);
  }

  void decrementStockLocal(
    Map<String, int> soldQuantities, {
    String? warehouseId,
  }) {
    if (soldQuantities.isEmpty) return;

    // Parchear caché L1 (incluyendo lotes por almacén) sin invalidación destructiva
    getProductsUC.patchStockInCache(soldQuantities, warehouseId: warehouseId);

    if (state.products.isEmpty) return;

    final updatedProducts =
        state.products.map((product) {
          final soldQty = soldQuantities[product.id];
          if (soldQty == null || soldQty <= 0 || !product.stockControl) {
            return product;
          }
          final newStock = (product.totalStock - soldQty).clamp(0, 1 << 30);

          var remainingToDeduct = soldQty.toDouble();
          final updatedBatches =
              product.warehouseStockBatches.map((batch) {
                if (remainingToDeduct <= 0) return batch;
                final matchesWh =
                    warehouseId == null ||
                    warehouseId.isEmpty ||
                    batch.warehouseId == warehouseId;
                if (!matchesWh || batch.availableQuantity <= 0) return batch;

                final deduct =
                    batch.availableQuantity >= remainingToDeduct
                        ? remainingToDeduct
                        : batch.availableQuantity;
                remainingToDeduct -= deduct;
                return batch.copyWith(
                  availableQuantity: batch.availableQuantity - deduct,
                );
              }).toList();

          return product.copyWith(
            totalStock: newStock,
            warehouseStockBatches: updatedBatches,
          );
        }).toList();

    emit(state.copyWith(products: updatedProducts));
  }

  Future<void> _loadProducts({
    bool silent = false,
    bool bypassCache = false,
  }) async {
    final currentRequestId = ++_loadRequestId;
    final offset = state.currentPage * state.itemsPerPage;

    if (!silent && !bypassCache) {
      final cached = getProductsUC.getCached(
        searchQuery: state.searchTerm,
        categoryId: state.selectedCategoryId,
        brandId: state.selectedBrandId,
        isActive: state.filterIsActive,
        searchByIngredient: state.searchByIngredient,
        forCustomer: false,
        limit: state.itemsPerPage,
        offset: offset,
        sortOption: state.sortOption,
        stockFilter: state.stockFilter,
      );
      if (cached != null) {
        final cachedMetrics = _safeGetCachedMetrics(
          getProductsUC,
          searchQuery: state.searchTerm,
          categoryId: state.selectedCategoryId,
          brandId: state.selectedBrandId,
          isActive: state.filterIsActive,
          searchByIngredient: state.searchByIngredient,
          forCustomer: false,
          limit: state.itemsPerPage,
          offset: offset,
          sortOption: state.sortOption,
          stockFilter: state.stockFilter,
        );
        emit(
          state.copyWith(
            catalogState:
                cached.products.isEmpty ? ViewState.empty : ViewState.success,
            isRevalidating: false,
            products: cached.products,
            matchedIngredients: _extractMatchedIngredients(cached.products),
            totalCount: cached.totalCount,
            metrics: cachedMetrics,
            clearMetrics: cachedMetrics == null,
            clearError: true,
          ),
        );
        return;
      }
    }

    // Zero-Shimmer: solo mostrar estado de carga invasivo si no hay productos en pantalla
    if (state.products.isEmpty) {
      final fallbackCached = bypassCache ? null : getProductsUC.getAnyCached();
      if (fallbackCached != null && fallbackCached.products.isNotEmpty) {
        emit(
          state.copyWith(
            catalogState: ViewState.success,
            isRevalidating: true,
            products: fallbackCached.products,
            matchedIngredients: _extractMatchedIngredients(
              fallbackCached.products,
            ),
            totalCount: fallbackCached.totalCount,
            clearError: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            catalogState: ViewState.loading,
            isRevalidating: false,
            clearError: true,
          ),
        );
      }
    } else {
      emit(state.copyWith(isRevalidating: true, clearError: true));
    }

    final result = await getProductsUC(
      searchQuery: state.searchTerm,
      categoryId: state.selectedCategoryId,
      brandId: state.selectedBrandId,
      isActive: state.filterIsActive,
      searchByIngredient: state.searchByIngredient,
      limit: state.itemsPerPage,
      offset: offset,
      sortByPriceAsc: state.sortOption == CatalogSortOption.priceAsc,
      stockFilter: state.stockFilter,
      sortOption: state.sortOption,
    );

    if (currentRequestId != _loadRequestId || isClosed) return;

    result.fold(
      (failure) {
        final message = switch (failure) {
          NetworkFailure() => 'Sin conexión a internet.',
          UnauthorizedFailure() => failure.message,
          _ => failure.message,
        };

        emit(
          state.copyWith(
            catalogState:
                state.products.isEmpty ? ViewState.error : state.catalogState,
            isRevalidating: false,
            errorMessage: message,
            isNetworkError: failure is NetworkFailure,
          ),
        );
      },
      (data) {
        final fetchedMetrics = _safeGetCachedMetrics(
          getProductsUC,
          searchQuery: state.searchTerm,
          categoryId: state.selectedCategoryId,
          brandId: state.selectedBrandId,
          isActive: state.filterIsActive,
          searchByIngredient: state.searchByIngredient,
          forCustomer: false,
          limit: state.itemsPerPage,
          offset: offset,
          sortOption: state.sortOption,
          stockFilter: state.stockFilter,
        );
        emit(
          state.copyWith(
            catalogState:
                data.products.isEmpty ? ViewState.empty : ViewState.success,
            isRevalidating: false,
            products: data.products,
            matchedIngredients: _extractMatchedIngredients(data.products),
            totalCount: data.totalCount,
            metrics: fetchedMetrics,
            clearMetrics: fetchedMetrics == null,
            clearError: true,
          ),
        );
      },
    );
  }

  // ─── Acciones de Mutación ──────────────────────────────────────────────────

  Future<bool> toggleProductActive(ProductEntity product) async {
    if (state.isLoadingAction) return false;
    final willActivate = !product.isActive;

    emit(state.copyWith(actionState: ViewState.loading, clearError: true));
    final result = await setProductActiveUC(product.id, willActivate);
    if (isClosed) return false;

    return result.fold(
      (failure) {
        LoggerService.e(
          'Error al alternar estado activo del producto ${product.id}: ${failure.message}',
          tag: 'ADMIN_CATALOG_CUBIT',
          error: failure,
          stackTrace: StackTrace.current,
        );
        emit(
          state.copyWith(
            actionState: ViewState.error,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
      (_) {
        final updatedProducts =
            state.products
                .map(
                  (p) =>
                      p.id == product.id
                          ? p.copyWith(isActive: willActivate)
                          : p,
                )
                .toList();

        emit(
          state.copyWith(
            actionState: ViewState.success,
            products: updatedProducts,
          ),
        );
        return true;
      },
    );
  }

  /// Actualiza en bloque el estado activo de múltiples productos en 1 solo RPC atómico.
  /// Retorna la cantidad actualizada o `-1` si ocurrió un error.
  Future<int> bulkSetProductsActive(
    List<String> productIds,
    bool isActive,
  ) async {
    if (state.isLoadingAction || productIds.isEmpty) return 0;

    emit(state.copyWith(actionState: ViewState.loading, clearError: true));
    final result = await bulkSetProductsActiveUC(productIds, isActive);
    if (isClosed) return -1;

    return result.fold(
      (failure) {
        LoggerService.e(
          'Error en actualización masiva de estado (${productIds.length} productos): ${failure.message}',
          tag: 'ADMIN_CATALOG_CUBIT',
          error: failure,
          stackTrace: StackTrace.current,
        );
        emit(
          state.copyWith(
            actionState: ViewState.error,
            errorMessage: failure.message,
          ),
        );
        return -1;
      },
      (updatedCount) {
        final idSet = productIds.toSet();
        final updatedProducts =
            state.products
                .map(
                  (p) =>
                      idSet.contains(p.id) ? p.copyWith(isActive: isActive) : p,
                )
                .toList();

        emit(
          state.copyWith(
            actionState: ViewState.success,
            products: updatedProducts,
          ),
        );
        return updatedCount;
      },
    );
  }

  Future<bool> deleteProduct(String productId) async {
    if (state.isLoadingAction) return false;

    emit(state.copyWith(actionState: ViewState.loading, clearError: true));
    final result = await deleteProductUC(productId);
    if (isClosed) return false;

    return result.fold(
      (failure) {
        LoggerService.e(
          'Error al eliminar producto $productId: ${failure.message}',
          tag: 'ADMIN_CATALOG_CUBIT',
          error: failure,
          stackTrace: StackTrace.current,
        );
        emit(
          state.copyWith(
            actionState: ViewState.error,
            errorMessage: failure.message,
          ),
        );
        return false;
      },
      (_) {
        final removed =
            state.products.where((p) => p.id == productId).firstOrNull;
        final updatedProducts = List<ProductEntity>.from(state.products)
          ..removeWhere((p) => p.id == productId);

        final currentMetrics = state.metrics;
        final updatedMetrics =
            (currentMetrics != null && removed != null)
                ? currentMetrics.copyWith(
                  totalCount:
                      currentMetrics.totalCount > 0
                          ? currentMetrics.totalCount - 1
                          : 0,
                  inStockCount:
                      (!removed.stockControl || removed.totalStock > 0) &&
                              currentMetrics.inStockCount > 0
                          ? currentMetrics.inStockCount - 1
                          : currentMetrics.inStockCount,
                  outOfStockCount:
                      (removed.stockControl && removed.totalStock <= 0) &&
                              currentMetrics.outOfStockCount > 0
                          ? currentMetrics.outOfStockCount - 1
                          : currentMetrics.outOfStockCount,
                  totalUnits: (currentMetrics.totalUnits - removed.totalStock)
                      .clamp(0, 1 << 30),
                )
                : currentMetrics;

        emit(
          state.copyWith(
            actionState: ViewState.success,
            catalogState:
                updatedProducts.isEmpty ? ViewState.empty : state.catalogState,
            products: updatedProducts,
            totalCount: (state.totalCount > 0) ? state.totalCount - 1 : 0,
            metrics: updatedMetrics,
          ),
        );
        return true;
      },
    );
  }

  Future<void> forceSync() async {
    emit(state.copyWith(actionState: ViewState.loading, clearError: true));
    await clearCatalogCacheUC();
    await Future.wait([
      _fetchCategories(forceRefresh: true),
      _fetchBrands(forceRefresh: true),
      refreshProducts(forceRefresh: true),
    ]);
    if (!isClosed) {
      emit(state.copyWith(actionState: ViewState.success));
    }
  }

  // ─── Exportación (PDF / Excel / CSV) ───────────────────────────────────────

  Future<void> exportCatalogPdf({
    required int optionsMode,
    required List<String> selectedIds,
    String currencySymbol = 'S/',
  }) => exportCatalog(
    format: CatalogExportFormat.pdf,
    optionsMode: optionsMode,
    selectedIds: selectedIds,
    currencySymbol: currencySymbol,
  );

  Future<void> exportCatalog({
    required CatalogExportFormat format,
    required int optionsMode,
    required List<String> selectedIds,
    String currencySymbol = 'S/',
  }) async {
    if (state.isLoadingAction) return;
    emit(state.copyWith(actionState: ViewState.loading, clearError: true));

    try {
      late final List<ProductEntity> filteredProducts;

      // Optimización Data Egress: si el modo es "Solo esta página", NO consultar Supabase
      if (optionsMode == 0) {
        filteredProducts = state.products;
      } else {
        final result = await getProductsUC(
          searchQuery: state.searchTerm,
          categoryId: state.selectedCategoryId,
          brandId: state.selectedBrandId,
          isActive: state.filterIsActive,
          searchByIngredient: state.searchByIngredient,
          limit: 50,
          offset: 0,
          sortByPriceAsc: state.sortOption == CatalogSortOption.priceAsc,
          stockFilter: state.stockFilter,
          sortOption: state.sortOption,
        );

        final allProducts = result.fold<List<ProductEntity>?>((failure) {
          LoggerService.e(
            'Error al cargar productos para exportar: ${failure.message}',
            tag: 'ADMIN_CATALOG_CUBIT',
            error: failure,
            stackTrace: StackTrace.current,
          );
          emit(
            state.copyWith(
              actionState: ViewState.error,
              errorMessage: 'Error al cargar productos: ${failure.message}',
            ),
          );
          return null;
        }, (data) => data.products);

        if (allProducts == null || isClosed) return;

        if (optionsMode == 2) {
          final idSet = selectedIds.toSet();
          filteredProducts =
              allProducts.where((p) => idSet.contains(p.id)).toList();
        } else {
          filteredProducts = allProducts.take(50).toList();
        }
      }

      if (filteredProducts.isEmpty) {
        emit(
          state.copyWith(
            actionState: ViewState.error,
            errorMessage:
                optionsMode == 2
                    ? 'No hay productos seleccionados.'
                    : 'No hay productos para exportar.',
          ),
        );
        return;
      }

      final exportResult = await exportCatalogPdfUC(
        products: filteredProducts,
        format: format,
        currencySymbol: currencySymbol,
      );

      if (isClosed) return;

      exportResult.fold(
        (failure) {
          LoggerService.e(
            'Error al exportar catálogo (${format.name}): ${failure.message}',
            tag: 'ADMIN_CATALOG_CUBIT',
            error: failure,
            stackTrace: StackTrace.current,
          );
          emit(
            state.copyWith(
              actionState: ViewState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (outcome) {
          emit(
            state.copyWith(
              actionState:
                  outcome == CatalogExportOutcome.cancelled
                      ? ViewState.initial
                      : ViewState.success,
            ),
          );
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en exportCatalog',
        tag: 'ADMIN_CATALOG_CUBIT',
        error: e,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            actionState: ViewState.error,
            errorMessage: Failure.from(e).message,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
