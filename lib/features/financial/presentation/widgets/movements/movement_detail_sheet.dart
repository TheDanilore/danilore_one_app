import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

/// Hoja / Panel adaptativo de detalle para inspeccionar un movimiento financiero.
class MovementDetailSheet extends StatelessWidget {
  final AccountMovementEntity movement;
  final VoidCallback? onClose;

  const MovementDetailSheet({super.key, required this.movement, this.onClose});

  static Future<void> show(
    BuildContext context, {
    required AccountMovementEntity movement,
  }) {
    AppFeedbackService.selectionClick();
    return AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: 460,
      enableGlassmorphism: true,
      builder:
          (ctx) => MovementDetailSheet(
            movement: movement,
            onClose: () => Navigator.of(ctx).maybePop(),
          ),
    );
  }

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy · HH:mm', 'es');

  @override
  Widget build(BuildContext context) {
    final isIncome = movement.movementType == 'INCOME';
    final isExpense = movement.movementType == 'EXPENSE';
    final accentColor =
        isIncome
            ? AppColors.tealText(context)
            : (isExpense
                ? AppColors.dangerText(context)
                : AppColors.infoText(context));
    final badgeBg =
        isIncome
            ? AppColors.tealBg(context)
            : (isExpense
                ? AppColors.dangerBg(context)
                : AppColors.infoText(context).withValues(alpha: 0.12));
    final badgeLabel =
        isIncome ? 'Ingreso' : (isExpense ? 'Egreso' : 'Transferencia');

    final symbol = FinancialCurrencyUtils.formatSymbol(movement.currencyCode);
    final isZero = movement.amount == 0.0;
    final formattedAmount = FinancialCurrencyUtils.formatPlainNumber(
      movement.amount.abs(),
    );
    final signedAmount =
        isZero
            ? '$symbol 0.00'
            : '${isIncome ? '+' : '-'} $symbol $formattedAmount';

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
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isIncome
                        ? Icons.arrow_downward_rounded
                        : (isExpense
                            ? Icons.arrow_upward_rounded
                            : Icons.swap_horiz_rounded),
                    color: accentColor,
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
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Detalle de Movimiento',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.txtPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onClose != null)
                  Tooltip(
                    message: 'Cerrar (Esc)',
                    child: IconButton(
                      onPressed: onClose,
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
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfSubtle(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.brdSubtle(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monto registrado',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.txtSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    signedAmount,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: accentColor,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                  if (movement.currencyCode.toUpperCase() != 'PEN' &&
                      movement.amountBase > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Equivalente base: ${FinancialCurrencyUtils.formatAmount(movement.amountBase, currencyCode: 'PEN')} (TC ${movement.exchangeRate.toStringAsFixed(3)})',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.txtSecondary(context),
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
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
                  Text(
                    'Descripción / Motivo',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.txtSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    movement.description.isNotEmpty
                        ? movement.description
                        : 'Sin descripción registrada',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: AppColors.txtPrimary(context),
                    ),
                  ),
                  Divider(height: 24, color: AppColors.dividerColor(context)),
                  _MetadataRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Cuenta',
                    value: movement.accountName ?? 'Sin cuenta',
                  ),
                  const SizedBox(height: 12),
                  _MetadataRow(
                    icon: Icons.schedule_rounded,
                    label: 'Fecha y hora',
                    value: _dateFormat.format(movement.createdAt.toLocal()),
                    tabular: true,
                  ),
                  const SizedBox(height: 12),
                  _MetadataRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Registrado por',
                    value: movement.createdByName ?? 'Sistema',
                  ),
                  if (movement.referenceType != null &&
                      movement.referenceType!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _MetadataRow(
                      icon: Icons.link_rounded,
                      label: 'Origen',
                      value: movement.referenceType!,
                    ),
                  ],
                  const SizedBox(height: 12),
                  _CopyableIdRow(label: 'ID de movimiento', value: movement.id),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool tabular;

  const _MetadataRow({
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

class _CopyableIdRow extends StatelessWidget {
  final String label;
  final String value;

  const _CopyableIdRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.tag_rounded, size: 16, color: AppColors.txtMuted(context)),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.txtSecondary(context),
              fontFeatures: AppColors.tabularFigures,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Tooltip(
          message: 'Copiar ID',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                AppFeedbackService.selectionClick();
                AppSnackbar.show(
                  context,
                  message: 'ID copiado al portapapeles',
                  type: SnackbarType.success,
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: AppColors.tealText(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
