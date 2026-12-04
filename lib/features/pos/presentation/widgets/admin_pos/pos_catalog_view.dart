import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_category_chips.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_grid_view.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_status_states.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_state.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_header.dart';

extension ProductToCartExtension on ProductEntity {
  CartItemEntity toCartItem({int? warehouseStock}) {
    final variant = defaultVariant;
    final cartKey = variant?.id ?? id;
    final effectiveStock = warehouseStock ?? totalStock;
    return CartItemEntity(
      productId: id,
      productName: name,
      cartKey: cartKey,
      variantId: variant?.id,
      variantLabel: variant?.label,
      quantity: 1,
      unitPrice: displaySalePrice ?? 0.0,
      unitCost: variant?.unitCost ?? 0.0,
      availableStock:
          stockControl ? effectiveStock : CartItemEntity.unlimitedStock,
      usesBatches: usesBatches,
      wholesalePrice: variant?.wholesalePrice,
      sku: variant?.sku,
      imageUrl: primaryImageUrl,
      isSelected: true,
    );
  }
}

class PosCatalogView extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onScanBarcode;
  final VoidCallback? onExitPos;
  final bool isCashierOnly;
  final ValueChanged<ProductEntity> onSale;

  const PosCatalogView({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    required this.onScanBarcode,
    required this.onExitPos,
    required this.isCashierOnly,
    required this.onSale,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.12);

    return Column(
      children: [
        // Header y filtros siempre fijos arriba (no se pierden al hacer scroll)
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border(bottom: BorderSide(color: dividerColor)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCatalogHeader(context),
              _buildCategoryChips(context),
            ],
          ),
        ),
        // Grilla de productos con una sola paginación (la interna de CatalogGridScrollView)
        Expanded(
          child: BlocSelector<PosCubit, PosState, String?>(
            selector: (posState) => posState.selectedWarehouseId,
            builder: (context, selectedWarehouseId) {
              return BlocBuilder<AdminCatalogCubit, AdminCatalogState>(
                buildWhen:
                    (prev, current) =>
                        prev.products != current.products ||
                        prev.catalogState != current.catalogState ||
                        prev.errorMessage != current.errorMessage ||
                        prev.currentPage != current.currentPage ||
                        prev.totalCount != current.totalCount ||
                        prev.searchByIngredient != current.searchByIngredient ||
                        prev.matchedIngredients != current.matchedIngredients ||
                        prev.searchTerm != current.searchTerm,
                builder:
                    (context, state) => _buildMainContent(
                      context,
                      context.read<AdminCatalogCubit>(),
                      state,
                      warehouseId: selectedWarehouseId,
                    ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: BlocSelector<AdminCatalogCubit, AdminCatalogState, bool>(
        selector: (state) => state.searchByIngredient,
        builder: (context, searchByIngredient) {
          return PosHeader(
            searchController: searchController,
            searchFocusNode: searchFocusNode,
            onSearchChanged: onSearchChanged,
            searchByIngredient: searchByIngredient,
            onToggleIngredientSearch:
                context.read<AdminCatalogCubit>().toggleSearchByIngredient,
            onScanBarcode: onScanBarcode,
            onBack: isCashierOnly ? null : onExitPos,
          );
        },
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    return BlocBuilder<AdminCatalogCubit, AdminCatalogState>(
      buildWhen:
          (prev, current) =>
              prev.categories != current.categories ||
              prev.selectedCategoryId != current.selectedCategoryId ||
              prev.brands != current.brands ||
              prev.selectedBrandId != current.selectedBrandId ||
              prev.filterIsActive != current.filterIsActive ||
              prev.sortOption != current.sortOption ||
              prev.stockFilter != current.stockFilter,
      builder: (context, state) {
        if (state.categories.isEmpty && state.brands.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: CategoryChips(
            categories: state.categories,
            selectedCategoryId: state.selectedCategoryId,
            onSelected: context.read<AdminCatalogCubit>().setCategory,
            brands: state.brands,
            selectedBrandId: state.selectedBrandId,
            onBrandSelected: context.read<AdminCatalogCubit>().setBrand,
            filterIsActive: state.filterIsActive,
            showStatusFilter: false,
            sortOption: state.sortOption,
            onSortSelected: context.read<AdminCatalogCubit>().setSortOption,
            stockFilter: state.stockFilter,
            onStockFilterSelected:
                context.read<AdminCatalogCubit>().setStockFilter,
            onClearAllFilters: () {
              final cubit = context.read<AdminCatalogCubit>();
              cubit.setCategory(null);
              cubit.setBrand(null);
              cubit.setStockFilter(CatalogStockFilter.all);
              cubit.setSortOption(CatalogSortOption.recent);
              cubit.setFilterIsActive(true);
            },
          ),
        );
      },
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    AdminCatalogCubit cubit,
    AdminCatalogState state, {
    String? warehouseId,
  }) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    if (state.catalogState == ViewState.loading && state.products.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          final crossAxisCount =
              availableWidth >= 1000
                  ? 5
                  : availableWidth >= 750
                  ? 4
                  : availableWidth >= 520
                  ? 3
                  : 2;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 0.75,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: 12,
            itemBuilder:
                (_, _) => const AppShimmer(
                  width: double.infinity,
                  height: double.infinity,
                  borderRadius: 16,
                ),
          );
        },
      );
    }

    if (state.errorMessage != null && state.products.isEmpty) {
      return Center(child: CatalogErrorState(message: state.errorMessage!));
    }

    if (state.products.isEmpty && state.catalogState != ViewState.loading) {
      return Center(
        child: CatalogEmptyState(
          searchByIngredient: state.searchByIngredient,
          searchTerm: state.searchTerm,
        ),
      );
    }

    return CatalogGridScrollView(
      products: state.products,
      pageSize: AdminCatalogState.pageSize,
      currentPage: state.currentPage,
      totalCount: state.totalCount,
      onPageChanged: cubit.setPage,
      onSale: onSale,
      onToggleActive: (p) => Future.value(),
      searchByIngredient: state.searchByIngredient,
      matchedIngredients: state.matchedIngredients,
      bottomPadding: screenWidth >= 800 ? 24 : 100,
      isPosMode: true,
      warehouseId: warehouseId,
      onEdit: (product) {},
      headerSliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
      chipsSliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
    );
  }
}
