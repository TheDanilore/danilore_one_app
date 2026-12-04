import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';

class SupplierCreditMovementCard extends StatefulWidget {
  final SupplierCreditMovementEntity movement;
  final Future<void> Function(String purchaseOrderId)? onOpenPurchaseOrder;

  const SupplierCreditMovementCard({
    super.key,
    required this.movement,
    this.onOpenPurchaseOrder,
  });

  @override
  State<SupplierCreditMovementCard> createState() =>
      _SupplierCreditMovementCardState();
}

class _SupplierCreditMovementCardState
    extends State<SupplierCreditMovementCard> {
  bool _expanded = false;
  bool _loadingOrder = false;

  String _shortOrderCode(String rawId) {
    final clean = rawId.replaceFirst(RegExp(r'^#+'), '').trim();
    if (clean.length <= 8) return clean.toUpperCase();
    return clean.substring(0, 8).toUpperCase();
  }

  Future<void> _handleOpenOrder() async {
    final poId = widget.movement.purchaseOrderId;
    if (poId == null ||
        poId.trim().isEmpty ||
        widget.onOpenPurchaseOrder == null ||
        _loadingOrder) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _loadingOrder = true);
    try {
      await widget.onOpenPurchaseOrder!(poId);
    } finally {
      if (mounted) {
        setState(() => _loadingOrder = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final movement = widget.movement;
    final isCharge = movement.isCharge;
    final color =
        isCharge
            ? (isDark ? AppColors.darkWarningText : AppColors.warningDark)
            : (isDark ? AppColors.darkSuccessText : AppColors.successDark);
    final icon =
        isCharge ? Icons.local_shipping_rounded : Icons.payments_rounded;
    final sign = isCharge ? '+' : '-';
    final textMuted = AppColors.txtMuted(context);
    final timeStr =
        movement.createdAt != null
            ? DateFormat.jm().format(movement.createdAt!.toLocal())
            : '--:--';

    return AdaptiveSurfaceCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enableHaptics: true,
      accentColor: color,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.18 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCharge ? 'Compra a crédito' : 'Amortización enviada',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                if (isCharge && movement.orderTotalAmount != null)
                  Text(
                    'Total de orden: S/ ${movement.orderTotalAmount!.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: textMuted,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                if (movement.purchaseOrderId != null &&
                    movement.purchaseOrderId!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: InkWell(
                      onTap:
                          widget.onOpenPurchaseOrder != null
                              ? _handleOpenOrder
                              : null,
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Orden #${_shortOrderCode(movement.purchaseOrderId!)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  widget.onOpenPurchaseOrder != null
                                      ? brand
                                      : textMuted,
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                          if (widget.onOpenPurchaseOrder != null) ...[
                            const SizedBox(width: 4),
                            if (_loadingOrder)
                              SizedBox(
                                width: 11,
                                height: 11,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: brand,
                                ),
                              )
                            else
                              Icon(
                                Icons.open_in_new_rounded,
                                size: 12,
                                color: brand,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (!isCharge && movement.paymentMethod != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: _MethodChip(method: movement.paymentMethod!),
                  ),
                if (movement.notes != null && movement.notes!.trim().isNotEmpty)
                  AnimatedCrossFade(
                    firstChild: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        movement.notes!.trim(),
                        style: TextStyle(fontSize: 12, color: textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        movement.notes!.trim(),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.txtSecondary(context),
                        ),
                      ),
                    ),
                    crossFadeState:
                        _expanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 180),
                    sizeCurve: Curves.easeOutCubic,
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.person_outline, size: 12, color: textMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${movement.createdByName ?? 'Sistema'} · $timeStr',
                        style: TextStyle(
                          fontSize: 11,
                          color: textMuted,
                          fontFeatures: AppColors.tabularFigures,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$sign S/ ${movement.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: color,
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
              if (widget.onOpenPurchaseOrder != null &&
                  movement.purchaseOrderId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: IconButton(
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    tooltip: 'Ver orden de compra',
                    onPressed: _handleOpenOrder,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    color: AppColors.txtSecondary(context),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  final String method;
  const _MethodChip({required this.method});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final successColor =
        isDark ? AppColors.darkSuccessText : AppColors.successDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: successColor.withValues(alpha: isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: successColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        method,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: successColor,
        ),
      ),
    );
  }
}
