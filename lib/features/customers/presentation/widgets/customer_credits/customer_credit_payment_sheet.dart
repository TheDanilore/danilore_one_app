import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_modal_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/register_payment/register_payment_cubit.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/register_payment/register_payment_state.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';

class CustomerCreditPaymentSheet extends StatelessWidget {
  final VoidCallback onSaved;
  final CustomerCreditEntity account;
  final SaveCustomerPaymentCallback onSavePayment;

  const CustomerCreditPaymentSheet({
    super.key,
    required this.onSaved,
    required this.account,
    required this.onSavePayment,
  });

  static Future<bool?> show(
    BuildContext context, {
    required CustomerCreditEntity account,
    required VoidCallback onSaved,
    required SaveCustomerPaymentCallback onSavePayment,
  }) {
    return AdaptiveModalSheet.show<bool>(
      context,
      maxWidth: 540,
      builder:
          (_) => CustomerCreditPaymentSheet(
            account: account,
            onSaved: onSaved,
            onSavePayment: onSavePayment,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (context) =>
              GetIt.I<RegisterPaymentCubit>()
                ..loadInitialData(account.effectiveCustomerId),
      child: _RegisterPaymentModalView(
        account: account,
        onSaved: onSaved,
        onSavePayment: onSavePayment,
      ),
    );
  }
}

class _RegisterPaymentModalView extends StatefulWidget {
  final VoidCallback onSaved;
  final CustomerCreditEntity account;
  final SaveCustomerPaymentCallback onSavePayment;

  const _RegisterPaymentModalView({
    required this.onSaved,
    required this.account,
    required this.onSavePayment,
  });

  @override
  State<_RegisterPaymentModalView> createState() =>
      _RegisterPaymentModalViewState();
}

class _RegisterPaymentModalViewState extends State<_RegisterPaymentModalView> {
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double _pendingOf(OrderEntity order) {
    return (order.totalAmount - order.amountPaid).clamp(0.0, double.infinity);
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'CAJA':
        return Icons.point_of_sale_rounded;
      case 'BANCO':
        return Icons.account_balance_rounded;
      case 'DIGITAL':
        return Icons.smartphone_rounded;
      default:
        return Icons.wallet_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegisterPaymentCubit, RegisterPaymentState>(
      builder: (context, state) {
        final cubit = context.read<RegisterPaymentCubit>();
        final mediaQuery = MediaQuery.of(context);
        final isMobile = !AdaptiveModalSheet.isDialogMode(context);
        final bottomInset = mediaQuery.viewInsets.bottom;
        final debt = widget.account.currentDebt;
        final hasDebt = debt > 0;
        final bool cajaSinTurno =
            state.selectedAccount != null &&
            state.selectedAccount!.type == 'CAJA' &&
            state.shiftStatus != CustomerPaymentShiftStatus.open;

        final isSubmitDisabled =
            state.isSaving ||
            !hasDebt ||
            state.selectedAccount == null ||
            cajaSinTurno ||
            state.amountError != null ||
            _amountCtrl.text.trim().isEmpty;

        return BlocListener<RegisterPaymentCubit, RegisterPaymentState>(
          listenWhen:
              (previous, current) =>
                  previous.isSuccess != current.isSuccess ||
                  previous.errorMessage != current.errorMessage,
          listener: (context, state) {
            if (state.isSuccess) {
              widget.onSaved();
              Navigator.pop(context, true);
              AppSnackbar.showMessenger(
                ScaffoldMessenger.of(context),
                message: 'Pago registrado correctamente.',
                type: SnackbarType.success,
              );
            } else if (state.errorMessage != null) {
              AppSnackbar.showMessenger(
                ScaffoldMessenger.of(context),
                message: state.errorMessage!,
                type: SnackbarType.error,
              );
              cubit.clearErrorMessage();
            }
          },
          child: _buildContent(
            context,
            state,
            cubit,
            isMobile,
            bottomInset,
            debt,
            hasDebt,
            isSubmitDisabled,
            cajaSinTurno,
          ),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    RegisterPaymentState state,
    RegisterPaymentCubit cubit,
    bool isMobile,
    double bottomInset,
    double debt,
    bool hasDebt,
    bool isSubmitDisabled,
    bool cajaSinTurno,
  ) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final successTone = isDark ? AppColors.darkSuccessText : AppColors.success;
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;
    final warningTone =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, isMobile ? 8 : 24, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: successTone.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.payments_rounded,
                  color: successTone,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registrar Abono / Pago',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    Text(
                      'Selecciona el modo de aplicación y la cuenta de destino',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.txtMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: state.isSaving ? null : () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: AppColors.txtMuted(context),
                ),
                splashRadius: 20,
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Tarjeta Deuda Actual
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (hasDebt ? dangerTone : successTone).withValues(
                alpha: isDark ? 0.15 : 0.08,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (hasDebt ? dangerTone : successTone).withValues(
                  alpha: 0.3,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      hasDebt
                          ? Icons.account_balance_wallet_rounded
                          : Icons.check_circle_rounded,
                      color: hasDebt ? dangerTone : successTone,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasDebt ? 'Deuda actual:' : 'Deuda saldada:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: hasDebt ? dangerTone : successTone,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  'S/ ${debt.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: hasDebt ? dangerTone : successTone,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          // Selección de Aplicación (A cuenta global o a pedido específico)
          Text(
            'Aplicar abono a',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 6),

          if (state.isLoading)
            const SizedBox(
              height: 40,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (state.loadingError != null)
            Text(
              state.loadingError!,
              style: TextStyle(color: dangerTone, fontSize: 13),
            )
          else ...[
            _OrderSelectionTile(
              label: 'Deuda Global (Abono a la cuenta)',
              sublabel: 'Reduce la deuda total del cliente',
              isSelected: state.selectedOrder == null,
              onTap: () {
                HapticFeedback.selectionClick();
                final val = debt.toStringAsFixed(2);
                _amountCtrl.text = val;
                cubit.selectOrder(null, debt, val);
                cubit.validateAmount(val, debt);
              },
            ),
            ...state.pendingOrders.map((order) {
              final pending = _pendingOf(order);
              final isPartial = order.paymentStatus == 'PARTIAL';
              final shortId = order.id.split('-').first;
              final pointsEarned = order.pointsEarned;

              return _OrderSelectionTile(
                label: 'Pedido #$shortId',
                sublabel:
                    isPartial
                        ? 'Pago parcial · Pendiente S/ ${pending.toStringAsFixed(2)}'
                        : 'Sin cobrar · S/ ${pending.toStringAsFixed(2)}',
                pointsEarned: pointsEarned > 0 ? pointsEarned : null,
                isSelected: state.selectedOrder?.id == order.id,
                onTap: () {
                  HapticFeedback.selectionClick();
                  final val = pending.toStringAsFixed(2);
                  _amountCtrl.text = val;
                  cubit.selectOrder(order, pending, val);
                  cubit.validateAmount(val, pending);
                },
              );
            }),
          ],

          const SizedBox(height: 16),
          // Chips de Montos Rápidos
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuickAmountChip(
                label: 'Deuda Total (S/ ${debt.toStringAsFixed(2)})',
                isSelected: state.selectedQuickChip == 'TOTAL',
                onTap: () {
                  HapticFeedback.selectionClick();
                  cubit.selectQuickAmount(debt, 'TOTAL', debt);
                  _amountCtrl.text = debt.toStringAsFixed(2);
                },
              ),
              if (debt >= 20)
                _QuickAmountChip(
                  label: '50% (S/ ${(debt / 2).toStringAsFixed(2)})',
                  isSelected: state.selectedQuickChip == '50%',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    cubit.selectQuickAmount(debt / 2, '50%', debt);
                    _amountCtrl.text = (debt / 2).toStringAsFixed(2);
                  },
                ),
            ],
          ),

          const SizedBox(height: 16),
          // Campo Monto
          Text(
            'Monto a abonar (S/)',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              color: AppColors.txtPrimary(context),
              fontWeight: FontWeight.w700,
              fontFeatures: AppColors.tabularFigures,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
            onChanged: (val) {
              final maxDebt =
                  state.selectedOrder != null
                      ? _pendingOf(state.selectedOrder!)
                      : debt;
              cubit.validateAmount(val.trim(), maxDebt);
            },
            decoration: InputDecoration(
              hintText: '0.00',
              hintStyle: TextStyle(color: AppColors.txtMuted(context)),
              prefixIcon: Icon(
                Icons.attach_money_rounded,
                size: 20,
                color: AppColors.txtMuted(context),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.brd(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: brand, width: 1.5),
              ),
              filled: true,
              fillColor: AppColors.surfElevated(context),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
          if (state.amountError != null) ...[
            const SizedBox(height: 6),
            Text(
              state.amountError!,
              style: TextStyle(
                color: dangerTone,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 16),
          // Cuenta de Destino
          Text(
            'Cuenta de destino (Caja / Banco)',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          if (state.isLoading && state.accounts.isEmpty)
            const SizedBox(
              height: 44,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (state.accounts.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: dangerTone.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(12),
                color: dangerTone.withValues(alpha: isDark ? 0.15 : 0.08),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: dangerTone,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No hay cuentas de caja o banco activas disponibles.',
                      style: TextStyle(
                        fontSize: 12,
                        color: dangerTone,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(
                  color:
                      state.selectedAccount == null
                          ? dangerTone.withValues(alpha: 0.5)
                          : AppColors.brd(context),
                ),
                borderRadius: BorderRadius.circular(12),
                color: AppColors.surfElevated(context),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<FinancialAccountEntity>(
                  value: state.selectedAccount,
                  dropdownColor: AppColors.surf(context),
                  hint: Text(
                    'Seleccionar cuenta (Caja / Banco)...',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.txtMuted(context),
                    ),
                  ),
                  isExpanded: true,
                  items:
                      state.accounts.map((acc) {
                        final type = acc.type;
                        return DropdownMenuItem<FinancialAccountEntity>(
                          value: acc,
                          child: Row(
                            children: [
                              Icon(
                                _getIconForType(type),
                                size: 18,
                                color: brand,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                acc.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.txtPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                  onChanged: (val) {
                    if (val != null) cubit.selectAccount(val);
                  },
                ),
              ),
            ),
            if (state.selectedAccount == null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  'Obligatorio: Selecciona la cuenta donde ingresa el dinero',
                  style: TextStyle(
                    fontSize: 11,
                    color: dangerTone,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],

          // Alerta de Turno Abierto, Verificando, Error o Cerrado
          if (state.selectedAccount != null &&
              state.selectedAccount!.type == 'CAJA') ...[
            const SizedBox(height: 8),
            if (state.shiftStatus == CustomerPaymentShiftStatus.loading)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfElevated(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.brd(context)),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Verificando turno de caja...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.txtSecondary(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else if (state.shiftStatus == CustomerPaymentShiftStatus.error)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(
                    alpha: isDark ? 0.16 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 16, color: warningTone),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.shiftErrorMessage ??
                            'No se pudo validar el turno de caja.',
                        style: TextStyle(
                          fontSize: 12,
                          color: warningTone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed:
                          () =>
                              cubit.checkActiveShift(state.selectedAccount!.id),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: warningTone,
                      ),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              )
            else if (state.shiftStatus == CustomerPaymentShiftStatus.open &&
                state.activeShift != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: successTone.withValues(alpha: isDark ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: successTone.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: successTone,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Turno abierto · Se registrará en la caja activa',
                        style: TextStyle(
                          fontSize: 12,
                          color: successTone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: dangerTone.withValues(alpha: isDark ? 0.16 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: dangerTone.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: dangerTone,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'La cuenta Caja no tiene un turno abierto. Abre el turno primero.',
                        style: TextStyle(
                          fontSize: 12,
                          color: dangerTone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          const SizedBox(height: 16),
          // Notas Opcionales
          Text(
            'Notas / Referencia (opcional)',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            style: TextStyle(color: AppColors.txtPrimary(context)),
            decoration: InputDecoration(
              hintText: 'Ej. Pago del pedido #123, depósito bcp...',
              hintStyle: TextStyle(color: AppColors.txtMuted(context)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.brd(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: brand, width: 1.5),
              ),
              filled: true,
              fillColor: AppColors.surfElevated(context),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),

          const SizedBox(height: 24),
          // Acciones
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: state.isSaving ? null : () => Navigator.pop(context),
                child: Text(
                  'Cancelar',
                  style: TextStyle(
                    color: AppColors.txtSecondary(context),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed:
                    isSubmitDisabled
                        ? null
                        : () {
                          HapticFeedback.lightImpact();
                          cubit.submitPayment(
                            debt: debt,
                            onSavePayment: widget.onSavePayment,
                            notesText: _notesCtrl.text,
                          );
                        },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  disabledBackgroundColor: AppColors.brd(context),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child:
                    state.isSaving
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Confirmar pago',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderSelectionTile extends StatelessWidget {
  final String label;
  final String sublabel;
  final int? pointsEarned;
  final bool isSelected;
  final VoidCallback onTap;

  const _OrderSelectionTile({
    required this.label,
    required this.sublabel,
    this.pointsEarned,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final warningTone =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? brand.withValues(alpha: isDark ? 0.18 : 0.09)
                  : AppColors.surfElevated(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? brand : AppColors.brd(context),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected ? brand : AppColors.txtMuted(context),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isSelected ? brand : AppColors.txtPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sublabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? brand : AppColors.txtMuted(context),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            if (pointsEarned != null && pointsEarned! > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(
                    alpha: isDark ? 0.16 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.stars_rounded, color: warningTone, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '+$pointsEarned pts',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: warningTone,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickAmountChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final successTone = isDark ? AppColors.darkSuccessText : AppColors.success;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.success : AppColors.surfElevated(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? successTone : AppColors.brd(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : AppColors.txtSecondary(context),
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ),
    );
  }
}
