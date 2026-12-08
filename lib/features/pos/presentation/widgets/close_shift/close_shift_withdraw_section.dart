import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/close_shift/close_shift_components.dart';

/// Decoración estándar para los campos numéricos/texto del cierre de turno.
InputDecoration closeShiftInputDecoration(
  BuildContext context, {
  String? prefixText,
  String? hintText,
  bool isLargeNumeric = false,
  Color? borderColorOverride,
}) {
  final borderColor = borderColorOverride ?? AppColors.brd(context);
  final mutedColor = AppColors.txtSecondary(context);
  return InputDecoration(
    prefixText: prefixText,
    prefixStyle: TextStyle(
      color: isLargeNumeric ? mutedColor : AppColors.txtPrimary(context),
      fontSize: isLargeNumeric ? 16 : 14,
      fontWeight: FontWeight.w800,
    ),
    hintText: hintText,
    hintStyle: TextStyle(
      color: AppColors.txtMuted(context),
      fontSize: isLargeNumeric ? 18 : 14,
      fontWeight: isLargeNumeric ? FontWeight.w700 : FontWeight.w400,
    ),
    isDense: true,
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: isLargeNumeric ? 13 : 12,
    ),
    filled: true,
    fillColor: AppColors.inputFill(context),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: borderColor),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: borderColor),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
    ),
  );
}

/// Banner informativo de cuadre exacto, faltante o sobrante al cerrar caja.
class CloseShiftDifferenceBanner extends StatelessWidget {
  final double difference;
  final bool hasDifference;
  final bool isShortage;
  final String accountName;
  final String Function(double amount) formatAmount;

  const CloseShiftDifferenceBanner({
    super.key,
    required this.difference,
    required this.hasDifference,
    required this.isShortage,
    required this.accountName,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasDifference) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.successBg(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.successBorder(context)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: AppColors.successText(context),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cuadre exacto (${formatAmount(0)})',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: AppColors.successText(context),
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            isShortage
                ? AppColors.dangerBg(context)
                : AppColors.warningBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isShortage
                  ? AppColors.dangerBorder(context)
                  : AppColors.warningBorder(context),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isShortage
                ? Icons.error_outline_rounded
                : Icons.warning_amber_rounded,
            size: 18,
            color:
                isShortage
                    ? AppColors.dangerText(context)
                    : AppColors.warningText(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isShortage
                      ? '- ${formatAmount(difference.abs())} (Faltante)'
                      : '+ ${formatAmount(difference)} (Sobrante)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color:
                        isShortage
                            ? AppColors.dangerText(context)
                            : AppColors.warningText(context),
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Al cerrar se registrará automáticamente el ajuste auditado en $accountName.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color:
                        isShortage
                            ? AppColors.dangerText(context)
                            : AppColors.warningText(context),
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

/// Sección expandible de retiro / depósito a cuenta destino durante el cierre.
class CloseShiftWithdrawSection extends StatelessWidget {
  final bool withdrawEnabled;
  final String? withdrawToAccountId;
  final List<Map<String, dynamic>> destinationAccounts;
  final TextEditingController withdrawCtrl;
  final double? actualParsed;
  final double? remainingInCaja;
  final String currencyCode;
  final String accountName;
  final bool canWithdraw;
  final Color cardBg;
  final Color borderColor;
  final Color dividerColor;
  final Color inputFill;
  final Color surfaceColor;
  final Color titleColor;
  final Color mutedColor;
  final bool isDark;
  final ValueChanged<bool> onToggleWithdraw;
  final ValueChanged<String?> onAccountChanged;
  final ValueChanged<double> onSetWithdrawAmount;
  final VoidCallback onWithdrawTextChanged;
  final String Function(double amount) formatAmount;

  const CloseShiftWithdrawSection({
    super.key,
    required this.withdrawEnabled,
    required this.withdrawToAccountId,
    required this.destinationAccounts,
    required this.withdrawCtrl,
    required this.actualParsed,
    required this.remainingInCaja,
    required this.currencyCode,
    required this.accountName,
    required this.canWithdraw,
    required this.cardBg,
    required this.borderColor,
    required this.dividerColor,
    required this.inputFill,
    required this.surfaceColor,
    required this.titleColor,
    required this.mutedColor,
    required this.isDark,
    required this.onToggleWithdraw,
    required this.onAccountChanged,
    required this.onSetWithdrawAmount,
    required this.onWithdrawTextChanged,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => onToggleWithdraw(!withdrawEnabled),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Retirar / Depositar al cierre',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Transfiere la recaudación a Banco o Yape y deja solo tu sencillo.',
                          style: TextStyle(fontSize: 11, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: withdrawEnabled,
                    onChanged: onToggleWithdraw,
                    activeTrackColor: AppColors.teal,
                    activeThumbColor: Colors.white,
                    inactiveTrackColor:
                        isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
                    inactiveThumbColor: Colors.white,
                    trackOutlineColor: WidgetStateProperty.all(
                      Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (withdrawEnabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(height: 12, color: dividerColor),
                  const SizedBox(height: 6),
                  closeShiftFieldLabel('Cuenta destino', color: titleColor),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: inputFill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: withdrawToAccountId,
                        isExpanded: true,
                        dropdownColor: surfaceColor,
                        items:
                            destinationAccounts.map((acc) {
                              final bal =
                                  (acc['balance'] as num?)?.toDouble() ?? 0.0;
                              final code =
                                  acc['currency_code'] as String? ?? 'PEN';
                              return DropdownMenuItem<String>(
                                value: acc['id'] as String?,
                                child: Text(
                                  '${acc['name'] ?? ''} (${FinancialCurrencyUtils.formatAmount(bal, currencyCode: code)})',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: titleColor,
                                    fontFeatures: AppColors.tabularFigures,
                                  ),
                                ),
                              );
                            }).toList(),
                        onChanged: onAccountChanged,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        closeShiftFieldLabel(
                          'Monto a retirar',
                          color: titleColor,
                        ),
                        if (actualParsed != null && actualParsed! > 0)
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              CloseShiftQuickFillChip(
                                label: 'Todo',
                                onTap:
                                    () => onSetWithdrawAmount(actualParsed!),
                              ),
                              if (actualParsed! > 100)
                                CloseShiftQuickFillChip(
                                  label: 'Dejar S/ 100',
                                  onTap:
                                      () => onSetWithdrawAmount(
                                        actualParsed! - 100,
                                      ),
                                ),
                              if (actualParsed! > 200)
                                CloseShiftQuickFillChip(
                                  label: 'Dejar S/ 200',
                                  onTap:
                                      () => onSetWithdrawAmount(
                                        actualParsed! - 200,
                                      ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: withdrawCtrl,
                    onChanged: (_) => onWithdrawTextChanged(),
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppColors.tabularFigures,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: closeShiftInputDecoration(
                      context,
                      prefixText:
                          '${FinancialCurrencyUtils.formatSymbol(currencyCode)} ',
                      hintText: '0.00',
                    ),
                    validator: (v) {
                      if (!canWithdraw || !withdrawEnabled) return null;
                      final text = v?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'Ingresa el monto a retirar o desactiva el retiro';
                      }
                      final parsed = double.tryParse(text.replaceAll(',', '.'));
                      if (parsed == null || parsed <= 0) {
                        return 'Ingresa un monto mayor a 0';
                      }
                      final actual = actualParsed ?? 0.0;
                      if (parsed > actual + 0.001) {
                        return 'No puedes retirar más del efectivo contado';
                      }
                      return null;
                    },
                  ),
                  if (remainingInCaja != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successBg(context),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.successBorder(context),
                        ),
                      ),
                      child: Text(
                        'Quedará en $accountName para el próximo turno: ${formatAmount(remainingInCaja!)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successText(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
