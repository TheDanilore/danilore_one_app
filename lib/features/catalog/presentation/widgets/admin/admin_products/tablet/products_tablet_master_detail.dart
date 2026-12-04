import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_avatar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/common/products_badges.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_products/quick_view/product_quick_view_sheet.dart';

/// Patrón iPadOS / Tablet Split-View (Master-Detail).
/// Muestra a la izquierda una lista compacta seleccionable y a la derecha
/// el inspector persistente [ProductQuickViewContent] con transiciones suaves.
class ProductsTabletMasterDetail extends StatelessWidget {
  final List<ProductEntity> products;
  final String? selectedProductId;
  final ValueChanged<ProductEntity> onSelectProduct;
  final Map<String, String> matchedIngredients;
  final String currencySymbol;
  final bool canViewCosts;
  final bool canEdit;
  final bool canDelete;
  final bool isLoading;
  final ValueChanged<ProductEntity> onToggleActive;
  final ValueChanged<ProductEntity> onEdit;
  final ValueChanged<ProductEntity> onDelete;
  final ValueChanged<ProductEntity> onOpenFullDetail;
  final ValueChanged<ProductEntity>? onShowQr;

  const ProductsTabletMasterDetail({
    super.key,
    required this.products,
    required this.selectedProductId,
    required this.onSelectProduct,
    required this.matchedIngredients,
    required this.currencySymbol,
    required this.canViewCosts,
    required this.canEdit,
    required this.canDelete,
    this.isLoading = false,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenFullDetail,
    this.onShowQr,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final splitHeight = (viewportHeight - 280).clamp(480.0, 680.0);
    final activeProduct =
        products.where((p) => p.id == selectedProductId).firstOrNull ??
        products.first;

    return Container(
      height: splitHeight,
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.brd(context), width: 1.1),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.035),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (isLoading)
            LinearProgressIndicator(
              minHeight: 2.5,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.brandPrimary(context),
              ),
            ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Lista Master Compacta
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfSubtle(context),
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.rowDivider(context),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'PRODUCTOS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: AppColors.txtMutedAccessible(context),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${products.length} en página',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: AppColors.tabularFigures,
                                color: AppColors.txtSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(10),
                          itemCount: products.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final product = products[index];
                            final isSelected = product.id == activeProduct.id;
                            return _TabletMasterProductTile(
                              product: product,
                              isSelected: isSelected,
                              currencySymbol: currencySymbol,
                              matchedIngredient: matchedIngredients[product.id],
                              canEdit: canEdit,
                              canDelete: canDelete,
                              onTap: () => onSelectProduct(product),
                              onToggleActive: () => onToggleActive(product),
                              onEdit: () => onEdit(product),
                              onDelete: () => onDelete(product),
                              onOpenFullDetail: () => onOpenFullDetail(product),
                              onShowQr:
                                  onShowQr != null
                                      ? () => onShowQr!(product)
                                      : null,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Divisor Vertical 1px
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.dividerColor(context),
                ),

                // Panel Detail Persistente
                Expanded(
                  flex: 6,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.015, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: ProductQuickViewContent(
                      key: ValueKey(activeProduct.id),
                      product: activeProduct,
                      isEmbedded: true,
                      currencySymbol: currencySymbol,
                      canViewCosts: canViewCosts,
                      canEdit: canEdit,
                      onToggleActive: () => onToggleActive(activeProduct),
                      onEdit: () => onEdit(activeProduct),
                      onOpenFullDetail: () => onOpenFullDetail(activeProduct),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletMasterProductTile extends StatefulWidget {
  final ProductEntity product;
  final bool isSelected;
  final String currencySymbol;
  final String? matchedIngredient;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onOpenFullDetail;
  final VoidCallback? onShowQr;

  const _TabletMasterProductTile({
    required this.product,
    required this.isSelected,
    required this.currencySymbol,
    this.matchedIngredient,
    required this.canEdit,
    required this.canDelete,
    required this.onTap,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenFullDetail,
    this.onShowQr,
  });

  @override
  State<_TabletMasterProductTile> createState() =>
      _TabletMasterProductTileState();
}

class _TabletMasterProductTileState extends State<_TabletMasterProductTile> {
  bool _isHovered = false;

  bool get _isTouch =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final accent = AppColors.brandPrimary(context);
    final isDark = AppColors.isDark(context);
    final priceText =
        CatalogFormatters.formatSalePrice(p, symbol: widget.currencySymbol) ??
        '—';

    final bgColor =
        widget.isSelected
            ? Color.alphaBlend(
              accent.withValues(alpha: isDark ? 0.16 : 0.06),
              AppColors.surf(context),
            )
            : (_isHovered
                ? AppColors.surfHover(context)
                : AppColors.surf(context));
    final borderColor =
        widget.isSelected
            ? accent
            : (_isHovered
                ? accent.withValues(alpha: 0.35)
                : AppColors.brd(context));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: widget.isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (_isTouch) HapticFeedback.selectionClick();
              widget.onTap();
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProductAvatar(product: p, size: 40),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.txtPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                p.categoryName ?? 'Sin categoría',
                                if (p.brandName != null &&
                                    p.brandName!.isNotEmpty)
                                  p.brandName!,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.txtSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      ProductStatusPill(
                        isActive: p.isActive,
                        onTap: widget.canEdit ? widget.onToggleActive : null,
                        isDense: true,
                      ),
                    ],
                  ),
                  if (widget.matchedIngredient != null &&
                      widget.matchedIngredient!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.matchedIngredient!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            ProductStockBadge(stock: p.totalStock),
                            ProductTypeBadge(type: p.productType),
                          ],
                        ),
                      ),
                      Text(
                        priceText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppColors.tabularFigures,
                          color: AppColors.txtPrimary(context),
                        ),
                      ),
                      if (widget.canEdit || widget.canDelete) ...[
                        const SizedBox(width: 4),
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            iconSize: 18,
                            icon: Icon(
                              Icons.more_vert_rounded,
                              color: AppColors.txtSecondary(context),
                            ),
                            tooltip: 'Acciones',
                            onSelected: (val) {
                              if (val == 'detail') widget.onOpenFullDetail();
                              if (val == 'edit') widget.onEdit();
                              if (val == 'qr') widget.onShowQr?.call();
                              if (val == 'toggle') widget.onToggleActive();
                              if (val == 'delete') widget.onDelete();
                            },
                            itemBuilder:
                                (_) => [
                                  const PopupMenuItem(
                                    value: 'detail',
                                    child: Text('Ver ficha completa'),
                                  ),
                                  if (widget.canEdit)
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Editar producto'),
                                    ),
                                  if (widget.onShowQr != null)
                                    const PopupMenuItem(
                                      value: 'qr',
                                      child: Text('Generar etiqueta QR'),
                                    ),
                                  if (widget.canEdit)
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(
                                        p.isActive ? 'Desactivar' : 'Activar',
                                      ),
                                    ),
                                  if (widget.canDelete)
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        'Eliminar',
                                        style: TextStyle(
                                          color: AppColors.dangerText(context),
                                        ),
                                      ),
                                    ),
                                ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
