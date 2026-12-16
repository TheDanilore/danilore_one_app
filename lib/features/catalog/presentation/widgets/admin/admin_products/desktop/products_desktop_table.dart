import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_badges.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/desktop/products_desktop_cells.dart';

/// Data-Grid Pro de escritorio/tablet para productos con soporte nativo para
/// vista de tabla densa y vista de tarjetas multi-columna (`forceCardLayout`),
/// ordenamiento servidor consistente, acciones masivas atómicas (1 RPC) y RBAC.
class ProductsDesktopTable extends StatelessWidget {
  final List<ProductEntity> products;
  final Set<String> selectedProductIds;
  final Map<String, String> matchedIngredients;
  final String currencySymbol;
  final bool forceCardLayout;
  final CatalogSortOption currentSortOption;
  final ValueChanged<CatalogSortOption>? onSortChanged;
  final bool canViewCosts;
  final bool canEdit;
  final bool canDelete;
  final void Function(String productId, bool selected) onProductSelected;
  final void Function(bool selectAll) onSelectAllPage;
  final void Function(List<String> productIds, bool isActive)? onBulkSetActive;
  final void Function(ProductEntity product) onRowTap;
  final void Function(ProductEntity product) onToggleActive;
  final void Function(ProductEntity product) onEdit;
  final void Function(ProductEntity product) onDelete;
  final void Function(ProductEntity product)? onShowQr;
  final AdminTablePaginationConfig? paginationConfig;
  final bool isLoading;

  const ProductsDesktopTable({
    super.key,
    required this.products,
    required this.selectedProductIds,
    required this.matchedIngredients,
    this.currencySymbol = 'S/',
    this.forceCardLayout = false,
    this.currentSortOption = CatalogSortOption.recent,
    this.onSortChanged,
    this.canViewCosts = true,
    this.canEdit = true,
    this.canDelete = true,
    required this.onProductSelected,
    required this.onSelectAllPage,
    this.onBulkSetActive,
    required this.onRowTap,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
    this.onShowQr,
    this.paginationConfig,
    this.isLoading = false,
  });

  ({String? columnId, bool isAscending}) _resolveSortIndicator() {
    return switch (currentSortOption) {
      CatalogSortOption.nameAsc => (columnId: 'product', isAscending: true),
      CatalogSortOption.nameDesc => (columnId: 'product', isAscending: false),
      CatalogSortOption.costAsc => (columnId: 'cost', isAscending: true),
      CatalogSortOption.costDesc => (columnId: 'cost', isAscending: false),
      CatalogSortOption.priceAsc => (columnId: 'price', isAscending: true),
      CatalogSortOption.priceDesc => (columnId: 'price', isAscending: false),
      CatalogSortOption.highStock => (columnId: 'stock', isAscending: false),
      CatalogSortOption.lowStock => (columnId: 'stock', isAscending: true),
      CatalogSortOption.statusAsc => (columnId: 'status', isAscending: true),
      CatalogSortOption.statusDesc => (columnId: 'status', isAscending: false),
      CatalogSortOption.recent => (columnId: null, isAscending: false),
    };
  }

  void _handleColumnSort(String columnId, bool isAscending) {
    final callback = onSortChanged;
    if (callback == null) return;

    final nextOption = switch (columnId) {
      'product' =>
        isAscending ? CatalogSortOption.nameAsc : CatalogSortOption.nameDesc,
      'cost' =>
        isAscending ? CatalogSortOption.costAsc : CatalogSortOption.costDesc,
      'price' =>
        isAscending ? CatalogSortOption.priceAsc : CatalogSortOption.priceDesc,
      'stock' =>
        isAscending ? CatalogSortOption.lowStock : CatalogSortOption.highStock,
      'status' =>
        isAscending
            ? CatalogSortOption.statusAsc
            : CatalogSortOption.statusDesc,
      _ => CatalogSortOption.recent,
    };
    callback(nextOption);
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.show(
      context,
      message: '$label copiado al portapapeles',
      type: SnackbarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sortInfo = _resolveSortIndicator();

    return AdminProTable<ProductEntity>(
      items: products,
      itemId: (p) => p.id,
      selectedIds: selectedProductIds,
      onSelectionChanged: (ids) {
        final newIds = ids.cast<String>();
        final pageIds = products.map((p) => p.id).toSet();
        if (pageIds.isNotEmpty && pageIds.every(newIds.contains)) {
          onSelectAllPage(true);
          return;
        }
        if (pageIds.isNotEmpty && !pageIds.any(newIds.contains)) {
          onSelectAllPage(false);
          return;
        }
        for (final p in products) {
          final wasSelected = selectedProductIds.contains(p.id);
          final isSelected = newIds.contains(p.id);
          if (wasSelected != isSelected) {
            onProductSelected(p.id, isSelected);
          }
        }
      },
      sortColumnId: sortInfo.columnId,
      isSortAscending: sortInfo.isAscending,
      onSort: onSortChanged != null ? _handleColumnSort : null,
      minTableWidth: canViewCosts ? 1160.0 : 1040.0,
      forceCardLayout: forceCardLayout,
      cardMinWidth: 340.0,
      margin: EdgeInsets.zero,
      paginationConfig: paginationConfig,
      isLoading: isLoading,
      onRowTap: onRowTap,
      exportConfig: const AdminTableExportConfig<ProductEntity>(
        title: 'Catálogo de Productos',
        fileNamePrefix: 'productos_catalogo',
        sheetName: 'Productos',
      ),
      bulkActions: [
        AdminBulkAction<ProductEntity>(
          label: 'Copiar Nombres',
          icon: Icons.copy_rounded,
          onPressed: (selected) {
            final names = selected.map((p) => p.name).join('\n');
            _copyToClipboard(context, names, '${selected.length} productos');
          },
        ),
        if (canEdit && onBulkSetActive != null) ...[
          AdminBulkAction<ProductEntity>(
            label: 'Activar',
            icon: Icons.play_circle_outline_rounded,
            onPressed: (selected) {
              final idsToActivate =
                  selected.where((p) => !p.isActive).map((p) => p.id).toList();
              if (idsToActivate.isNotEmpty) {
                onBulkSetActive!(idsToActivate, true);
              }
            },
          ),
          AdminBulkAction<ProductEntity>(
            label: 'Desactivar',
            icon: Icons.pause_circle_outline_rounded,
            onPressed: (selected) {
              final idsToDeactivate =
                  selected.where((p) => p.isActive).map((p) => p.id).toList();
              if (idsToDeactivate.isNotEmpty) {
                onBulkSetActive!(idsToDeactivate, false);
              }
            },
          ),
        ],
      ],
      columns: [
        // 1. Producto
        AdminTableColumn<ProductEntity>(
          id: 'product',
          label: 'PRODUCTO',
          flex: 4,
          isSortable: true,
          exportValue: (p) => p.name,
          cellBuilder:
              (context, product) => ProductNameCell(
                product: product,
                activeIngredient: matchedIngredients[product.id],
              ),
        ),

        // 2. Categoría
        AdminTableColumn<ProductEntity>(
          id: 'category',
          label: 'CATEGORÍA',
          flex: 2,
          isSortable: false,
          exportValue: (p) => p.categoryName ?? 'Sin categoría',
          cellBuilder:
              (context, product) => Text(
                product.categoryName ?? 'Sin categoría',
                style: TextStyle(
                  fontSize: 12.5,
                  color:
                      isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        ),

        // 3. Tipo
        AdminTableColumn<ProductEntity>(
          id: 'type',
          label: 'TIPO',
          fixedWidth: 120,
          exportValue: (p) => p.productType,
          cellBuilder:
              (context, product) => ProductTypeBadge(type: product.productType),
        ),

        // 4. Precio Compra (protegido por products.costs_view)
        if (canViewCosts)
          AdminTableColumn<ProductEntity>(
            id: 'cost',
            label: 'P. COMPRA',
            fixedWidth: 122,
            isSortable: true,
            exportValue:
                (p) =>
                    CatalogFormatters.formatCostPrice(
                      p,
                      symbol: currencySymbol,
                    ) ??
                    '-',
            cellBuilder: (context, product) {
              final range = CatalogFormatters.costRange(product);
              final costLabel = CatalogFormatters.formatCostPrice(
                product,
                symbol: currencySymbol,
              );
              if (range == null || costLabel == null) {
                return Text(
                  '—',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        isDark ? AppColors.darkTextMuted : AppColors.textMuted,
                  ),
                );
              }
              return Text(
                costLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color:
                      range.min <= 0
                          ? AppColors.warningDark
                          : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              );
            },
          ),

        // 5. Precio Venta
        AdminTableColumn<ProductEntity>(
          id: 'price',
          label: 'PRECIO VENTA',
          fixedWidth: 128,
          isSortable: true,
          exportValue:
              (p) =>
                  CatalogFormatters.formatSalePrice(
                    p,
                    symbol: currencySymbol,
                  ) ??
                  '-',
          cellBuilder: (context, product) {
            final label = CatalogFormatters.formatSalePrice(
              product,
              symbol: currencySymbol,
            );
            if (label == null) {
              return Text(
                '—',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
                ),
              );
            }
            final isMulti = product.productVariants.length > 1;
            return Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isMulti ? 12.5 : 13,
                fontWeight: isMulti ? FontWeight.w700 : FontWeight.w800,
                color:
                    isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            );
          },
        ),

        // 6. Stock Total
        AdminTableColumn<ProductEntity>(
          id: 'stock',
          label: 'STOCK TOTAL',
          fixedWidth: 158,
          isSortable: true,
          exportValue: (p) => '${p.totalStock}',
          cellBuilder:
              (context, product) =>
                  ProductStockBadge(stock: product.totalStock),
        ),

        // 7. Estado
        AdminTableColumn<ProductEntity>(
          id: 'status',
          label: 'ESTADO',
          fixedWidth: 124,
          isSortable: true,
          exportValue: (p) => p.isActive ? 'Activo' : 'Inactivo',
          cellBuilder:
              (context, product) => ProductStatusPill(
                isActive: product.isActive,
                onTap: canEdit ? () => onToggleActive(product) : null,
              ),
        ),

        // 8. Acciones (136px > 3×32px + 4px = 100px -> 0 overflow)
        AdminTableColumn<ProductEntity>(
          id: 'actions',
          label: 'ACCIONES',
          fixedWidth: 136,
          cellBuilder:
              (context, product) => ProductRowActionsCell(
                product: product,
                canEdit: canEdit,
                canDelete: canDelete,
                onView: () => onRowTap(product),
                onEdit: () => onEdit(product),
                onToggleActive: () => onToggleActive(product),
                onDelete: () => onDelete(product),
                onShowQr: onShowQr != null ? () => onShowQr!(product) : null,
              ),
        ),
      ],
      mobileCardBuilder:
          (context, product, isSelected, onSelect) => ProductDesktopGridCard(
            product: product,
            activeIngredient: matchedIngredients[product.id],
            currencySymbol: currencySymbol,
            isSelected: isSelected,
            onSelect: onSelect,
            canViewCosts: canViewCosts,
            canEdit: canEdit,
            canDelete: canDelete,
            onTap: () => onRowTap(product),
            onEdit: () => onEdit(product),
            onToggleActive: () => onToggleActive(product),
            onDelete: () => onDelete(product),
            onShowQr: onShowQr != null ? () => onShowQr!(product) : null,
          ),
    );
  }
}
