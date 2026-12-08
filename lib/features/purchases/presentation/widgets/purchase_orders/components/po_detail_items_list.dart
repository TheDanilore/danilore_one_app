import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';

/// Lista de productos de la orden de compra optimizada para gama baja
/// (cero `AnimationController` por fila, `RepaintBoundary` y caché de imagen acotada).
class PODetailItemsList extends StatelessWidget {
  final List<PurchaseOrderItemEntity>? items;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const PODetailItemsList({
    super.key,
    required this.items,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final hasCachedItems = items != null && items!.isNotEmpty;

    if (isLoading && !hasCachedItems) {
      return const Column(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: AppShimmer(
              width: double.infinity,
              height: 76,
              borderRadius: 12,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: AppShimmer(
              width: double.infinity,
              height: 76,
              borderRadius: 12,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: AppShimmer(
              width: double.infinity,
              height: 76,
              borderRadius: 12,
            ),
          ),
        ],
      );
    }

    if (errorMessage != null && !hasCachedItems) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.danger,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                errorMessage!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    if (items == null || items!.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No hay productos en esta orden.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return Column(
      children: [
        for (int index = 0; index < items!.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          RepaintBoundary(child: _PODetailItemTile(item: items![index])),
        ],
      ],
    );
  }
}

class _PODetailItemTile extends StatelessWidget {
  final PurchaseOrderItemEntity item;

  const _PODetailItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (48 * dpr).round().clamp(64, 192);
    final isFullyReceived = item.fullyReceived;
    final progress =
        item.quantityOrdered > 0
            ? (item.quantityReceived / item.quantityOrdered).clamp(0.0, 1.0)
            : 0.0;

    final hasVariant =
        item.variantAttrs.trim().isNotEmpty &&
        item.variantAttrs.trim() != 'Única' &&
        item.variantAttrs.trim().toLowerCase() != 'variante única';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child:
                  item.imageUrl != null && item.imageUrl!.trim().isNotEmpty
                      ? CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: cachePx,
                        memCacheHeight: cachePx,
                        placeholder: (_, _) => const SizedBox.shrink(),
                        errorWidget:
                            (_, _, _) => const Icon(
                              Icons.inventory_2_outlined,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                      )
                      : const Icon(
                        Icons.inventory_2_outlined,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName ?? '—',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (hasVariant) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.variantAttrs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.border,
                    color:
                        isFullyReceived ? AppColors.success : AppColors.warning,
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Recibido: ${item.quantityReceived.toInt()} / ${item.quantityOrdered.toInt()}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color:
                        isFullyReceived ? AppColors.success : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.quantityOrdered.toInt()} uds.',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'S/ ${item.unitCost.toStringAsFixed(2)} c/u',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'S/ ${item.subtotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
