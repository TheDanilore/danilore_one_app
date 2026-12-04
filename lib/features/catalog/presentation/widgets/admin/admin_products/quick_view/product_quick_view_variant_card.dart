import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/stock_batch_entity.dart';

/// Tarjeta individual para listar una variante dentro de la Ficha Rápida.
class ProductQuickViewVariantCard extends StatelessWidget {
  final ProductVariantEntity variant;
  final String? productName;
  final int index;
  final bool isSingleVariant;
  final int productStock;
  final List<StockBatchEntity>? batches;
  final String currencySymbol;
  final bool canViewCosts;

  const ProductQuickViewVariantCard({
    super.key,
    required this.variant,
    this.productName,
    this.index = 0,
    required this.isSingleVariant,
    required this.productStock,
    this.batches,
    this.currencySymbol = 'S/',
    this.canViewCosts = true,
  });

  String _title() {
    final sku = variant.sku?.trim();
    final hasSku = sku != null && sku.isNotEmpty && sku != 'N/A';
    if (variant.attributeValues.isNotEmpty) return variant.label;
    if (hasSku) return sku;
    if (!isSingleVariant) return 'Variante #${index + 1}';
    final name = productName?.trim();
    return (name != null && name.isNotEmpty) ? name : 'Producto Base';
  }

  /// Stock de la variante. Devuelve null cuando NO se puede saber
  /// (así no mostramos un "Agotado" falso).
  int? _variantStock() {
    if (isSingleVariant) return productStock;

    final list = batches;
    if (list == null || list.isEmpty) return null;

    final hasVariantInfo = list.any((b) => b.variantId.isNotEmpty);
    if (!hasVariantInfo) return null;

    return list
        .where((b) => b.variantId == variant.id)
        .fold<double>(0, (s, b) => s + b.availableQuantity)
        .toInt();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = _title();
    final sku = variant.sku?.trim();
    final showSku =
        sku != null && sku.isNotEmpty && sku != 'N/A' && sku != title;
    final barcode = variant.barcode?.trim();
    final hasBarcode = barcode != null && barcode.isNotEmpty;

    final stock = _variantStock();
    final isOut = stock != null && stock <= 0;

    final salePrice = variant.salePrice;
    final cost = canViewCosts ? variant.unitCost : null;
    final wholesale = variant.wholesalePrice;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color:
                    variant.isActive ? AppColors.success : AppColors.textMuted,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color:
                        isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                  ),
                ),
                if (showSku || hasBarcode)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (showSku)
                          Text(
                            'SKU: $sku',
                            style: TextStyle(
                              fontSize: 11,
                              color:
                                  isDark
                                      ? AppColors.darkTextMuted
                                      : AppColors.textMuted,
                              fontFamily: 'monospace',
                            ),
                          ),
                        if (hasBarcode) ...[
                          if (showSku)
                            Text(
                              '·',
                              style: TextStyle(
                                fontSize: 10,
                                color:
                                    isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.textMuted,
                              ),
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.barcode_reader,
                                size: 11,
                                color:
                                    isDark
                                        ? const Color(0xFF2DD4BF)
                                        : AppColors.tealDark,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                barcode,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  color:
                                      isDark
                                          ? const Color(0xFF2DD4BF)
                                          : AppColors.tealDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                if (stock != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isOut
                              ? AppColors.danger.withValues(alpha: 0.1)
                              : AppColors.teal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      isOut
                          ? 'Agotado'
                          : '${CatalogFormatters.formatInt(stock)} unid.',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color:
                            isOut
                                ? (isDark
                                    ? const Color(0xFFF87171)
                                    : AppColors.danger)
                                : (isDark
                                    ? const Color(0xFF34D399)
                                    : AppColors.tealDark),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                salePrice != null
                    ? CatalogFormatters.formatMoney(
                      salePrice,
                      symbol: currencySymbol,
                    )
                    : 'Sin precio',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color:
                      isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (cost != null)
                Text(
                  'Costo: ${CatalogFormatters.formatMoney(cost, symbol: currencySymbol)}',
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (wholesale != null)
                Text(
                  'Mayoreo: ${CatalogFormatters.formatMoney(wholesale, symbol: currencySymbol)}',
                  style: TextStyle(
                    fontSize: 10.5,
                    color:
                        isDark ? const Color(0xFF2DD4BF) : AppColors.tealDark,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
