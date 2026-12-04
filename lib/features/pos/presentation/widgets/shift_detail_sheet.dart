import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';

/// Hoja / Panel adaptativo de detalle para inspeccionar un turno de caja.
class ShiftDetailSheet extends StatefulWidget {
  final CashShiftEntity shift;
  final VoidCallback? onClose;
  final Future<void> Function()? onRequestCloseShift;

  const ShiftDetailSheet({
    super.key,
    required this.shift,
    this.onClose,
    this.onRequestCloseShift,
  });

  static Future<void> show(
    BuildContext context, {
    required CashShiftEntity shift,
    Future<void> Function()? onRequestCloseShift,
  }) {
    AppFeedbackService.selectionClick();
    return AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: 460,
      enableGlassmorphism: true,
      builder:
          (ctx) => ShiftDetailSheet(
            shift: shift,
            onClose: () => Navigator.of(ctx).maybePop(),
            onRequestCloseShift:
                onRequestCloseShift == null
                    ? null
                    : () async {
                      Navigator.of(ctx).pop();
                      await onRequestCloseShift();
                    },
          ),
    );
  }

  @override
  State<ShiftDetailSheet> createState() => _ShiftDetailSheetState();
}

class _ShiftDetailSheetState extends State<ShiftDetailSheet> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy · HH:mm', 'es');
  bool _isClosing = false;

  String _formatDuration(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    if (days > 0) return '${days}d ${hours}h';
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final shift = widget.shift;
    final isOpen = shift.isOpen;
    final statusColor =
        isOpen
            ? AppColors.successText(context)
            : AppColors.txtSecondary(context);
    final statusBg =
        isOpen ? AppColors.successBg(context) : AppColors.chipBg(context);
    final diff = shift.differenceAmount;
    final diffColor =
        diff == null || diff == 0
            ? AppColors.successText(context)
            : (diff > 0
                ? AppColors.successText(context)
                : AppColors.dangerText(context));
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isWide) ...[
              const Center(child: AppSheetDragHandle()),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.point_of_sale_rounded,
                    color: statusColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isOpen ? 'ABIERTO' : 'CERRADO',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shift.accountName ?? 'Caja',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.txtPrimary(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (widget.onClose != null)
                  Tooltip(
                    message: 'Cerrar (Esc)',
                    child: IconButton(
                      onPressed: widget.onClose,
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.txtSecondary(context),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfSubtle(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.brdSubtle(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Resumen de Efectivo',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AmountStat(
                          label: 'Apertura',
                          amount: FinancialCurrencyUtils.formatAmount(
                            shift.openingAmount,
                            currencyCode: 'PEN',
                          ),
                          valueColor: AppColors.txtPrimary(context),
                        ),
                      ),
                      if (shift.expectedAmount != null)
                        Expanded(
                          child: _AmountStat(
                            label: 'Esperado',
                            amount: FinancialCurrencyUtils.formatAmount(
                              shift.expectedAmount!,
                              currencyCode: 'PEN',
                            ),
                            valueColor: AppColors.txtPrimary(context),
                          ),
                        ),
                    ],
                  ),
                  if (!isOpen) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _AmountStat(
                            label: 'Cierre real',
                            amount: FinancialCurrencyUtils.formatAmount(
                              shift.actualAmount ?? 0.0,
                              currencyCode: 'PEN',
                            ),
                            valueColor: AppColors.txtPrimary(context),
                          ),
                        ),
                        Expanded(
                          child: _AmountStat(
                            label: 'Diferencia',
                            amount: FinancialCurrencyUtils.formatAmount(
                              diff ?? 0.0,
                              currencyCode: 'PEN',
                            ),
                            valueColor: diffColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.brdSubtle(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ShiftDetailRow(
                    icon: Icons.play_circle_outline_rounded,
                    label: 'Apertura',
                    value: _dateFormat.format(shift.openedAt.toLocal()),
                    tabular: true,
                  ),
                  const SizedBox(height: 12),
                  _ShiftDetailRow(
                    icon: Icons.stop_circle_outlined,
                    label: 'Cierre',
                    value:
                        shift.closedAt != null
                            ? _dateFormat.format(shift.closedAt!.toLocal())
                            : 'En curso',
                    tabular: shift.closedAt != null,
                  ),
                  const SizedBox(height: 12),
                  _ShiftDetailRow(
                    icon: Icons.timer_outlined,
                    label: 'Duración',
                    value: _formatDuration(shift.shiftDuration),
                    tabular: true,
                  ),
                  Divider(height: 24, color: AppColors.dividerColor(context)),
                  _ShiftDetailRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Abierto por',
                    value: shift.openedByName ?? 'Sistema',
                  ),
                  if (shift.closedByName != null &&
                      shift.closedByName!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ShiftDetailRow(
                      icon: Icons.verified_user_outlined,
                      label: 'Cerrado por',
                      value: shift.closedByName!,
                    ),
                  ],
                  if (shift.notes != null &&
                      shift.notes!.trim().isNotEmpty) ...[
                    Divider(height: 24, color: AppColors.dividerColor(context)),
                    Text(
                      'Notas de turno',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.txtSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      shift.notes!.trim(),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isOpen && widget.onRequestCloseShift != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed:
                      _isClosing
                          ? null
                          : () async {
                            setState(() => _isClosing = true);
                            await widget.onRequestCloseShift!();
                            if (mounted) setState(() => _isClosing = false);
                          },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon:
                      _isClosing
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.lock_clock_rounded, size: 18),
                  label: Text(
                    _isClosing ? 'Calculando cierre...' : 'Cerrar Turno',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmountStat extends StatelessWidget {
  final String label;
  final String amount;
  final Color valueColor;

  const _AmountStat({
    required this.label,
    required this.amount,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.txtSecondary(context),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          amount,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: valueColor,
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _ShiftDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool tabular;

  const _ShiftDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.txtMuted(context)),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.txtSecondary(context),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.txtPrimary(context),
              fontFeatures: tabular ? AppColors.tabularFigures : null,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
