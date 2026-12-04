import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';

class SupplierMovementsLedgerDataTable extends StatelessWidget {
  final List<SupplierCreditMovementEntity> movements;
  final void Function(String purchaseOrderId) onOpenOrder;
  final void Function(String text, String label) onCopy;

  const SupplierMovementsLedgerDataTable({
    super.key,
    required this.movements,
    required this.onOpenOrder,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final headerTextStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.txtSecondary(context),
      letterSpacing: 0.5,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brd(context)),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.025),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.surfElevated(context),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('FECHA Y HORA', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('CONCEPTO', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('ORDEN DE COMPRA', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('MEDIO / NOTA', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('RESPONSABLE', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('MONTO', style: headerTextStyle),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('VER', style: headerTextStyle),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.brd(context)),
          for (int i = 0; i < movements.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.brd(context)),
            _SupplierLedgerRow(
              key: ValueKey(movements[i].id),
              movement: movements[i],
              onOpenOrder: onOpenOrder,
              onCopy: onCopy,
            ),
          ],
        ],
      ),
    );
  }
}

class _SupplierLedgerRow extends StatefulWidget {
  final SupplierCreditMovementEntity movement;
  final void Function(String purchaseOrderId) onOpenOrder;
  final void Function(String text, String label) onCopy;

  const _SupplierLedgerRow({
    super.key,
    required this.movement,
    required this.onOpenOrder,
    required this.onCopy,
  });

  @override
  State<_SupplierLedgerRow> createState() => _SupplierLedgerRowState();
}

class _SupplierLedgerRowState extends State<_SupplierLedgerRow> {
  bool _isHovered = false;

  String _shortOrderCode(String raw) {
    final clean = raw.replaceFirst(RegExp(r'^#+'), '').trim();
    if (clean.length <= 8) return clean.toUpperCase();
    return clean.substring(0, 8).toUpperCase();
  }

  void _showContextMenu(TapDownDetails details) {
    final m = widget.movement;
    final brand = AppColors.brandPrimary(context);
    final muted = AppColors.txtMuted(context);
    final position = RelativeRect.fromRect(
      details.globalPosition & const Size(40, 40),
      Offset.zero & MediaQuery.of(context).size,
    );

    showMenu<String>(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 6,
      items: [
        if (m.purchaseOrderId != null && m.purchaseOrderId!.trim().isNotEmpty)
          PopupMenuItem(
            value: 'order',
            child: Row(
              children: [
                Icon(Icons.receipt_long_outlined, size: 18, color: brand),
                const SizedBox(width: 10),
                const Text('Ver detalle de orden'),
              ],
            ),
          ),
        if (m.purchaseOrderId != null && m.purchaseOrderId!.trim().isNotEmpty)
          PopupMenuItem(
            value: 'copy_order',
            child: Row(
              children: [
                Icon(Icons.copy_rounded, size: 18, color: muted),
                const SizedBox(width: 10),
                const Text('Copiar código de orden'),
              ],
            ),
          ),
        PopupMenuItem(
          value: 'copy_amount',
          child: Row(
            children: [
              Icon(Icons.attach_money_rounded, size: 18, color: muted),
              const SizedBox(width: 10),
              const Text('Copiar monto'),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == null) return;
      switch (value) {
        case 'order':
          if (m.purchaseOrderId != null) {
            widget.onOpenOrder(m.purchaseOrderId!);
          }
          break;
        case 'copy_order':
          if (m.purchaseOrderId != null) {
            widget.onCopy(m.purchaseOrderId!, 'ID de Orden');
          }
          break;
        case 'copy_amount':
          widget.onCopy(m.amount.toStringAsFixed(2), 'Monto');
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final m = widget.movement;
    final isCharge = m.isCharge;
    final sign = isCharge ? '+' : '-';
    final amountColor =
        isCharge
            ? (isDark ? AppColors.darkWarningText : AppColors.warningDark)
            : (isDark ? AppColors.darkSuccessText : AppColors.successDark);

    final dateStr =
        m.createdAt != null
            ? DateFormat('d MMM yyyy', 'es').format(m.createdAt!.toLocal())
            : '--';
    final timeStr =
        m.createdAt != null
            ? DateFormat.jm().format(m.createdAt!.toLocal())
            : '--:--';

    final poId = m.purchaseOrderId?.trim();
    final hasOrder = poId != null && poId.isNotEmpty;

    final medioONota =
        m.paymentMethod != null && m.paymentMethod!.trim().isNotEmpty
            ? m.paymentMethod!.trim()
            : (m.notes != null && m.notes!.trim().isNotEmpty
                ? m.notes!.trim()
                : 'Crédito proveedor');

    return MouseRegion(
      cursor: hasOrder ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onSecondaryTapDown: _showContextMenu,
        onTap:
            hasOrder
                ? () {
                  HapticFeedback.selectionClick();
                  widget.onOpenOrder(poId);
                }
                : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color:
              _isHovered
                  ? brand.withValues(alpha: isDark ? 0.08 : 0.04)
                  : AppColors.surf(context),
          child: Row(
            children: [
              // 1. Fecha y Hora
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.txtMuted(context),
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Concepto Badge
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: amountColor.withValues(alpha: isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: amountColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCharge
                              ? Icons.local_shipping_rounded
                              : Icons.payments_rounded,
                          size: 13,
                          color: amountColor,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            isCharge
                                ? 'Compra a crédito'
                                : 'Amortización enviada',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: amountColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Orden de Compra
              Expanded(
                flex: 2,
                child:
                    hasOrder
                        ? Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onOpenOrder(poId);
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfElevated(context),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: AppColors.brd(context),
                                      ),
                                    ),
                                    child: Text(
                                      '#${_shortOrderCode(poId)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: brand,
                                        fontFeatures: AppColors.tabularFigures,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.open_in_new_rounded,
                                  size: 12,
                                  color: brand,
                                ),
                              ],
                            ),
                          ),
                        )
                        : Text(
                          'Sin orden asociada',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.txtMuted(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
              ),

              // 4. Medio / Nota
              Expanded(
                flex: 2,
                child: Tooltip(
                  message:
                      (m.notes != null && m.notes!.trim().isNotEmpty)
                          ? m.notes!.trim()
                          : medioONota,
                  child: Text(
                    medioONota,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.txtSecondary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),

              // 5. Responsable
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 14,
                      color: AppColors.txtMuted(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        m.createdByName ?? 'Sistema',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.txtSecondary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // 6. Monto
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$sign S/ ${m.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: amountColor,
                      letterSpacing: -0.2,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ),
              ),

              // 7. Acciones
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child:
                      hasOrder
                          ? HoverShortcutTooltip(
                            message: 'Ver orden de compra',
                            child: IconButton(
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 17,
                              ),
                              splashRadius: 16,
                              color: AppColors.txtSecondary(context),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                widget.onOpenOrder(poId);
                              },
                            ),
                          )
                          : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
