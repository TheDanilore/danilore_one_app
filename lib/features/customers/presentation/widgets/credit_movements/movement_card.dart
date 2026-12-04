import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_detail_sheet.dart';

class MovementCard extends StatefulWidget {
  final CreditMovementEntity movement;
  final VoidCallback? onOrderUpdated;
  final ValueChanged<String>? onOpenOrder;

  const MovementCard({
    super.key,
    required this.movement,
    this.onOrderUpdated,
    this.onOpenOrder,
  });

  @override
  State<MovementCard> createState() => _MovementCardState();
}

class _MovementCardState extends State<MovementCard> {
  bool _expanded = false;
  bool _isLoadingOrder = false;

  void _openOrder() async {
    final orderId = widget.movement.orderId;
    if (orderId == null) return;
    if (widget.onOpenOrder != null) {
      widget.onOpenOrder!(orderId);
      return;
    }

    setState(() => _isLoadingOrder = true);
    final result = await sl<OrdersRepository>().getOrderById(orderId);
    if (!mounted) return;
    setState(() => _isLoadingOrder = false);

    result.fold(
      (failure) {
        AppSnackbar.show(
          context,
          message:
              'No se pudo cargar el pedido. Es posible que haya sido eliminado.',
          type: SnackbarType.error,
        );
      },
      (order) {
        AdaptiveDetailSheet.show<void>(
          context,
          desktopWidth: 560,
          tabletMaxWidth: 600,
          enableGlassmorphism: true,
          builder:
              (_) => OrderDetailSheet(
                order: order,
                onOrderUpdated:
                    widget.onOrderUpdated != null
                        ? (_) => widget.onOrderUpdated!.call()
                        : null,
              ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final movement = widget.movement;
    final isCharge = movement.movementType == 'CHARGE';
    final color =
        isCharge
            ? (isDark ? AppColors.darkWarningText : AppColors.warningDark)
            : (isDark ? AppColors.darkSuccessText : AppColors.successDark);
    final icon =
        isCharge ? Icons.shopping_cart_rounded : Icons.payments_rounded;
    final sign = isCharge ? '+' : '-';
    final textMuted = AppColors.txtMuted(context);
    final brand = AppColors.brandPrimary(context);

    // Formato AM/PM
    final timeStr =
        movement.createdAt != null
            ? DateFormat.jm().format(movement.createdAt!.toLocal())
            : '--:--';

    return AdaptiveSurfaceCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enableHaptics: true,
      accentColor: color,
      onTap: () {
        setState(() {
          _expanded = !_expanded;
        });
      },
      child: Semantics(
        label:
            '${isCharge ? "Cargo por venta" : "Pago registrado"} de S/ ${movement.amount.toStringAsFixed(2)} '
            '${movement.orderNumber != null ? "en el pedido ${movement.orderNumber!}" : ""} '
            'a las $timeStr. Toca para ${_expanded ? "ocultar" : "ver"} detalles.',
        button: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ícono
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),

            // Info central
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCharge ? 'Cargo por venta' : 'Pago registrado',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.txtPrimary(context),
                    ),
                  ),

                  const SizedBox(height: 4),

                  if (isCharge && movement.orderTotalAmount != null)
                    Text(
                      'Venta: S/ ${movement.orderTotalAmount!.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: textMuted,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),

                  if (movement.orderNumber != null)
                    Text(
                      () {
                        final clean =
                            movement.orderNumber!
                                .replaceFirst(RegExp(r'^#+'), '')
                                .trim();
                        final display =
                            _expanded || clean.length <= 8
                                ? clean
                                : clean.substring(0, 8);
                        return 'Pedido #$display';
                      }(),
                      style: TextStyle(
                        fontSize: 12,
                        color: textMuted,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),

                  if (!isCharge && movement.orderPaymentMethod != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _MethodChip(method: movement.orderPaymentMethod!),
                    ),

                  AnimatedCrossFade(
                    firstChild: _buildNotes(
                      movement.notes,
                      expanded: false,
                      textMuted: textMuted,
                    ),
                    secondChild: _buildNotes(
                      movement.notes,
                      expanded: true,
                      textMuted: textMuted,
                    ),
                    crossFadeState:
                        _expanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 220),
                    sizeCurve: Curves.easeOutCubic,
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 14, color: textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          movement.createdByName ?? 'Desconocido',
                          style: TextStyle(fontSize: 12, color: textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Acción sugerida al expandir
                  if (_expanded && movement.orderNumber != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: OutlinedButton.icon(
                        onPressed:
                            _isLoadingOrder
                                ? null
                                : () {
                                  HapticFeedback.selectionClick();
                                  _openOrder();
                                },
                        icon:
                            _isLoadingOrder
                                ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Icon(
                                  Icons.receipt_long_outlined,
                                  size: 16,
                                ),
                        label: Text(
                          _isLoadingOrder ? 'Cargando...' : 'Ver pedido',
                        ),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          minimumSize: const Size(0, 40),
                          foregroundColor: brand,
                          side: BorderSide(
                            color: brand.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Monto, hora y chevron animado
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign S/ ${movement.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: color,
                    letterSpacing: -0.5,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 12,
                        color: textMuted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotes(
    String? notes, {
    required bool expanded,
    required Color textMuted,
  }) {
    if (notes == null || notes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        notes,
        style: TextStyle(fontSize: 13, color: textMuted),
        maxLines: expanded ? null : 2,
        overflow: expanded ? null : TextOverflow.ellipsis,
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
    final upper = method.toUpperCase();
    final Color chipColor;
    if (upper == 'YAPE' || upper == 'PLIN') {
      chipColor = isDark ? AppColors.darkPurpleText : AppColors.purpleTextLight;
    } else if (upper.contains('TARJETA')) {
      chipColor =
          isDark ? AppColors.darkInfoText : AppColors.badgeInfoTextLight;
    } else if (upper.contains('EFECTIVO')) {
      chipColor = isDark ? AppColors.darkSuccessText : AppColors.successDark;
    } else {
      chipColor = AppColors.txtSecondary(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: chipColor.withValues(alpha: 0.28)),
      ),
      child: Text(
        method,
        style: TextStyle(
          fontSize: 11,
          color: chipColor,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
