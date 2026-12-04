import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/hardware_barcode_gun_detector.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';
import 'package:danilore_one_app/core/widgets/admin_page_header.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/dialogs/adaptive_destructive_dialog.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_dialogs.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_status_states.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/desktop/products_desktop_table.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_metrics_bar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_mobile_skeleton.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_mobile_sliver_list.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_screen_widgets.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/products_toolbar_wrapper.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/quick_view/product_quick_view_sheet.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/tablet/products_tablet_master_detail.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory/inventory_qr_sheet.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';

/// Pantalla Principal de Catálogo e Inventario de Productos para Administradores.
/// Diseño adaptativo de alta densidad para Desktop/Tablet (Tabla Pro + Grid multi-columna)
/// y ergonomía móvil virtualizada O(1) con `SliverList`.
///
/// Optimizada con Frame-0 Zero-Shimmer (SWR), métricas globales 1-RTT, acciones
/// masivas atómicas, caché de miniaturas acotada y guardas RBAC granulares.
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final FocusNode _screenFocusNode;
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isFabExtended = ValueNotifier<bool>(true);
  final _gunDetector = HardwareBarcodeGunDetector();
  bool _isTableView = true;
  String? _tabletSelectedProductId;

  // Selección múltiple aislada mediante ValueNotifier (0 rebuilds globales)
  final ValueNotifier<Set<String>> _selectedProductIdsNotifier =
      ValueNotifier<Set<String>>({});

  @override
  void initState() {
    super.initState();
    _screenFocusNode = FocusNode();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _screenFocusNode.requestFocus();
      final cubit = context.read<AdminCatalogCubit>();
      _searchCtrl.text = cubit.state.searchTerm;
      cubit.loadInitialData();
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      if (_scrollController.offset > 20 && _isFabExtended.value) {
        _isFabExtended.value = false;
      } else if (_scrollController.offset <= 20 && !_isFabExtended.value) {
        _isFabExtended.value = true;
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _isFabExtended.dispose();
    _scrollController.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _screenFocusNode.dispose();
    _selectedProductIdsNotifier.dispose();
    super.dispose();
  }

  void _toggleProductSelected(String id, bool isSelected) {
    final current = Set<String>.from(_selectedProductIdsNotifier.value);
    if (isSelected) {
      current.add(id);
    } else {
      current.remove(id);
    }
    _selectedProductIdsNotifier.value = current;
  }

  void _selectAllPage(List<ProductEntity> pageProducts, bool selectAll) {
    final current = Set<String>.from(_selectedProductIdsNotifier.value);
    if (selectAll) {
      for (final p in pageProducts) {
        current.add(p.id);
      }
    } else {
      for (final p in pageProducts) {
        current.remove(p.id);
      }
    }
    _selectedProductIdsNotifier.value = current;
  }

  void _clearSelection() {
    if (_selectedProductIdsNotifier.value.isNotEmpty) {
      _selectedProductIdsNotifier.value = {};
    }
  }

  void _resetFilters(AdminCatalogCubit cubit) {
    _searchCtrl.clear();
    _clearSelection();
    cubit.resetAllFilters();
  }

  Future<void> _toggleProductoActivo(
    ProductEntity product,
    AdminCatalogCubit cubit,
  ) async {
    final willActivate = !product.isActive;
    final ok = await cubit.toggleProductActive(product);
    if (ok && mounted) {
      AppSnackbar.show(
        context,
        message:
            willActivate
                ? '"${product.name}" activado correctamente.'
                : '"${product.name}" desactivado correctamente.',
        type: SnackbarType.success,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _handleBulkSetActive(
    List<String> productIds,
    bool isActive,
    AdminCatalogCubit cubit,
  ) async {
    final updated = await cubit.bulkSetProductsActive(productIds, isActive);
    if (updated >= 0 && mounted) {
      _clearSelection();
      final verb = isActive ? 'activados' : 'desactivados';
      AppSnackbar.show(
        context,
        message: '$updated producto(s) $verb correctamente.',
        type: SnackbarType.success,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> _confirmDeleteProduct(
    ProductEntity product,
    AdminCatalogCubit cubit,
  ) async {
    final variantCount = product.productVariants.length;
    final variantText =
        variantCount > 0 ? ' y sus $variantCount variantes vinculadas' : '';

    await AdaptiveDestructiveDialog.show(
      context: context,
      title: 'Eliminar Producto',
      itemName: product.name,
      matchText: product.name,
      description:
          'Esta acción eliminará permanentemente "${product.name}"$variantText, sus códigos de barra, relaciones de inventario y configuración de precios.\n\nNota de Seguridad: La acción será rechazada si el producto cuenta con existencias activas en almacén, órdenes de compra a proveedores, ventas o movimientos en Kardex.',
      confirmButtonText: 'Eliminar Producto',
      onConfirmAsync: () async {
        final success = await cubit.deleteProduct(product.id);
        if (success && mounted) {
          _toggleProductSelected(product.id, false);
          AppSnackbar.show(
            context,
            message: 'Producto eliminado correctamente',
            type: SnackbarType.success,
          );
        }
        return success;
      },
    );
  }

  Future<void> _handleExport(
    AdminCatalogCubit cubit,
    String currencySymbol,
  ) async {
    final state = cubit.state;
    final res = await CatalogDialogs.showExportOptionsDialog(
      context,
      state.products,
      state.products.length,
      totalCount: state.totalCount,
      initialSelectedIds: _selectedProductIdsNotifier.value,
    );
    if (res != null && mounted) {
      await cubit.exportCatalog(
        format: res.format,
        optionsMode: res.mode,
        selectedIds: res.selectedIds.toList(),
        currencySymbol: currencySymbol,
      );
      if (mounted && cubit.state.actionState == ViewState.success) {
        AppSnackbar.show(
          context,
          message: 'Catálogo exportado correctamente.',
          type: SnackbarType.success,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  void _showProductQuickView(
    ProductEntity product,
    AdminCatalogCubit cubit,
    String currencySymbol,
  ) {
    ProductQuickViewSheet.show(
      context,
      product: product,
      cubit: cubit,
      currencySymbol: currencySymbol,
      onToggleActive: () => _toggleProductoActivo(product, cubit),
      onEdit: () {
        context.go(
          '/products/product-form/${product.id}',
          extra: {'productToEdit': product},
        );
      },
      onOpenFullDetail: () {
        context.go('/product/${product.id}', extra: product);
      },
    );
  }

  void _showProductQr(ProductEntity product) {
    final firstVariant =
        product.productVariants.isNotEmpty
            ? product.productVariants.first
            : null;
    InventoryQrSheet.show(
      context,
      productId: product.id,
      variantId: firstVariant?.id ?? '',
      productName: product.name,
      variantName: firstVariant?.label,
      sku: firstVariant?.sku,
      barcode: firstVariant?.barcode,
    );
  }

  Widget _buildPaginationSliver(
    AdminCatalogState state,
    AdminCatalogCubit cubit,
    BuildContext context, {
    bool hasFab = false,
  }) {
    if (state.products.isEmpty) {
      return SliverToBoxAdapter(child: SizedBox(height: hasFab ? 88 : 24));
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, hasFab ? 88 : 28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.03),
          ),
          child: AdminPageBlocks(
            currentPage: state.currentPage,
            totalPages: state.totalPages,
            onPageChanged: cubit.setPage,
            totalItems: state.totalCount,
            itemsPerPage: state.itemsPerPage,
            onItemsPerPageChanged: cubit.setItemsPerPage,
            itemName: 'productos',
          ),
        ),
      ),
    );
  }

  Widget _buildSliverBody(
    AdminCatalogState state,
    AdminCatalogCubit cubit, {
    required bool isMobile,
    required bool isTablet,
    required String currencySymbol,
    required bool canViewCosts,
    required bool canEdit,
    required bool canDelete,
  }) {
    final hasCachedProducts = state.products.isNotEmpty;
    final isLoadingInitial =
        (state.catalogState == ViewState.loading ||
            state.catalogState == ViewState.initial) &&
        !hasCachedProducts;

    if (isLoadingInitial) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver:
            !isMobile
                ? SliverToBoxAdapter(
                  child: ProductsDesktopTable(
                    products: const [],
                    selectedProductIds: const {},
                    matchedIngredients: const {},
                    currencySymbol: currencySymbol,
                    forceCardLayout: isTablet || !_isTableView,
                    canViewCosts: canViewCosts,
                    canEdit: canEdit,
                    canDelete: canDelete,
                    isLoading: true,
                    onProductSelected: (_, _) {},
                    onSelectAllPage: (_) {},
                    onRowTap: (_) {},
                    onToggleActive: (_) {},
                    onEdit: (_) {},
                    onDelete: (_) {},
                  ),
                )
                : const ProductsMobileSkeletonList(),
      );
    }

    if (state.errorMessage != null && state.products.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver: SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 48.0),
            child: Center(
              child: CatalogErrorState(
                message: state.errorMessage!,
                isNetworkError: state.isNetworkError,
                onRetry: () => cubit.refreshProducts(forceRefresh: true),
              ),
            ),
          ),
        ),
      );
    }

    if (state.products.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver: SliverToBoxAdapter(
          child: ProductsEmptyState(onResetFilters: () => _resetFilters(cubit)),
        ),
      );
    }

    // Tablet (680–1079 px): Master-Detail Split-View por defecto o Grid 2 columnas
    if (isTablet) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver: SliverToBoxAdapter(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child:
                _isTableView
                    ? ProductsTabletMasterDetail(
                      key: const ValueKey('tablet_split'),
                      products: state.products,
                      selectedProductId: _tabletSelectedProductId,
                      onSelectProduct:
                          (p) =>
                              setState(() => _tabletSelectedProductId = p.id),
                      matchedIngredients: state.matchedIngredients,
                      currencySymbol: currencySymbol,
                      canViewCosts: canViewCosts,
                      canEdit: canEdit,
                      canDelete: canDelete,
                      isLoading: state.isRevalidating,
                      onToggleActive: (p) => _toggleProductoActivo(p, cubit),
                      onEdit: (p) {
                        context.go(
                          '/products/product-form/${p.id}',
                          extra: {'productToEdit': p},
                        );
                      },
                      onDelete: (p) => _confirmDeleteProduct(p, cubit),
                      onOpenFullDetail: (p) {
                        context.go('/product/${p.id}', extra: p);
                      },
                      onShowQr: _showProductQr,
                    )
                    : ValueListenableBuilder<Set<String>>(
                      key: const ValueKey('tablet_grid'),
                      valueListenable: _selectedProductIdsNotifier,
                      builder: (context, selectedIds, _) {
                        return ProductsDesktopTable(
                          products: state.products,
                          selectedProductIds: selectedIds,
                          matchedIngredients: state.matchedIngredients,
                          currencySymbol: currencySymbol,
                          forceCardLayout: true,
                          currentSortOption: state.sortOption,
                          onSortChanged: cubit.setSortOption,
                          canViewCosts: canViewCosts,
                          canEdit: canEdit,
                          canDelete: canDelete,
                          isLoading: state.isRevalidating,
                          onProductSelected: _toggleProductSelected,
                          onSelectAllPage:
                              (selectAll) =>
                                  _selectAllPage(state.products, selectAll),
                          onBulkSetActive:
                              (ids, isActive) =>
                                  _handleBulkSetActive(ids, isActive, cubit),
                          onRowTap:
                              (p) => _showProductQuickView(
                                p,
                                cubit,
                                currencySymbol,
                              ),
                          onToggleActive:
                              (p) => _toggleProductoActivo(p, cubit),
                          onShowQr: _showProductQr,
                          onEdit: (p) {
                            context.go(
                              '/products/product-form/${p.id}',
                              extra: {'productToEdit': p},
                            );
                          },
                          onDelete: (p) => _confirmDeleteProduct(p, cubit),
                          paginationConfig: AdminTablePaginationConfig(
                            currentPage: state.currentPage + 1,
                            pageSize: state.itemsPerPage,
                            totalItems: state.totalCount,
                            totalPagesOverride: state.totalPages,
                            pageSizeOptions:
                                {15, 25, 50, 100, state.itemsPerPage}.toList()
                                  ..sort(),
                            onPageChanged: (page) {
                              _clearSelection();
                              cubit.setPage(page - 1);
                            },
                            onPageSizeChanged: cubit.setItemsPerPage,
                          ),
                        );
                      },
                    ),
          ),
        ),
      );
    }

    // Desktop (>= 1080 px): Tabla Pro de alta densidad o Grid multi-columna con transición orgánica
    if (!isMobile) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        sliver: SliverToBoxAdapter(
          child: ValueListenableBuilder<Set<String>>(
            valueListenable: _selectedProductIdsNotifier,
            builder: (context, selectedIds, _) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: KeyedSubtree(
                  key: ValueKey('desktop_view_$_isTableView'),
                  child: ProductsDesktopTable(
                    products: state.products,
                    selectedProductIds: selectedIds,
                    matchedIngredients: state.matchedIngredients,
                    currencySymbol: currencySymbol,
                    forceCardLayout: !_isTableView,
                    currentSortOption: state.sortOption,
                    onSortChanged: cubit.setSortOption,
                    canViewCosts: canViewCosts,
                    canEdit: canEdit,
                    canDelete: canDelete,
                    isLoading: state.isRevalidating,
                    onProductSelected: _toggleProductSelected,
                    onSelectAllPage:
                        (selectAll) =>
                            _selectAllPage(state.products, selectAll),
                    onBulkSetActive:
                        (ids, isActive) =>
                            _handleBulkSetActive(ids, isActive, cubit),
                    onRowTap:
                        (p) => _showProductQuickView(p, cubit, currencySymbol),
                    onToggleActive: (p) => _toggleProductoActivo(p, cubit),
                    onShowQr: _showProductQr,
                    onEdit: (p) {
                      context.go(
                        '/products/product-form/${p.id}',
                        extra: {'productToEdit': p},
                      );
                    },
                    onDelete: (p) => _confirmDeleteProduct(p, cubit),
                    paginationConfig: AdminTablePaginationConfig(
                      currentPage: state.currentPage + 1,
                      pageSize: state.itemsPerPage,
                      totalItems: state.totalCount,
                      totalPagesOverride: state.totalPages,
                      pageSizeOptions:
                          {15, 25, 50, 100, state.itemsPerPage}.toList()
                            ..sort(),
                      onPageChanged: (page) {
                        _clearSelection();
                        cubit.setPage(page - 1);
                      },
                      onPageSizeChanged: cubit.setItemsPerPage,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    // Móvil (< 680 px): Virtualización estricta O(1) mediante SliverList
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      sliver: ProductsMobileSliverList(
        products: state.products,
        matchedIngredients: state.matchedIngredients,
        currencySymbol: currencySymbol,
        canEdit: canEdit,
        canDelete: canDelete,
        onTapProduct: (p) => _showProductQuickView(p, cubit, currencySymbol),
        onToggleActive: (p) => _toggleProductoActivo(p, cubit),
        onEdit: (p) {
          context.go(
            '/products/product-form/${p.id}',
            extra: {'productToEdit': p},
          );
        },
        onDelete: (p) => _confirmDeleteProduct(p, cubit),
        onOpenFullDetail: (p) {
          context.go('/product/${p.id}', extra: p);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AdminCatalogCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canCreate = context.hasPermission(AppPermissions.productsCreate);
    final canEdit = context.hasPermission(AppPermissions.productsEdit);
    final canDelete = context.hasPermission(AppPermissions.productsDelete);
    final canViewCosts = context.hasPermission(
      AppPermissions.productsCostsView,
    );

    return BlocSelector<AppConfigCubit, AppConfigState, String>(
      selector: (cfg) => cfg.currencySymbol,
      builder: (context, currencySymbol) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isMobile = width < 680;
            final isTablet = width >= 680 && width < 1080;

            return ProductsKeyboardHandler(
              screenFocusNode: _screenFocusNode,
              searchFocusNode: _searchFocusNode,
              searchController: _searchCtrl,
              gunDetector: _gunDetector,
              canCreate: canCreate,
              hasSelection: () => _selectedProductIdsNotifier.value.isNotEmpty,
              onBarcodeDetected: (barcode) {
                _searchCtrl.text = barcode;
                cubit.submitSearch(barcode, force: true);
                AppSnackbar.show(
                  context,
                  message: 'Lector detectó código: $barcode',
                  type: SnackbarType.info,
                );
              },
              onNewProduct: () => context.go('/products/product-form'),
              onRefresh: () {
                cubit.refreshProducts(forceRefresh: true);
                AppSnackbar.show(
                  context,
                  message: 'Catálogo de productos actualizado',
                  type: SnackbarType.info,
                  duration: const Duration(seconds: 2),
                );
              },
              onToggleView: () => setState(() => _isTableView = !_isTableView),
              onClearSelection: _clearSelection,
              onClearSearch: cubit.clearSearch,
              child: MultiBlocListener(
                listeners: [
                  BlocListener<AdminCatalogCubit, AdminCatalogState>(
                    listenWhen:
                        (previous, current) =>
                            previous.actionState != current.actionState &&
                            current.actionState == ViewState.error,
                    listener: (context, state) {
                      AppSnackbar.show(
                        context,
                        message: state.errorMessage ?? 'Ocurrió un error',
                        type: SnackbarType.error,
                      );
                    },
                  ),
                  BlocListener<AdminCatalogCubit, AdminCatalogState>(
                    listenWhen:
                        (previous, current) =>
                            previous.currentPage != current.currentPage ||
                            previous.searchTerm != current.searchTerm ||
                            previous.selectedCategoryId !=
                                current.selectedCategoryId ||
                            previous.selectedBrandId !=
                                current.selectedBrandId ||
                            previous.filterIsActive != current.filterIsActive ||
                            previous.stockFilter != current.stockFilter,
                    listener: (context, state) => _clearSelection(),
                  ),
                ],
                child: AdminLayout(
                  title: 'Inventario de Productos',
                  actions:
                      isMobile
                          ? [
                            IconButton(
                              icon: const Icon(Icons.file_download_outlined),
                              tooltip: 'Exportar catálogo (Excel / PDF / CSV)',
                              onPressed:
                                  () => _handleExport(cubit, currencySymbol),
                            ),
                            if (canCreate || canEdit)
                              IconButton(
                                icon: const Icon(Icons.upload_file_rounded),
                                tooltip: 'Importar Lote (Excel / CSV)',
                                onPressed:
                                    () => context.go('/products/bulk-import'),
                              ),
                          ]
                          : null,
                  floatingActionButton:
                      isMobile && canCreate
                          ? ValueListenableBuilder<bool>(
                            valueListenable: _isFabExtended,
                            builder: (context, extended, child) {
                              return ProductsMobileFab(
                                extended: extended,
                                onPressed:
                                    () => context.go('/products/product-form'),
                              );
                            },
                          )
                          : null,
                  body: Stack(
                    children: [
                      Container(
                        color: AppColors.bg(context),
                        child: RefreshIndicator(
                          color: Theme.of(context).colorScheme.primary,
                          onRefresh:
                              () async =>
                                  cubit.refreshProducts(forceRefresh: true),
                          child: CustomScrollView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverToBoxAdapter(
                                child: AdminPageHeader(
                                  title: 'Catálogo de Productos',
                                  subtitle:
                                      'Administra precios, márgenes brutos, inventario en tiempo real y visibilidad multicanal.',
                                  isDesktop: !isMobile,
                                  actions: [
                                    if (canCreate || canEdit)
                                      AdminHeaderButton.outlined(
                                        label: 'Importar',
                                        icon: Icons.upload_file_rounded,
                                        tooltip: 'Importar lote de productos',
                                        onPressed:
                                            () => context.go(
                                              '/products/bulk-import',
                                            ),
                                      ),
                                    AdminHeaderButton.outlined(
                                      label: 'Exportar',
                                      icon: Icons.file_download_outlined,
                                      iconColor: AppColors.successText(context),
                                      tooltip:
                                          'Exportar catálogo en Excel, PDF o CSV',
                                      onPressed:
                                          () => _handleExport(
                                            cubit,
                                            currencySymbol,
                                          ),
                                    ),
                                    if (canCreate)
                                      AdminHeaderButton.primary(
                                        label: 'Nuevo Producto',
                                        icon: Icons.add_rounded,
                                        tooltip: 'Registrar nuevo producto',
                                        shortcutHint: 'N',
                                        onPressed:
                                            () => context.go(
                                              '/products/product-form',
                                            ),
                                      ),
                                  ],
                                ),
                              ),

                              // Banner discreto SWR cuando falla la revalidación con caché visible
                              BlocSelector<
                                AdminCatalogCubit,
                                AdminCatalogState,
                                ({
                                  String? error,
                                  bool isNetwork,
                                  bool hasProducts,
                                })
                              >(
                                selector:
                                    (s) => (
                                      error: s.errorMessage,
                                      isNetwork: s.isNetworkError,
                                      hasProducts: s.products.isNotEmpty,
                                    ),
                                builder: (context, info) {
                                  if (info.error == null || !info.hasProducts) {
                                    return const SliverToBoxAdapter(
                                      child: SizedBox.shrink(),
                                    );
                                  }
                                  return SliverToBoxAdapter(
                                    child: ProductsOfflineBanner(
                                      message: info.error!,
                                      isNetworkError: info.isNetwork,
                                      onRetry:
                                          () => cubit.refreshProducts(
                                            forceRefresh: true,
                                          ),
                                    ),
                                  );
                                },
                              ),

                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    0,
                                  ),
                                  child: ProductsMetricsBar(
                                    isMobile: isMobile,
                                    isTablet: isTablet,
                                  ),
                                ),
                              ),

                              SliverToBoxAdapter(
                                child: ProductsToolbarWrapper(
                                  isDesktop: !isMobile && !isTablet,
                                  isTablet: isTablet,
                                  searchController: _searchCtrl,
                                  searchFocusNode: _searchFocusNode,
                                  isTableView: _isTableView,
                                  onToggleTableView:
                                      (val) =>
                                          setState(() => _isTableView = val),
                                  onRefresh:
                                      () => cubit.refreshProducts(
                                        forceRefresh: true,
                                      ),
                                ),
                              ),

                              BlocBuilder<AdminCatalogCubit, AdminCatalogState>(
                                buildWhen:
                                    (prev, current) =>
                                        prev.catalogState !=
                                            current.catalogState ||
                                        prev.isRevalidating !=
                                            current.isRevalidating ||
                                        prev.products != current.products ||
                                        prev.sortOption != current.sortOption ||
                                        prev.currentPage !=
                                            current.currentPage ||
                                        prev.totalPages != current.totalPages ||
                                        prev.totalCount != current.totalCount ||
                                        prev.errorMessage !=
                                            current.errorMessage ||
                                        prev.matchedIngredients !=
                                            current.matchedIngredients,
                                builder: (context, state) {
                                  return _buildSliverBody(
                                    state,
                                    cubit,
                                    isMobile: isMobile,
                                    isTablet: isTablet,
                                    currencySymbol: currencySymbol,
                                    canViewCosts: canViewCosts,
                                    canEdit: canEdit,
                                    canDelete: canDelete,
                                  );
                                },
                              ),

                              BlocBuilder<AdminCatalogCubit, AdminCatalogState>(
                                buildWhen:
                                    (prev, current) =>
                                        prev.currentPage !=
                                            current.currentPage ||
                                        prev.totalPages != current.totalPages ||
                                        prev.totalCount != current.totalCount ||
                                        prev.itemsPerPage !=
                                            current.itemsPerPage ||
                                        prev.products.isEmpty !=
                                            current.products.isEmpty,
                                builder: (context, state) {
                                  if (isMobile || (isTablet && _isTableView)) {
                                    return _buildPaginationSliver(
                                      state,
                                      cubit,
                                      context,
                                      hasFab: isMobile && canCreate,
                                    );
                                  }
                                  return const SliverToBoxAdapter(
                                    child: SizedBox(height: 28),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      BlocSelector<
                        AdminCatalogCubit,
                        AdminCatalogState,
                        ViewState
                      >(
                        selector: (state) => state.actionState,
                        builder: (context, actionState) {
                          if (actionState == ViewState.loading) {
                            return Positioned.fill(
                              child: Container(
                                color: (isDark ? Colors.black : Colors.white)
                                    .withValues(alpha: 0.45),
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
