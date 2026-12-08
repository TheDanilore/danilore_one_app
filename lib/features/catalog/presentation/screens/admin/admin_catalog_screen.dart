import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_dialogs.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_fab_buttons.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_keyboard_handler.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_main_viewport.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_side_inspector.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_add_to_cart_sheet.dart';

/// Modos de visualización del catálogo de productos.
enum CatalogViewMode { grid, table }

class AdminCatalogScreen extends StatefulWidget {
  final Widget? floatingActionButton;
  final void Function(ProductEntity product)? onAddToCart;
  final void Function(ProductEntity product)? onProductTap;
  final VoidCallback? onProfileAvatarTap;

  const AdminCatalogScreen({
    super.key,
    this.floatingActionButton,
    this.onAddToCart,
    this.onProductTap,
    this.onProfileAvatarTap,
  });

  @override
  State<AdminCatalogScreen> createState() => _AdminCatalogScreenState();
}

class _AdminCatalogScreenState extends State<AdminCatalogScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final ValueNotifier<CatalogViewMode> _viewModeNotifier = ValueNotifier(
    CatalogViewMode.grid,
  );
  final ValueNotifier<String?> _selectedProductIdNotifier = ValueNotifier(null);

  static const List<PopupMenuEntry<String>> _menuItems = [
    PopupMenuItem(
      value: 'export',
      child: Row(
        children: [
          Icon(Icons.file_download_outlined, size: 18),
          SizedBox(width: 10),
          Text('Exportar Catálogo'),
        ],
      ),
    ),
    PopupMenuItem(
      value: 'sync',
      child: Row(
        children: [
          Icon(Icons.sync_rounded, size: 18),
          SizedBox(width: 10),
          Text('Forzar Sincronización'),
        ],
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catalogCubit = context.read<AdminCatalogCubit>();
      _searchCtrl.text = catalogCubit.state.searchTerm;
      if (catalogCubit.state.products.isEmpty) {
        catalogCubit.loadInitialData();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _viewModeNotifier.dispose();
    _selectedProductIdNotifier.dispose();
    super.dispose();
  }

  void _navigateToProductForm({ProductEntity? product}) {
    final uri =
        product != null
            ? '/products/product-form/${product.id}'
            : '/products/product-form';

    context.go(uri, extra: product != null ? {'productToEdit': product} : null);
  }

  void _navigateToProductDetail(ProductEntity product) {
    context.push('/product/${product.id}', extra: product);
  }

  void _handleProductInteraction({
    required BuildContext context,
    required ProductEntity product,
    required bool isMobile,
    required bool isTablet,
    required AdminCatalogCubit cubit,
    required String currencySymbol,
    required bool canEdit,
  }) {
    if (widget.onProductTap != null) {
      widget.onProductTap!(product);
      return;
    }

    if (isMobile) {
      CatalogSideInspector.showAsBottomSheet(
        context,
        product: product,
        currencySymbol: currencySymbol,
        canEdit: canEdit,
        onEdit: () => _navigateToProductForm(product: product),
        onViewDetail: () => _navigateToProductDetail(product),
        onToggleActive: (live) => _toggleProductActive(live, cubit),
      );
    } else if (isTablet) {
      CatalogSideInspector.showAsDialog(
        context,
        product: product,
        currencySymbol: currencySymbol,
        canEdit: canEdit,
        onEdit: () => _navigateToProductForm(product: product),
        onViewDetail: () => _navigateToProductDetail(product),
        onToggleActive: (live) => _toggleProductActive(live, cubit),
      );
    } else {
      _selectedProductIdNotifier.value =
          (_selectedProductIdNotifier.value == product.id) ? null : product.id;
    }
  }

  Future<void> _toggleProductActive(
    ProductEntity product,
    AdminCatalogCubit cubit,
  ) async {
    final willActivate = !product.isActive;
    final success = await cubit.toggleProductActive(product);

    if (success && mounted) {
      AppSnackbar.show(
        context,
        message:
            willActivate
                ? '${product.name} ha sido activado'
                : '${product.name} ha sido pausado',
        type: willActivate ? SnackbarType.success : SnackbarType.info,
      );
    }
  }

  Future<void> _bulkToggleProductsActive(
    List<ProductEntity> products,
    bool isActive,
    AdminCatalogCubit cubit,
  ) async {
    final ids = products.map((p) => p.id).toList();
    if (ids.isEmpty) return;

    final updatedCount = await cubit.bulkSetProductsActive(ids, isActive);
    if (updatedCount > 0 && mounted) {
      AppSnackbar.show(
        context,
        message:
            isActive
                ? '$updatedCount producto(s) activado(s) correctamente.'
                : '$updatedCount producto(s) pausado(s) correctamente.',
        type: isActive ? SnackbarType.success : SnackbarType.info,
      );
    }
  }

  Future<void> _handleMenuSelection(
    String value,
    AdminCatalogCubit cubit,
    BuildContext ctx,
    String currencySymbol,
  ) async {
    switch (value) {
      case 'export':
        await _exportCatalog(ctx, cubit, currencySymbol);
        break;
      case 'sync':
        await cubit.forceSync();
        if (ctx.mounted) {
          AppSnackbar.show(
            ctx,
            message: 'Sincronización completada exitosamente.',
            type: SnackbarType.success,
          );
        }
        break;
    }
  }

  Future<void> _exportCatalog(
    BuildContext context,
    AdminCatalogCubit cubit,
    String currencySymbol,
  ) async {
    final state = cubit.state;
    final max50Products = state.products.take(50).toList();

    final options = await CatalogDialogs.showExportOptionsDialog(
      context,
      max50Products,
      state.products.length,
    );

    if (!context.mounted || options == null) return;

    final formatLabel = switch (options.format) {
      CatalogExportFormat.excel => 'Excel (.xlsx)',
      CatalogExportFormat.pdf => 'PDF',
      CatalogExportFormat.csv => 'CSV',
    };

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text('Generando $formatLabel...', textAlign: TextAlign.center),
              ],
            ),
          ),
    );

    try {
      await cubit.exportCatalog(
        format: options.format,
        optionsMode: options.mode,
        selectedIds: options.selectedIds.toList(),
        currencySymbol: currencySymbol,
      );
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  CatalogKeyboardHandler _buildKeyboardHandler(
    BuildContext context,
    AdminCatalogCubit cubit, {
    required bool canCreate,
    required bool canPos,
  }) {
    return CatalogKeyboardHandler(
      searchFocusNode: _searchFocusNode,
      searchController: _searchCtrl,
      onFocusSearch: () {
        _searchFocusNode.requestFocus();
        _searchCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _searchCtrl.text.length,
        );
      },
      onBarcodeScanned: (code) => cubit.submitSearch(code, force: true),
      onDismissInspector: () {
        if (_selectedProductIdNotifier.value != null) {
          _selectedProductIdNotifier.value = null;
          return true;
        }
        return false;
      },
      onNavigatePos: () {
        if (canPos) context.go('/pos');
      },
      onNewProduct: canCreate ? () => _navigateToProductForm() : null,
      onForceRefresh: () {
        cubit.refreshProducts(forceRefresh: true);
        AppSnackbar.show(
          context,
          message: 'Sincronizando catálogo...',
          type: SnackbarType.info,
        );
      },
      onToggleViewMode: () {
        _viewModeNotifier.value =
            _viewModeNotifier.value == CatalogViewMode.grid
                ? CatalogViewMode.table
                : CatalogViewMode.grid;
      },
      onToggleIngredientSearch: () {
        cubit.toggleSearchByIngredient(!cubit.state.searchByIngredient);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cubit = context.read<AdminCatalogCubit>();

    return BlocSelector<
      AuthCubit,
      AuthState,
      ({bool canCreate, bool canEdit, bool canPos})
    >(
      selector: (authState) {
        final user = authState.currentUser;
        return (
          canCreate: user?.hasPermission(AppPermissions.productsCreate) ?? true,
          canEdit: user?.hasPermission(AppPermissions.productsEdit) ?? true,
          canPos: user?.canAccessPos ?? false,
        );
      },
      builder: (context, perms) {
        return BlocSelector<AppConfigCubit, AppConfigState, String>(
          selector: (cfg) => cfg.currencySymbol,
          builder: (context, currencySymbol) {
            final keyboardHandler = _buildKeyboardHandler(
              context,
              cubit,
              canCreate: perms.canCreate,
              canPos: perms.canPos,
            );

            return LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final isMobile = screenWidth < 650;
                final isTablet = screenWidth >= 650 && screenWidth < 1100;
                final isDesktop = screenWidth >= 1100;

                final bodyContent = BlocListener<
                  AdminCatalogCubit,
                  AdminCatalogState
                >(
                  listenWhen:
                      (prev, current) =>
                          prev.searchTerm != current.searchTerm ||
                          (current.actionState == ViewState.error &&
                              prev.actionState != current.actionState) ||
                          (current.errorMessage != null &&
                              prev.errorMessage != current.errorMessage &&
                              current.products.isNotEmpty),
                  listener: (context, state) {
                    if (_searchCtrl.text != state.searchTerm) {
                      _searchCtrl.text = state.searchTerm;
                    }
                    if (state.errorMessage != null &&
                        state.errorMessage!.isNotEmpty &&
                        state.products.isNotEmpty) {
                      AppSnackbar.show(
                        context,
                        message: state.errorMessage!,
                        type: SnackbarType.error,
                      );
                    }
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: ValueListenableBuilder<CatalogViewMode>(
                          valueListenable: _viewModeNotifier,
                          builder: (context, viewMode, _) {
                            return CatalogMainViewport(
                              cubit: cubit,
                              searchController: _searchCtrl,
                              searchFocusNode: _searchFocusNode,
                              isTableView: viewMode == CatalogViewMode.table,
                              isDark: isDark,
                              isMobile: isMobile,
                              isTablet: isTablet,
                              currencySymbol: currencySymbol,
                              canCreate: perms.canCreate,
                              canEdit: perms.canEdit,
                              selectedProductIdNotifier:
                                  _selectedProductIdNotifier,
                              onToggleTableView:
                                  (isTable) =>
                                      _viewModeNotifier.value =
                                          isTable
                                              ? CatalogViewMode.table
                                              : CatalogViewMode.grid,
                              onExport:
                                  () => _exportCatalog(
                                    context,
                                    cubit,
                                    currencySymbol,
                                  ),
                              onAddProduct:
                                  perms.canCreate
                                      ? () => _navigateToProductForm()
                                      : null,
                              onEditProduct:
                                  (p) => _navigateToProductForm(product: p),
                              onToggleActive:
                                  (p) => _toggleProductActive(p, cubit),
                              onBulkToggleActive:
                                  (products, isActive) =>
                                      _bulkToggleProductsActive(
                                        products,
                                        isActive,
                                        cubit,
                                      ),
                              onSale:
                                  widget.onAddToCart ??
                                  (p) => PosAddToCartSheet.show(context, p),
                              onProductSelected:
                                  (p) => _handleProductInteraction(
                                    context: context,
                                    product: p,
                                    isMobile: isMobile,
                                    isTablet: isTablet,
                                    cubit: cubit,
                                    currencySymbol: currencySymbol,
                                    canEdit: perms.canEdit,
                                  ),
                            );
                          },
                        ),
                      ),
                      // ── Master-Detail aislado en Desktop (>= 1100dp) ──
                      if (isDesktop)
                        ValueListenableBuilder<String?>(
                          valueListenable: _selectedProductIdNotifier,
                          builder: (context, selectedId, _) {
                            if (selectedId == null) {
                              return const SizedBox.shrink();
                            }
                            return BlocSelector<
                              AdminCatalogCubit,
                              AdminCatalogState,
                              ProductEntity?
                            >(
                              selector: (state) {
                                for (final p in state.products) {
                                  if (p.id == selectedId) return p;
                                }
                                return null;
                              },
                              builder: (context, product) {
                                if (product == null) {
                                  return const SizedBox.shrink();
                                }
                                return CatalogSideInspector(
                                  product: product,
                                  currencySymbol: currencySymbol,
                                  canEdit: perms.canEdit,
                                  onClose:
                                      () =>
                                          _selectedProductIdNotifier.value =
                                              null,
                                  onEdit:
                                      () => _navigateToProductForm(
                                        product: product,
                                      ),
                                  onViewDetail:
                                      () => _navigateToProductDetail(product),
                                  onToggleActive:
                                      () =>
                                          _toggleProductActive(product, cubit),
                                );
                              },
                            );
                          },
                        ),
                    ],
                  ),
                );

                final effectiveBody =
                    (isDesktop || isTablet)
                        ? ColoredBox(
                          color:
                              isDark
                                  ? AppColors.darkBackground
                                  : AppColors.background,
                          child: bodyContent,
                        )
                        : bodyContent;

                final Widget? effectiveFab =
                    isMobile
                        ? CatalogMobileActionDock(
                          onAddProduct:
                              perms.canCreate
                                  ? () => _navigateToProductForm()
                                  : null,
                          customCartFab: widget.floatingActionButton,
                        )
                        : null;

                return AdminLayout(
                  title: 'Catálogo',
                  showSettingsButton: true,
                  settingsActions: _menuItems,
                  onSettingsSelected:
                      (value) => _handleMenuSelection(
                        value,
                        cubit,
                        context,
                        currencySymbol,
                      ),
                  showAppBar: true,
                  body: Focus(
                    autofocus: true,
                    onKeyEvent: keyboardHandler.handleKeyEvent,
                    child: effectiveBody,
                  ),
                  floatingActionButton: effectiveFab,
                );
              },
            );
          },
        );
      },
    );
  }
}
