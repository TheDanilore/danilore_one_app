import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/app_config/domain/entities/currency_entity.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/financial/data/models/financial_account_model.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'po_form_section_widgets.dart';

class POFormPaymentSection extends StatelessWidget {
  final bool isEditing;
  final String paymentMode;
  final String paymentStatus;
  final String? selectedAccountId;
  final List<FinancialAccountModel> accounts;
  final Map<String, String> activeShiftsByAccount;
  final double totalAmount;
  final String currencyCode;
  final double exchangeRate;
  final String? creditWarningMessage;
  final void Function(String code, double rate) onCurrencyChanged;
  final ValueChanged<String> onPaymentModeChanged;
  final ValueChanged<String> onPaymentStatusChanged;
  final ValueChanged<String?> onAccountChanged;

  const POFormPaymentSection({
    super.key,
    required this.isEditing,
    required this.paymentMode,
    required this.paymentStatus,
    required this.selectedAccountId,
    required this.accounts,
    required this.activeShiftsByAccount,
    required this.totalAmount,
    required this.currencyCode,
    required this.exchangeRate,
    required this.creditWarningMessage,
    required this.onCurrencyChanged,
    required this.onPaymentModeChanged,
    required this.onPaymentStatusChanged,
    required this.onAccountChanged,
  });

  @override
  Widget build(BuildContext context) {
    final validAccountId =
        accounts.any((a) => a.id == selectedAccountId)
            ? selectedAccountId
            : null;
    final surfaceColor = AppColors.surf(context);
    final subtleBg = AppColors.surfSubtle(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final inputFill = AppColors.inputFill(context);

    InputDecoration adaptedDropdownDecoration(String label, IconData icon) {
      return poFormDropdownDecoration(label, icon: icon).copyWith(
        fillColor: inputFill,
        labelStyle: TextStyle(color: mutedColor, fontSize: 14),
        prefixIcon: Icon(icon, color: mutedColor, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
      );
    }

    return POFormSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const POFormSectionTitle(
            icon: Icons.payments_rounded,
            title: 'Condiciones de Pago',
          ),
          const SizedBox(height: 16),

          // Selector de Moneda de Compra
          Builder(
            builder: (context) {
              final activeCurrencies =
                  context.select<AppConfigCubit, List<CurrencyEntity>>(
                    (c) => c.activeCurrencies,
                  );
              if (activeCurrencies.length <= 1) return const SizedBox.shrink();

              final isForeign = currencyCode != 'PEN';

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: subtleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.currency_exchange_rounded,
                              size: 16,
                              color: AppColors.brandPrimarySoft(context),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Moneda de la Compra',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ),
                        if (isForeign)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warningBg(context),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.warningBorder(context),
                              ),
                            ),
                            child: Text(
                              'T.C: ${exchangeRate.toStringAsFixed(4)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.warningText(context),
                                fontFeatures: AppColors.tabularFigures,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children:
                          activeCurrencies.map((c) {
                            final isSel = currencyCode == c.code;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: InkWell(
                                  onTap: () {
                                    onCurrencyChanged(
                                      c.code,
                                      c.exchangeRateToTarget,
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          isSel
                                              ? AppColors.primary
                                              : surfaceColor,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color:
                                            isSel
                                                ? AppColors.primary
                                                : borderColor,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${c.symbol} ${c.code}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              isSel ? Colors.white : titleColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),

          DropdownButtonFormField<String>(
            key: ValueKey('mode_$paymentMode'),
            initialValue: paymentMode,
            isExpanded: true,
            dropdownColor: surfaceColor,
            icon: Icon(Icons.expand_more_rounded, color: mutedColor),
            decoration: adaptedDropdownDecoration(
              'Modo de Pago',
              Icons.money_rounded,
            ),
            items: [
              DropdownMenuItem(
                value: 'EFECTIVO',
                child: Text(
                  'Efectivo',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'TARJETA',
                child: Text(
                  'Tarjeta / Transferencia',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
              ),
              DropdownMenuItem(
                value: 'CRÉDITO',
                child: Text(
                  'Línea de Crédito',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandPrimarySoft(context),
                  ),
                ),
              ),
            ],
            onChanged: (v) {
              if (v != null) {
                onPaymentModeChanged(v);
              }
            },
          ),
          const SizedBox(height: 16),
          if (isEditing) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.infoBg(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.infoBorder(context)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.infoText(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Estado de pago: PENDIENTE. Los abonos y pagos se gestionan desde el detalle de la orden.',
                      style: TextStyle(
                        fontSize: 12,
                        color: mutedColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (paymentMode != 'CRÉDITO') ...[
            DropdownButtonFormField<String>(
              key: ValueKey('status_$paymentStatus'),
              initialValue: paymentStatus,
              dropdownColor: surfaceColor,
              icon: Icon(Icons.expand_more_rounded, color: mutedColor),
              decoration: adaptedDropdownDecoration(
                'Estado del Pago',
                Icons.hourglass_top_rounded,
              ),
              items: [
                DropdownMenuItem(
                  value: 'PENDING',
                  child: Text(
                    'Pago Pendiente',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                ),
                DropdownMenuItem(
                  value: 'PAID',
                  child: Text(
                    'Pago Realizado / Adelantado',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.successText(context),
                    ),
                  ),
                ),
              ],
              onChanged: (v) {
                if (v != null) onPaymentStatusChanged(v);
              },
            ),
            if (paymentStatus == 'PAID') ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey('account_$validAccountId'),
                initialValue: validAccountId,
                isExpanded: true,
                dropdownColor: surfaceColor,
                icon: Icon(Icons.expand_more_rounded, color: mutedColor),
                decoration: adaptedDropdownDecoration(
                  'Cuenta Origen',
                  Icons.account_balance_wallet_rounded,
                ),
                items:
                    accounts.map((acc) {
                      final fmtBal = FinancialCurrencyUtils.formatAmount(
                        acc.balance,
                        currencyCode: acc.currencyCode,
                      );
                      return DropdownMenuItem(
                        value: acc.id,
                        child: Text(
                          '${acc.name} (Saldo: $fmtBal)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: titleColor,
                            fontFeatures: AppColors.tabularFigures,
                          ),
                        ),
                      );
                    }).toList(),
                onChanged: onAccountChanged,
              ),
              if (validAccountId != null) ...[
                Builder(
                  builder: (context) {
                    final selectedAcc = accounts.firstWhere(
                      (a) => a.id == validAccountId,
                      orElse: () => accounts.first,
                    );

                    final accType = selectedAcc.type;
                    final isCaja = accType == 'CAJA';
                    final hasOpenShift = activeShiftsByAccount.containsKey(
                      validAccountId,
                    );
                    final isInsufficientBalance =
                        selectedAcc.balance < totalAmount;

                    return Column(
                      children: [
                        if (isCaja && !hasOpenShift)
                          Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.warningBg(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.warningBorder(context),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.warningText(context),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Esta caja ("${selectedAcc.name}") no tiene un turno abierto. Debes abrir un turno de caja antes de registrar un pago realizado.',
                                    style: TextStyle(
                                      color: AppColors.warningText(context),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (isCaja && hasOpenShift)
                          Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successBg(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.successBorder(context),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.successText(context),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Turno POS activo: este pago se descontará de ${selectedAcc.name} y se reflejará en el cierre del turno actual.',
                                    style: TextStyle(
                                      color: AppColors.successText(context),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (isInsufficientBalance)
                          Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.dangerBg(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.dangerBorder(context),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.dangerText(context),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Saldo insuficiente en "${selectedAcc.name}". Disponible: ${FinancialCurrencyUtils.formatAmount(selectedAcc.balance, currencyCode: selectedAcc.currencyCode)} | Requerido: ${FinancialCurrencyUtils.formatAmount(totalAmount, currencyCode: selectedAcc.currencyCode)}',
                                    style: TextStyle(
                                      color: AppColors.dangerText(context),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ] else ...[
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoBg(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.infoBorder(context)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.credit_score_rounded,
                    color: AppColors.infoText(context),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Se utilizará la línea de crédito acordada con el proveedor.',
                      style: TextStyle(
                        color: AppColors.infoText(context),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (creditWarningMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerBg(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.dangerBorder(context)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.block_rounded,
                    color: AppColors.dangerText(context),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      creditWarningMessage!,
                      style: TextStyle(
                        color: AppColors.dangerText(context),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
