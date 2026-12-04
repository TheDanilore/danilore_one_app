import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entry_form/inventory_entry_form_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entry_form/inventory_entry_form_state.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/form/components/entry_form_section_card.dart';

/// Tarjeta de configuración financiera y modalidad de pago (Contado, Crédito, Ajuste).
class EntryFormFinanceCard extends StatelessWidget {
  final InventoryEntryFormState state;
  final InventoryEntryFormCubit cubit;

  const EntryFormFinanceCard({
    super.key,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final isCredit = state.paymentMode == 'CRÉDITO';
    final selectedAcc =
        state.accounts
            .where((a) => a.id == state.selectedAccountId)
            .firstOrNull;
    final selectedAccId = selectedAcc?.id;

    final isCaja = selectedAcc?.type.toUpperCase() == 'CAJA';
    final hasOpenShift =
        selectedAccId != null &&
        state.activeShiftsByAccount.containsKey(selectedAccId);

    final totalAmount = state.items.fold<double>(
      0.0,
      (sum, item) => sum + (item.quantity * item.unitCost),
    );
    final isInsufficientBalance =
        selectedAcc != null &&
        state.items.isNotEmpty &&
        selectedAcc.balance < totalAmount;

    final surfaceColor = AppColors.surf(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final inputFill = AppColors.inputFill(context);

    final creditAccent =
        isDark ? const Color(0xFFC084FC) : Colors.purple.shade600;
    final creditBg =
        isDark ? Colors.purple.withValues(alpha: 0.14) : Colors.purple.shade50;
    final creditBorder =
        isDark ? Colors.purple.withValues(alpha: 0.38) : Colors.purple.shade200;

    return EntryFormSectionCard(
      highlightColor: isCredit ? creditBg : surfaceColor,
      borderColor: isCredit ? creditBorder : borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EntryFormSectionTitle(
            icon: Icons.payments_rounded,
            title: 'Modo de pago',
            iconColor:
                isCredit ? creditAccent : AppColors.brandPrimarySoft(context),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'CONTADO', label: Text('Contado')),
                ButtonSegment(value: 'CRÉDITO', label: Text('Crédito')),
                ButtonSegment(value: 'AJUSTE', label: Text('Ajuste')),
              ],
              selected: {state.paymentMode},
              onSelectionChanged: (selection) {
                AppFeedbackService.selectionClick();
                cubit.setPaymentMode(selection.first);
              },
              style: SegmentedButton.styleFrom(
                backgroundColor: surfaceColor,
                foregroundColor: mutedColor,
                selectedBackgroundColor:
                    isCredit ? creditAccent : AppColors.primary,
                selectedForegroundColor: Colors.white,
                side: BorderSide(color: borderColor),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child:
                state.paymentMode == 'CONTADO'
                    ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'acc_${selectedAccId}_${state.accounts.length}',
                            ),
                            initialValue: selectedAccId,
                            isExpanded: true,
                            dropdownColor: surfaceColor,
                            icon: Icon(
                              Icons.expand_more_rounded,
                              color: mutedColor,
                            ),
                            decoration: entryFormDropdownDecoration(
                              'Cuenta a debitar',
                              icon: Icons.account_balance_wallet_rounded,
                            ).copyWith(
                              fillColor: inputFill,
                              labelStyle: TextStyle(
                                color: mutedColor,
                                fontSize: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: borderColor),
                              ),
                            ),
                            hint: Text(
                              'Seleccione cuenta a debitar',
                              style: TextStyle(
                                color: AppColors.txtMuted(context),
                                fontSize: 14,
                              ),
                            ),
                            items:
                                state.accounts.map((acc) {
                                  final fmtBal =
                                      FinancialCurrencyUtils.formatAmount(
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
                            onChanged: cubit.setAccount,
                            validator: (val) {
                              if (state.paymentMode == 'CONTADO') {
                                if (val == null || val.isEmpty) {
                                  return 'Seleccione la cuenta a debitar';
                                }
                                final acc =
                                    state.accounts
                                        .where((a) => a.id == val)
                                        .firstOrNull;
                                if (acc != null &&
                                    acc.type.toUpperCase() == 'CAJA' &&
                                    !state.activeShiftsByAccount.containsKey(
                                      acc.id,
                                    )) {
                                  return 'La caja seleccionada no tiene un turno abierto';
                                }
                              }
                              return null;
                            },
                          ),
                          if (selectedAcc != null &&
                              isCaja &&
                              state.shiftsLoadFailed) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.dangerBg(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.dangerBorder(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.wifi_off_rounded,
                                    color: AppColors.dangerText(context),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'No se pudo verificar el turno de caja por falta de conexión.',
                                      style: TextStyle(
                                        color: AppColors.dangerText(context),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => cubit.refreshCashShifts(),
                                    child: const Text('Reintentar'),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (selectedAcc != null &&
                              isCaja &&
                              !hasOpenShift) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.warningBg(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.warningBorder(context),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: AppColors.warningText(context),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Caja sin turno abierto ("${selectedAcc.name}")',
                                          style: TextStyle(
                                            color: AppColors.warningText(
                                              context,
                                            ),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Debes abrir un turno de caja para registrar pagos al contado.',
                                          style: TextStyle(
                                            color: mutedColor,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Refrescar estado de turnos',
                                    icon: Icon(
                                      Icons.refresh_rounded,
                                      size: 18,
                                      color: AppColors.warningText(context),
                                    ),
                                    onPressed: () => cubit.refreshCashShifts(),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (selectedAcc != null &&
                              isCaja &&
                              hasOpenShift) ...[
                            const SizedBox(height: 10),
                            Container(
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
                                      'Turno POS activo: el monto se descontará de ${selectedAcc.name} y se reflejará en el cierre de este turno.',
                                      style: TextStyle(
                                        color: AppColors.successText(context),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (isInsufficientBalance) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.dangerBg(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.dangerBorder(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.dangerText(context),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Saldo insuficiente en "${selectedAcc.name}". Disponible: ${FinancialCurrencyUtils.formatAmount(selectedAcc.balance, currencyCode: selectedAcc.currencyCode)} · Requerido: ${FinancialCurrencyUtils.formatAmount(totalAmount, currencyCode: selectedAcc.currencyCode)}',
                                      style: TextStyle(
                                        color: AppColors.dangerText(context),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                        fontFeatures: AppColors.tabularFigures,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                    : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
