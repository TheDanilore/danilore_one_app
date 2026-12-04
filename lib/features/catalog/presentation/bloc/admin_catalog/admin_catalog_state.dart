import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/catalog_metrics_summary.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';

class AdminCatalogState extends Equatable {
  final ViewState catalogState;
  final ViewState actionState;
  final bool isRevalidating;
  final List<CategoryEntity> categories;
  final List<BrandEntity> brands;
  final List<ProductEntity> products;
  final Map<String, String> matchedIngredients;
  final String? selectedCategoryId;
  final String? selectedBrandId;
  final String searchTerm;
  final bool searchByIngredient;
  final bool? filterIsActive;
  final CatalogSortOption sortOption;
  final CatalogStockFilter stockFilter;
  final int totalCount;
  final CatalogMetricsSummary? metrics;
  final int currentPage;
  final int itemsPerPage;
  final String? errorMessage;
  final bool isNetworkError;

  const AdminCatalogState({
    this.catalogState = ViewState.initial,
    this.actionState = ViewState.initial,
    this.isRevalidating = false,
    this.categories = const [],
    this.brands = const [],
    this.products = const [],
    this.matchedIngredients = const {},
    this.selectedCategoryId,
    this.selectedBrandId,
    this.searchTerm = '',
    this.searchByIngredient = false,
    this.filterIsActive,
    this.sortOption = CatalogSortOption.recent,
    this.stockFilter = CatalogStockFilter.all,
    this.totalCount = 0,
    this.metrics,
    this.currentPage = 0,
    this.itemsPerPage = pageSize,
    this.errorMessage,
    this.isNetworkError = false,
  });

  static const int pageSize = 15;
  int get totalPages =>
      totalCount == 0 ? 1 : (totalCount / itemsPerPage).ceil();
  bool get isLoading => catalogState == ViewState.loading;
  bool get isLoadingAction => actionState == ViewState.loading;

  AdminCatalogState copyWith({
    ViewState? catalogState,
    ViewState? actionState,
    bool? isRevalidating,
    List<CategoryEntity>? categories,
    List<BrandEntity>? brands,
    List<ProductEntity>? products,
    Map<String, String>? matchedIngredients,
    String? selectedCategoryId,
    String? selectedBrandId,
    String? searchTerm,
    bool? searchByIngredient,
    bool? filterIsActive,
    CatalogSortOption? sortOption,
    CatalogStockFilter? stockFilter,
    int? totalCount,
    CatalogMetricsSummary? metrics,
    int? currentPage,
    int? itemsPerPage,
    String? errorMessage,
    bool? isNetworkError,
    bool clearCategory = false,
    bool clearBrand = false,
    bool clearError = false,
    bool clearFilterIsActive = false,
    bool clearMetrics = false,
  }) {
    return AdminCatalogState(
      catalogState: catalogState ?? this.catalogState,
      actionState: actionState ?? this.actionState,
      isRevalidating: isRevalidating ?? this.isRevalidating,
      categories: categories ?? this.categories,
      brands: brands ?? this.brands,
      products: products ?? this.products,
      matchedIngredients: matchedIngredients ?? this.matchedIngredients,
      selectedCategoryId:
          clearCategory
              ? null
              : (selectedCategoryId ?? this.selectedCategoryId),
      selectedBrandId:
          clearBrand ? null : (selectedBrandId ?? this.selectedBrandId),
      searchTerm: searchTerm ?? this.searchTerm,
      searchByIngredient: searchByIngredient ?? this.searchByIngredient,
      filterIsActive:
          clearFilterIsActive ? null : (filterIsActive ?? this.filterIsActive),
      sortOption: sortOption ?? this.sortOption,
      stockFilter: stockFilter ?? this.stockFilter,
      totalCount: totalCount ?? this.totalCount,
      metrics: clearMetrics ? null : (metrics ?? this.metrics),
      currentPage: currentPage ?? this.currentPage,
      itemsPerPage: itemsPerPage ?? this.itemsPerPage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isNetworkError:
          clearError ? false : (isNetworkError ?? this.isNetworkError),
    );
  }

  @override
  List<Object?> get props => [
    catalogState,
    actionState,
    isRevalidating,
    categories,
    brands,
    products,
    matchedIngredients,
    selectedCategoryId,
    selectedBrandId,
    searchTerm,
    searchByIngredient,
    filterIsActive,
    sortOption,
    stockFilter,
    totalCount,
    metrics,
    currentPage,
    itemsPerPage,
    errorMessage,
    isNetworkError,
  ];
}
