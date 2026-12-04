import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/brand_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_category_chips.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_grid_view.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_header.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_pro_table_view.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_product_skeleton.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_status_states.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_camera_scanner_dialog.dart';

/// Viewport principal del catálogo con [BlocSelector] granulares por sección
/// (Header, Chips y Resultados) para aislar los rebuilds en dispositivos de gama baja.
class CatalogMainViewport extends StatelessWidget {
  final AdminCatalogCubit cubit;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool isTableView;
  final bool isDark;
  final bool isMobile;
  final bool isTablet;
  final String currencySymbol;
  final bool canCreate;
  final bool canEdit;
  final ValueNotifier<String?> selectedProductIdNotifier;
  final ValueChanged<bool> onToggleTableView;
  final VoidCallback onExport;
  final VoidCallback? onAddProduct;
  final ValueChanged<ProductEntity> onEditProduct;
  final Future<void> Function(ProductEntity) onToggleActive;
  final Future<void> Function(List<ProductEntity>, bool) onBulkToggleActive;
  final ValueChanged<ProductEntity> onSale;
  final ValueChanged<ProductEntity> onProductSelected;

  const CatalogMainViewport({
    super.key,
    required this.cubit,
    required this.searchController,
    required this.searchFocusNode,
    required this.isTableView,
    required this.isDark,
    required this.isMobile,
    required this.isTablet,
    required this.currencySymbol,
    required this.canCreate,
    required this.canEdit,
    required this.selectedProductIdNotifier,
    required this.onToggleTableView,
    required this.onExport,
    required this.onAddProduct,
    required this.onEditProduct,
    required this.onToggleActive,
    required this.onBulkToggleActive,
    required this.onSale,
    required this.onProductSelected,
  });

  Widget _buildHeaderSliver(BuildContext context) {
    return BlocSelector<
      AdminCatalogCubit,
      AdminCatalogState,
      ({bool isExporting, bool isRevalidating, bool searchByIngredient})
    >(
      selector:
          (s) => (
            isExporting: s.actionState == ViewState.loading,
            isRevalidating:
                s.isRevalidating ||
                (s.catalogState == ViewState.loading && s.products.isNotEmpty),
            searchByIngredient: s.searchByIngredient,
          ),
      builder: (context, header) {
        return SliverPersistentHeader(
          pinned: true,
          delegate: _CatalogHeaderDelegate(
            minHeight: 70.0,
            maxHeight: header.searchByIngredient ? 122.0 : 70.0,
            isExporting: header.isExporting,
            isRevalidating: header.isRevalidating,
            searchByIngredient: header.searchByIngredient,
            isTableView: isTableView,
            isDark: isDark,
            canCreate: canCreate,
            child: ColoredBox(
              color: isDark ? AppColors.darkBackground : AppColors.background,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CatalogHeader(
                    searchController: searchController,
                    searchFocusNode: searchFocusNode,
                    isExporting: header.isExporting,
                    isTableView: isTableView,
                    onToggleTableView: onToggleTableView,
                    onExport: onExport,
                    onSearchSubmitted: cubit.submitSearch,
                    onScanBarcode: () async {
                      final res = await PosCameraScannerDialog.show(context);
                      if (!context.mounted || res == null) return;
                      final query = res.product.name;
                      searchController.text = query;
                      cubit.submitSearch(query, force: true);
                      AppSnackbar.show(
                        context,
                        message: 'Código detectado: ${res.product.name}',
                        type: SnackbarType.info,
                      );
                    },
                    searchByIngredient: header.searchByIngredient,
                    onToggleIngredientSearch: cubit.toggleSearchByIngredient,
                    onAddProduct: onAddProduct,
                  ),
                  if (header.isExporting || header.isRevalidating)
                    const LinearProgressIndicator(
                      color: AppColors.teal,
                      minHeight: 2,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChipsSliver() {
    return BlocSelector<
      AdminCatalogCubit,
      AdminCatalogState,
      ({
        bool searchByIngredient,
        List<CategoryEntity> categories,
        String? selectedCategoryId,
        List<BrandEntity> brands,
        String? selectedBrandId,
        bool? filterIsActive,
        CatalogSortOption sortOption,
        CatalogStockFilter stockFilter,
      })
    >(
      selector:
          (s) => (
            searchByIngredient: s.searchByIngredient,
            categories: s.categories,
            selectedCategoryId: s.selectedCategoryId,
            brands: s.brands,
            selectedBrandId: s.selectedBrandId,
            filterIsActive: s.filterIsActive,
            sortOption: s.sortOption,
            stockFilter: s.stockFilter,
          ),
      builder: (context, filters) {
        if (filters.searchByIngredient) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }
        return SliverToBoxAdapter(
          child: CategoryChips(
            categories: filters.categories,
            selectedCategoryId: filters.selectedCategoryId,
            onSelected: cubit.setCategory,
            brands: filters.brands,
            selectedBrandId: filters.selectedBrandId,
            onBrandSelected: cubit.setBrand,
            filterIsActive: filters.filterIsActive,
            onStatusSelected: cubit.setFilterIsActive,
            sortOption: filters.sortOption,
            onSortSelected: cubit.setSortOption,
            stockFilter: filters.stockFilter,
            onStockFilterSelected: cubit.setStockFilter,
            onClearAllFilters: cubit.resetAllFilters,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const double fabsBottomPadding = 16.0;
    final headerSliver = _buildHeaderSliver(context);
    final chipsSliver = _buildChipsSliver();

    return BlocSelector<
      AdminCatalogCubit,
      AdminCatalogState,
      ({
        ViewState catalogState,
        List<ProductEntity> products,
        int currentPage,
        int itemsPerPage,
        int totalCount,
        String? errorMessage,
        bool searchByIngredient,
        String searchTerm,
        Map<String, String> matchedIngredients,
      })
    >(
      selector:
          (s) => (
            catalogState: s.catalogState,
            products: s.products,
            currentPage: s.currentPage,
            itemsPerPage: s.itemsPerPage,
            totalCount: s.totalCount,
            errorMessage: s.errorMessage,
            searchByIngredient: s.searchByIngredient,
            searchTerm: s.searchTerm,
            matchedIngredients: s.matchedIngredients,
          ),
      builder: (context, data) {
        // 1. Carga Inicial (Zero-Shimmer: solo si la lista en memoria está vacía)
        if (data.products.isEmpty &&
            (data.catalogState == ViewState.loading ||
                data.catalogState == ViewState.initial)) {
          return RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: () => cubit.refreshProducts(forceRefresh: true),
            child: CustomScrollView(
              slivers: [
                headerSliver,
                chipsSliver,
                if (isTableView && !isMobile)
                  const SliverPadding(
                    padding: EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(child: CatalogTableSkeleton()),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 260,
                            mainAxisExtent: 280,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => const AdminProductSkeleton(),
                        childCount: 12,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }

        // 2. Estado de Error (solo cuando no hay productos en caché para mostrar)
        if (data.errorMessage != null && data.products.isEmpty) {
          return RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: () => cubit.refreshProducts(forceRefresh: true),
            child: CustomScrollView(
              slivers: [
                headerSliver,
                chipsSliver,
                SliverFillRemaining(
                  child: CatalogErrorState(
                    message: data.errorMessage!,
                    onRetry: () => cubit.refreshProducts(forceRefresh: true),
                  ),
                ),
              ],
            ),
          );
        }

        // 3. Estado Vacío
        if (data.products.isEmpty &&
            (data.catalogState == ViewState.success ||
                data.catalogState == ViewState.empty)) {
          return RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: () => cubit.refreshProducts(forceRefresh: true),
            child: CustomScrollView(
              slivers: [
                headerSliver,
                chipsSliver,
                SliverFillRemaining(
                  child: CatalogEmptyState(
                    searchByIngredient: data.searchByIngredient,
                    searchTerm: data.searchTerm,
                    onRetry: () {
                      if (data.searchTerm.isNotEmpty) {
                        searchController.clear();
                        cubit.clearSearch();
                      } else {
                        cubit.refreshProducts(forceRefresh: true);
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        }

        // 4. Vista Tabla Pro (Desktop & Tablet)
        if (isTableView && !isMobile) {
          return RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: () => cubit.refreshProducts(forceRefresh: true),
            child: ValueListenableBuilder<String?>(
              valueListenable: selectedProductIdNotifier,
              builder: (context, selectedId, _) {
                ProductEntity? selectedProduct;
                if (selectedId != null) {
                  for (final p in data.products) {
                    if (p.id == selectedId) {
                      selectedProduct = p;
                      break;
                    }
                  }
                }
                return CatalogProTableView(
                  products: data.products,
                  pageSize: data.itemsPerPage,
                  currentPage: data.currentPage,
                  totalCount: data.totalCount,
                  onPageChanged: cubit.setPage,
                  onPageSizeChanged: cubit.setItemsPerPage,
                  headerSliver: headerSliver,
                  chipsSliver: chipsSliver,
                  bottomPadding: fabsBottomPadding,
                  selectedProduct: selectedProduct,
                  currencySymbol: currencySymbol,
                  canEdit: canEdit,
                  onProductSelected: onProductSelected,
                  onSale: onSale,
                  onToggleActive: onToggleActive,
                  onBulkToggleActive: onBulkToggleActive,
                  onEdit: onEditProduct,
                );
              },
            ),
          );
        }

        // 5. Vista Cuadrícula Fluid (Móvil / Tablet / Desktop)
        return RefreshIndicator(
          color: Theme.of(context).colorScheme.primary,
          onRefresh: () => cubit.refreshProducts(forceRefresh: true),
          child: ValueListenableBuilder<String?>(
            valueListenable: selectedProductIdNotifier,
            builder: (context, selectedId, _) {
              return CatalogGridScrollView(
                products: data.products,
                pageSize: data.itemsPerPage,
                currentPage: data.currentPage,
                totalCount: data.totalCount,
                onPageChanged: cubit.setPage,
                onPageSizeChanged: cubit.setItemsPerPage,
                onSale: onSale,
                onToggleActive: onToggleActive,
                onProductTap: onProductSelected,
                selectedProductId: selectedId,
                searchByIngredient: data.searchByIngredient,
                matchedIngredients: data.matchedIngredients,
                bottomPadding: fabsBottomPadding,
                headerSliver: headerSliver,
                chipsSliver: chipsSliver,
                onEdit: onEditProduct,
                currencySymbol: currencySymbol,
                canEdit: canEdit,
                isPosMode: false,
              );
            },
          ),
        );
      },
    );
  }
}

class _CatalogHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double minHeight;
  final double maxHeight;
  final bool isExporting;
  final bool isRevalidating;
  final bool searchByIngredient;
  final bool isTableView;
  final bool isDark;
  final bool canCreate;

  const _CatalogHeaderDelegate({
    required this.child,
    required this.minHeight,
    required this.maxHeight,
    required this.isExporting,
    required this.isRevalidating,
    required this.searchByIngredient,
    required this.isTableView,
    required this.isDark,
    required this.canCreate,
  });

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _CatalogHeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        isExporting != oldDelegate.isExporting ||
        isRevalidating != oldDelegate.isRevalidating ||
        searchByIngredient != oldDelegate.searchByIngredient ||
        isTableView != oldDelegate.isTableView ||
        isDark != oldDelegate.isDark ||
        canCreate != oldDelegate.canCreate;
  }
}
