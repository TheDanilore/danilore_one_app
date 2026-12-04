import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';

class MovementsLedgerDataTable extends StatelessWidget {
  final List<CreditMovementEntity> movements;
  final void Function(String orderId) onOpenOrder;
  final void Function(String text, String label) onCopy;

  const MovementsLedgerDataTable({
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
          // Table Header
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
                  child: Text('REFERENCIA / PEDIDO', style: headerTextStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('MEDIO / CUENTA', style: headerTextStyle),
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

          // Table Rows (Iteración directa optimizada sin anidar viewports de scroll)
          for (int i = 0; i < movements.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.brd(context)),
            DesktopLedgerRow(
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

class DesktopLedgerRow extends StatefulWidget {
  final CreditMovementEntity movement;
  final void Function(String orderId) onOpenOrder;
  final void Function(String text, String label) onCopy;

  const DesktopLedgerRow({
    super.key,
    required this.movement,
    required this.onOpenOrder,
    required this.onCopy,
  });

  @override
  State<DesktopLedgerRow> createState() => _DesktopLedgerRowState();
}

class _DesktopLedgerRowState extends State<DesktopLedgerRow> {
  bool _isHovered = false;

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
        if (m.orderId != null)
          PopupMenuItem(
            value: 'order',
            child: Row(
              children: [
                Icon(Icons.receipt_long_outlined, size: 18, color: brand),
                const SizedBox(width: 10),
                const Text('Ver detalle del pedido'),
              ],
            ),
          ),
        if (m.orderNumber != null)
          PopupMenuItem(
            value: 'copy_order',
            child: Row(
              children: [
                Icon(Icons.copy_rounded, size: 18, color: muted),
                const SizedBox(width: 10),
                const Text('Copiar número de pedido'),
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
          if (m.orderId != null) widget.onOpenOrder(m.orderId!);
          break;
        case 'copy_order':
          if (m.orderNumber != null) {
            widget.onCopy(m.orderNumber!, 'Nº de Pedido');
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
    final isCharge = m.movementType == 'CHARGE';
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

    return MouseRegion(
      cursor: m.orderId != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onSecondaryTapDown: _showContextMenu,
        onTap: m.orderId != null ? () => widget.onOpenOrder(m.orderId!) : null,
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

              // 2. Concepto / Tipo Badge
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
                              ? Icons.shopping_cart_rounded
                              : Icons.payments_rounded,
                          size: 13,
                          color: amountColor,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            isCharge ? 'Cargo por venta' : 'Abono registrado',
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

              // 3. Referencia / Pedido
              Expanded(
                flex: 2,
                child:
                    m.orderNumber != null
                        ? InkWell(
                          onTap:
                              m.orderId != null
                                  ? () => widget.onOpenOrder(m.orderId!)
                                  : null,
                          borderRadius: BorderRadius.circular(6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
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
                                  () {
                                    final clean =
                                        m.orderNumber!
                                            .replaceFirst(RegExp(r'^#+'), '')
                                            .trim();
                                    final shortNum =
                                        clean.length > 10
                                            ? clean.substring(0, 8)
                                            : clean;
                                    return '#$shortNum';
                                  }(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: brand,
                                    fontFeatures: AppColors.tabularFigures,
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
                        )
                        : Text(
                          m.notes != null && m.notes!.isNotEmpty
                              ? m.notes!
                              : '-',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.txtMuted(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
              ),

              // 4. Medio / Cuenta
              Expanded(
                flex: 2,
                child: Text(
                  m.orderPaymentMethod ?? m.paymentMethod ?? 'Caja / General',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.txtSecondary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                        m.createdByName ?? 'Desconocido',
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
                      m.orderId != null
                          ? HoverShortcutTooltip(
                            message: 'Ver pedido asociado',
                            child: IconButton(
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 17,
                              ),
                              splashRadius: 16,
                              color: AppColors.txtSecondary(context),
                              onPressed: () => widget.onOpenOrder(m.orderId!),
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
