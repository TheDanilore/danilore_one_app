import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_avatar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_badges.dart';

/// Tarjeta individual de producto móvil estilo Apple HIG / iOS Card-Based.
/// Optimizada con targets táctiles >= 44×44pt, feedback háptico, figuras tabulares
/// y jerarquía compacta sin espacios muertos.
class ProductsMobileCardItem extends StatelessWidget {
  final ProductEntity product;
  final String? activeIngredient;
  final String currencySymbol;
  final bool canEdit;
  final bool canDelete;
  final void Function(ProductEntity product) onTapProduct;
  final void Function(ProductEntity product) onToggleActive;
  final void Function(ProductEntity product) onEdit;
  final void Function(ProductEntity product) onDelete;
  final void Function(ProductEntity product) onOpenFullDetail;

  const ProductsMobileCardItem({
    super.key,
    required this.product,
    this.activeIngredient,
    this.currencySymbol = 'S/',
    this.canEdit = true,
    this.canDelete = true,
    required this.onTapProduct,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenFullDetail,
  });

  bool get _isTouchPlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  void _triggerLightHaptic() {
    if (_isTouchPlatform) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final variantCount = product.productVariants.length;
    final priceText = CatalogFormatters.formatSalePrice(
      product,
      symbol: currencySymbol,
    );
    final isDark = AppColors.isDark(context);

    return RepaintBoundary(
      child: AdaptiveSurfaceCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 14, 6, 8),
        borderRadius: AppColors.radius,
        enableHaptics: true,
        hoverBorderColor: AppColors.brandPrimary(
          context,
        ).withValues(alpha: 0.4),
        onTap: () => onTapProduct(product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera de tarjeta: Avatar + Nombre/Meta + Pill Estado
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductAvatar(product: product, size: 48),
                  const SizedBox(width: 12),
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
                            fontSize: 15,
                            letterSpacing: -0.2,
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
                                fontSize: 12,
                                color: AppColors.txtSecondary(context),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (product.brandName != null &&
                                product.brandName!.isNotEmpty)
                              Text(
                                '• ${product.brandName!}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color:
                                      isDark
                                          ? AppColors.darkBrandChipText
                                          : AppColors.brandChipTextLight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (variantCount > 1)
                              Text(
                                '• $variantCount variantes',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.brandPrimary(context),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        if (activeIngredient != null &&
                            activeIngredient!.isNotEmpty) ...[
                          const SizedBox(height: 3),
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
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ProductStatusPill(
                    isActive: product.isActive,
                    isDense: true,
                    onTap:
                        canEdit
                            ? () {
                              _triggerLightHaptic();
                              onToggleActive(product);
                            }
                            : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.rowDivider(context),
              ),
            ),
            const SizedBox(height: 4),

            // Fila inferior balanceada: Badges a la izquierda + Precio tabular + Menú >= 44×44pt
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ProductStockBadge(stock: product.totalStock),
                      ProductTypeBadge(type: product.productType),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (priceText != null)
                  Text(
                    priceText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: AppColors.txtPrimary(context),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    tooltip: 'Acciones de producto',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: AppColors.txtSecondary(context),
                    ),
                    onSelected: (val) {
                      _triggerLightHaptic();
                      if (val == 'view') {
                        onTapProduct(product);
                      } else if (val == 'full_detail') {
                        onOpenFullDetail(product);
                      } else if (val == 'edit') {
                        onEdit(product);
                      } else if (val == 'toggle') {
                        onToggleActive(product);
                      } else if (val == 'delete') {
                        onDelete(product);
                      }
                    },
                    itemBuilder:
                        (ctx) => [
                          PopupMenuItem(
                            value: 'view',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                  color: AppColors.txtSecondary(ctx),
                                ),
                                const SizedBox(width: 8),
                                const Text('Vista Rápida y Variantes'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'full_detail',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                  color: AppColors.brandPrimary(ctx),
                                ),
                                const SizedBox(width: 8),
                                const Text('Ver Ficha Completa'),
                              ],
                            ),
                          ),
                          if (canEdit) ...[
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColors.txtSecondary(ctx),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text('Editar Producto'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Row(
                                children: [
                                  Icon(
                                    product.isActive
                                        ? Icons.hide_source_rounded
                                        : Icons.check_circle_outline_rounded,
                                    size: 18,
                                    color:
                                        product.isActive
                                            ? AppColors.warningText(ctx)
                                            : AppColors.successText(ctx),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    product.isActive ? 'Desactivar' : 'Activar',
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (canDelete) ...[
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: AppColors.dangerText(ctx),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Eliminar Producto',
                                    style: TextStyle(
                                      color: AppColors.dangerText(ctx),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Sliver virtualizado de tarjetas de catálogo para móvil (`<720 px`).
/// Garantiza reciclaje estricto de memoria O(1) para dispositivos de 1–2 GB RAM.
class ProductsMobileSliverList extends StatelessWidget {
  final List<ProductEntity> products;
  final Map<String, String> matchedIngredients;
  final String currencySymbol;
  final bool canEdit;
  final bool canDelete;
  final void Function(ProductEntity product) onTapProduct;
  final void Function(ProductEntity product) onToggleActive;
  final void Function(ProductEntity product) onEdit;
  final void Function(ProductEntity product) onDelete;
  final void Function(ProductEntity product) onOpenFullDetail;

  const ProductsMobileSliverList({
    super.key,
    required this.products,
    required this.matchedIngredients,
    this.currencySymbol = 'S/',
    this.canEdit = true,
    this.canDelete = true,
    required this.onTapProduct,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenFullDetail,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final product = products[index];
        final activeIngredient = matchedIngredients[product.id];
        return StaggeredReveal(
          index: index,
          maxStaggerIndex: 6,
          delayStep: const Duration(milliseconds: 35),
          duration: const Duration(milliseconds: 280),
          offsetY: 10.0,
          child: ProductsMobileCardItem(
            product: product,
            activeIngredient: activeIngredient,
            currencySymbol: currencySymbol,
            canEdit: canEdit,
            canDelete: canDelete,
            onTapProduct: onTapProduct,
            onToggleActive: onToggleActive,
            onEdit: onEdit,
            onDelete: onDelete,
            onOpenFullDetail: onOpenFullDetail,
          ),
        );
      }, childCount: products.length),
    );
  }
}
