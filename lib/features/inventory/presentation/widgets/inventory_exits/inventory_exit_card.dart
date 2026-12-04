import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_formatters.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_reason_badge.dart';

class InventoryExitCard extends StatefulWidget {
  final InventoryExitEntity exitData;
  final VoidCallback onTap;
  final bool isSelected;

  const InventoryExitCard({
    super.key,
    required this.exitData,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  State<InventoryExitCard> createState() => _InventoryExitCardState();
}

class _InventoryExitCardState extends State<InventoryExitCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final exitData = widget.exitData;
    final shortId = InventoryExitFormatters.formatShortId(exitData.id);
    final unitsText =
        exitData.totalUnits > 0
            ? ' (${InventoryExitFormatters.formatQuantity(exitData.totalUnits)} uds.)'
            : '';

    return RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color:
                widget.isSelected
                    ? AppColors.danger.withValues(alpha: 0.05)
                    : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  widget.isSelected
                      ? AppColors.danger.withValues(alpha: 0.5)
                      : _isHovered
                      ? AppColors.teal.withValues(alpha: 0.35)
                      : const Color(0xFFE2E8F0),
              width: (widget.isSelected || _isHovered) ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.isSelected ? 0.08 : (_isHovered ? 0.05 : 0.025),
                ),
                blurRadius: (widget.isSelected || _isHovered) ? 12 : 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Text(
                            shortId,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: InventoryExitReasonBadge(
                              reason: exitData.reason,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _WarehousePill(
                          label: exitData.warehouseName ?? 'Almacén Central',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${exitData.itemCount} ${exitData.itemCount == 1 ? "producto" : "productos"}$unitsText',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                InventoryExitFormatters.formatLocalDateTime(
                                  exitData.createdAt,
                                ),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'COSTO TOTAL',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              'S/ ${exitData.totalCost.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: AppColors.dangerDark,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WarehousePill extends StatelessWidget {
  final String label;

  const _WarehousePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.textSecondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.warehouse_rounded,
            size: 11,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
