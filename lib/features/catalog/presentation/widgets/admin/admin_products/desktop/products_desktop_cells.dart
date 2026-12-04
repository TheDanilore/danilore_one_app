import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_avatar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_badges.dart';

/// Celda compuesta de producto (Avatar + Nombre + Variantes + Marca + SKU/Barcode).
class ProductNameCell extends StatelessWidget {
  final ProductEntity product;
  final String? activeIngredient;

  const ProductNameCell({
    super.key,
    required this.product,
    this.activeIngredient,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final variantCount = product.productVariants.length;
    final defaultVariant = product.defaultVariant;
    final skuText = defaultVariant?.sku?.trim();
    final barcodeText = defaultVariant?.barcode?.trim();
    final hasCodes =
        (skuText != null && skuText.isNotEmpty) ||
        (barcodeText != null && barcodeText.isNotEmpty);

    return Row(
      children: [
        ProductAvatar(product: product, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color:
                      isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                ),
              ),
              if (activeIngredient != null && activeIngredient!.isNotEmpty)
                Text(
                  '⚗️ $activeIngredient',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (variantCount > 1 ||
                  (product.brandName != null &&
                      product.brandName!.isNotEmpty) ||
                  hasCodes)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (variantCount > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(
                              alpha: isDark ? 0.2 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.style_outlined,
                                size: 10,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$variantCount var.',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (product.brandName != null &&
                          product.brandName!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isDark
                                    ? AppColors.darkBrandChipBg.withValues(
                                      alpha: 0.35,
                                    )
                                    : AppColors.brandChipBgLight,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color:
                                  isDark
                                      ? AppColors.darkPrimaryHover.withValues(
                                        alpha: 0.4,
                                      )
                                      : AppColors.brandChipBorderLight,
                            ),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              product.brandName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color:
                                    isDark
                                        ? AppColors.darkBrandChipText
                                        : AppColors.brandChipTextLight,
                              ),
                            ),
                          ),
                        ),
                      if (skuText != null && skuText.isNotEmpty)
                        Text(
                          'SKU: $skuText',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontFamily: 'monospace',
                            fontFeatures: AppColors.tabularFigures,
                            color: AppColors.txtMutedAccessible(context),
                          ),
                        ),
                      if (barcodeText != null && barcodeText.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.barcode_reader,
                              size: 11,
                              color: AppColors.tealText(context),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              barcodeText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontFamily: 'monospace',
                                fontFeatures: AppColors.tabularFigures,
                                color: AppColors.tealText(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Celda de acciones compacta (máx. 3 botones de 32×32 px dentro de 136 px = 0 overflow)
/// con guardas RBAC para edición y eliminación.
class ProductRowActionsCell extends StatelessWidget {
  final ProductEntity product;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;
  final VoidCallback? onShowQr;

  const ProductRowActionsCell({
    super.key,
    required this.product,
    required this.canEdit,
    required this.canDelete,
    required this.onView,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
    this.onShowQr,
  });

  static const _compactConstraints = BoxConstraints.tightFor(
    width: 32,
    height: 32,
  );

  @override
  Widget build(BuildContext context) {
    final iconColor = AppColors.txtSecondary(context);
    final hasMenuItems = onShowQr != null || canEdit || canDelete;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HoverShortcutTooltip(
          message: 'Vista Rápida',
          fallbackToTooltip: true,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: IconButton(
              icon: Icon(Icons.visibility_outlined, size: 16, color: iconColor),
              padding: EdgeInsets.zero,
              constraints: _compactConstraints,
              visualDensity: VisualDensity.compact,
              splashRadius: 16,
              onPressed: onView,
            ),
          ),
        ),
        if (canEdit) ...[
          const SizedBox(width: 2),
          HoverShortcutTooltip(
            message: 'Editar Producto',
            fallbackToTooltip: true,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: IconButton(
                icon: Icon(Icons.edit_outlined, size: 16, color: iconColor),
                padding: EdgeInsets.zero,
                constraints: _compactConstraints,
                visualDensity: VisualDensity.compact,
                splashRadius: 16,
                onPressed: onEdit,
              ),
            ),
          ),
        ],
        if (hasMenuItems) ...[
          const SizedBox(width: 2),
          SizedBox(
            width: 32,
            height: 32,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 18,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: AppColors.txtSecondary(context),
                ),
                tooltip: 'Más acciones',
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onSelected: (val) {
                  if (val == 'qr') {
                    onShowQr?.call();
                  } else if (val == 'toggle') {
                    onToggleActive();
                  } else if (val == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder:
                    (ctx) => [
                      if (onShowQr != null)
                        const PopupMenuItem(
                          value: 'qr',
                          child: Row(
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Ver Código QR',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      if (onShowQr != null && (canEdit || canDelete))
                        const PopupMenuDivider(height: 1),
                      if (canEdit)
                        PopupMenuItem(
                          value: 'toggle',
                          child: Row(
                            children: [
                              Icon(
                                product.isActive
                                    ? Icons.pause_circle_outline_rounded
                                    : Icons.play_circle_outline_rounded,
                                size: 16,
                                color:
                                    product.isActive
                                        ? AppColors.warningDark
                                        : AppColors.successDark,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                product.isActive
                                    ? 'Desactivar producto'
                                    : 'Activar producto',
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      if (canEdit && canDelete)
                        const PopupMenuDivider(height: 1),
                      if (canDelete)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                                color: AppColors.error,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Eliminar producto',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tarjeta responsiva para el modo Grid (2–3 columnas) en Desktop/Tablet
/// gestionado por `AdminProTable(forceCardLayout: true)`.
class ProductDesktopGridCard extends StatelessWidget {
  final ProductEntity product;
  final String? activeIngredient;
  final String currencySymbol;
  final bool isSelected;
  final ValueChanged<bool> onSelect;
  final bool canViewCosts;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;
  final VoidCallback? onShowQr;

  const ProductDesktopGridCard({
    super.key,
    required this.product,
    this.activeIngredient,
    required this.currencySymbol,
    required this.isSelected,
    required this.onSelect,
    required this.canViewCosts,
    required this.canEdit,
    required this.canDelete,
    required this.onTap,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
    this.onShowQr,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final priceText = CatalogFormatters.formatSalePrice(
      product,
      symbol: currencySymbol,
    );
    final costText =
        canViewCosts
            ? CatalogFormatters.formatCostPrice(product, symbol: currencySymbol)
            : null;
    final variantCount = product.productVariants.length;

    return AdaptiveSurfaceCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      borderRadius: AppColors.radius,
      isSelected: isSelected,
      hoverBorderColor: AppColors.brandPrimary(context).withValues(alpha: 0.4),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isSelected,
                  activeColor: AppColors.brandPrimary(context),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (val) => onSelect(val ?? false),
                ),
              ),
              const SizedBox(width: 8),
              ProductAvatar(product: product, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          product.categoryName ?? 'Sin categoría',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.txtSecondary(context),
                          ),
                        ),
                        if (product.brandName != null &&
                            product.brandName!.isNotEmpty)
                          Text(
                            '• ${product.brandName!}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDark
                                      ? AppColors.darkBrandChipText
                                      : AppColors.brandChipTextLight,
                            ),
                          ),
                        if (variantCount > 1)
                          Text(
                            '• $variantCount var.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandPrimary(context),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              ProductStatusPill(
                isActive: product.isActive,
                isDense: true,
                onTap: canEdit ? onToggleActive : null,
              ),
            ],
          ),
          if (activeIngredient != null && activeIngredient!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '⚗️ $activeIngredient',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ProductStockBadge(stock: product.totalStock),
              ProductTypeBadge(type: product.productType),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      priceText ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.txtPrimary(context),
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                    if (costText != null)
                      Text(
                        'Costo: $costText',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.txtMutedAccessible(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              ProductRowActionsCell(
                product: product,
                canEdit: canEdit,
                canDelete: canDelete,
                onView: onTap,
                onEdit: onEdit,
                onToggleActive: onToggleActive,
                onDelete: onDelete,
                onShowQr: onShowQr,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
