import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_state.dart';

class OpenShiftSheet {
  /// Muestra un Dialog centrado en desktop y un BottomSheet en mobile.
  static Future<bool?> show(
    BuildContext context, {
    required List<Map<String, dynamic>> accounts,
    bool canAdjustBalance = true,
    bool showAccountBalance = true,
  }) {
    final cashShiftsCubit = context.read<CashShiftsCubit>();
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    final content = _OpenShiftContent(
      accounts: accounts,
      canAdjustBalance: canAdjustBalance,
      showAccountBalance: showAccountBalance,
    );

    if (isDesktop) {
      return showDialog<bool>(
        context: context,
        useRootNavigator: true,
        barrierColor: Colors.black54,
        builder:
            (dialogCtx) => BlocProvider.value(
              value: cashShiftsCubit,
              child: Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 60,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 480,
                    maxHeight: MediaQuery.sizeOf(dialogCtx).height * 0.9,
                  ),
                  child: content,
                ),
              ),
            ),
      );
    }

    return showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (sheetCtx) => BlocProvider.value(
            value: cashShiftsCubit,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.9,
              ),
              child: content,
            ),
          ),
    );
  }
}

class _OpenShiftContent extends StatefulWidget {
  final List<Map<String, dynamic>> accounts;

  /// Controla si el campo inicia prellenado con el saldo del último cierre
  /// (Admin/Tesorería) o vacío para conteo físico consciente (Cajero).
  final bool canAdjustBalance;
  final bool showAccountBalance;

  const _OpenShiftContent({
    required this.accounts,
    this.canAdjustBalance = true,
    this.showAccountBalance = true,
  });

  @override
  State<_OpenShiftContent> createState() => _OpenShiftContentState();
}

class _OpenShiftContentState extends State<_OpenShiftContent> {
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    if (widget.accounts.isNotEmpty) {
      _selectedAccountId = widget.accounts.first['id'] as String?;
      _prefillBalanceForAccount(_selectedAccountId);
    }
  }

  Map<String, dynamic>? get _selectedAccount {
    if (_selectedAccountId == null) return null;
    for (final a in widget.accounts) {
      if (a['id'] == _selectedAccountId) return a;
    }
    return null;
  }

  double get _selectedBalance =>
      (_selectedAccount?['balance'] as num?)?.toDouble() ?? 0.0;

  String get _selectedCurrency =>
      (_selectedAccount?['currency_code'] as String?) ?? 'PEN';

  double? get _enteredAmount {
    final clean = _amountCtrl.text.trim().replaceAll(',', '.');
    return double.tryParse(clean);
  }

  void _prefillBalanceForAccount(String? accountId) {
    if (accountId == null) return;
    if (!widget.canAdjustBalance || !widget.showAccountBalance) {
      _amountCtrl.text = '';
      return;
    }
    final acc = widget.accounts.firstWhere(
      (a) => a['id'] == accountId,
      orElse: () => <String, dynamic>{},
    );
    final bal = (acc['balance'] as num?)?.toDouble() ?? 0.0;
    final clamped = bal < 0 ? 0.0 : bal;
    _amountCtrl.text = clamped.toStringAsFixed(2);
  }

  void _setOpeningAmount(double value) {
    final clamped = value < 0 ? 0.0 : value;
    final text = clamped.toStringAsFixed(2);
    _amountCtrl.text = text;
    _amountCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate() || _selectedAccountId == null) {
      return;
    }

    final sanitized = _amountCtrl.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(sanitized) ?? 0.0;
    final hasDiff =
        widget.showAccountBalance && (amount - _selectedBalance).abs() >= 0.01;
    final rawNote = _notesCtrl.text.trim();

    context.read<CashShiftsCubit>().openShift(
      _selectedAccountId!,
      amount,
      notes: rawNote.isNotEmpty ? rawNote : null,
      reconcileBalance: hasDiff,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;
    final bottomInset =
        isDesktop ? 0.0 : MediaQuery.viewInsetsOf(context).bottom;
    final surfaceColor = AppColors.surf(context);
    final cardBg = AppColors.surfSubtle(context);
    final inputFill = AppColors.inputFill(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final borderColor = AppColors.brd(context);
    final dividerColor = AppColors.dividerColor(context);

    final entered = _enteredAmount;
    final currentBal = _selectedBalance;
    final diff = entered != null ? entered - currentBal : 0.0;
    final hasGap =
        widget.showAccountBalance && entered != null && diff.abs() >= 0.01;
    final isExactMatch =
        widget.showAccountBalance && entered != null && diff.abs() < 0.01;
    final requiresNote = hasGap;

    final fmtCurrent = FinancialCurrencyUtils.formatAmount(
      currentBal,
      currencyCode: _selectedCurrency,
    );
    final fmtDiff = FinancialCurrencyUtils.formatAmount(
      diff.abs(),
      currencyCode: _selectedCurrency,
    );
    final fmtEntered = FinancialCurrencyUtils.formatAmount(
      entered ?? 0.0,
      currencyCode: _selectedCurrency,
    );
    final currencySymbol = FinancialCurrencyUtils.formatSymbol(
      _selectedCurrency,
    );

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius:
            isDesktop
                ? BorderRadius.circular(20)
                : const BorderRadius.vertical(top: Radius.circular(20)),
        border: isDesktop ? Border.all(color: borderColor) : null,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── 1. Header fijo ───────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(20, isDesktop ? 18 : 10, 14, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isDesktop)
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.txtMuted(
                            context,
                          ).withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.successBg(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_open_rounded,
                          color: AppColors.successText(context),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Abrir turno de caja',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17.5,
                            color: titleColor,
                          ),
                        ),
                      ),
                      if (isDesktop)
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: mutedColor,
                          tooltip: 'Cerrar',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: dividerColor),

            // ── 2. Cuerpo scrollable ─────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.accounts.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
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
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No hay cuentas de tipo CAJA disponibles para abrir turno.',
                                style: TextStyle(
                                  color: AppColors.dangerText(context),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.accounts.length == 1)
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.teal.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      Icons.point_of_sale_rounded,
                                      size: 17,
                                      color: AppColors.tealText(context),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${widget.accounts.first['name'] ?? ''}',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: titleColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.chipBg(context),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Caja física',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedAccountId,
                                  isExpanded: true,
                                  isDense: true,
                                  dropdownColor: surfaceColor,
                                  items:
                                      widget.accounts.map((a) {
                                        return DropdownMenuItem<String>(
                                          value: a['id'] as String?,
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.point_of_sale_rounded,
                                                size: 16,
                                                color: AppColors.tealText(
                                                  context,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${a['name'] ?? ''}',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: titleColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() {
                                      _selectedAccountId = v;
                                      _prefillBalanceForAccount(v);
                                    });
                                  },
                                ),
                              ),
                            if (widget.showAccountBalance) ...[
                              Divider(height: 18, color: dividerColor),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Último cierre en caja',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    fmtCurrent,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _fieldLabel(
                            'Efectivo inicial contado ($currencySymbol)',
                            color: titleColor,
                          ),
                          if (widget.showAccountBalance &&
                              currentBal >= 0 &&
                              (entered == null || diff.abs() >= 0.01))
                            InkWell(
                              onTap: () => _setOpeningAmount(currentBal),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.teal.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.teal.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  widget.canAdjustBalance
                                      ? 'Usar último cierre ($fmtCurrent)'
                                      : 'Confirmar ($fmtCurrent)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandPrimarySoft(context),
                                    fontFeatures: AppColors.tabularFigures,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextFormField(
                      controller: _amountCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        prefixText: '$currencySymbol ',
                        prefixStyle: TextStyle(
                          color: mutedColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          color: AppColors.txtMuted(context),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        filled: true,
                        fillColor: inputFill,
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
                          borderSide: const BorderSide(
                            color: AppColors.teal,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (v) {
                        final text = v?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Ingresa un monto de apertura';
                        }
                        final parsed = double.tryParse(
                          text.replaceAll(',', '.'),
                        );
                        if (parsed == null) {
                          return 'Monto inválido (ej. 50.00)';
                        }
                        if (parsed < 0) return 'El monto no puede ser negativo';
                        return null;
                      },
                    ),

                    if (widget.accounts.isNotEmpty && isExactMatch) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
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
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 16,
                              color: AppColors.successText(context),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Coincide con el último cierre',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.successText(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (widget.accounts.isNotEmpty && hasGap) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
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
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    diff > 0
                                        ? 'Sobrante en apertura (+$fmtDiff)'
                                        : 'Faltante en apertura (-$fmtDiff)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.warningText(context),
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'El turno y la caja iniciarán en $fmtEntered con un ajuste auditado.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.warningText(context),
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    _fieldLabel(
                      requiresNote
                          ? 'Motivo de la diferencia *'
                          : 'Observaciones (opcional)',
                      color:
                          requiresNote
                              ? AppColors.warningText(context)
                              : titleColor,
                    ),
                    TextFormField(
                      controller: _notesCtrl,
                      style: TextStyle(color: titleColor),
                      maxLines: 2,
                      maxLength: 250,
                      textCapitalization: TextCapitalization.sentences,
                      buildCounter:
                          (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                      decoration: InputDecoration(
                        hintText:
                            requiresNote
                                ? 'Ej. Faltaban S/ 0.20 en monedas al contar el cajón'
                                : 'Ej. Fondo recibido en billetes y monedas...',
                        hintStyle: TextStyle(
                          color: AppColors.txtMuted(context),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        filled: true,
                        fillColor: inputFill,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color:
                                requiresNote
                                    ? AppColors.warningBorder(context)
                                    : borderColor,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.teal,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (requiresNote) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Indica el motivo de la diferencia al abrir caja';
                          }
                          if (trimmed.length < 3) {
                            return 'Ingresa una breve explicación del motivo';
                          }
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),

            // ── 3. Footer sticky siempre visible ─────────────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(top: BorderSide(color: dividerColor)),
                borderRadius:
                    isDesktop
                        ? const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        )
                        : BorderRadius.zero,
              ),
              child: SizedBox(
                width: double.infinity,
                child: BlocConsumer<CashShiftsCubit, CashShiftsState>(
                  listenWhen:
                      (previous, current) =>
                          previous.isLoading && !current.isLoading,
                  listener: (context, state) {
                    if (state.errorMessage.isNotEmpty) {
                      AppSnackbar.show(
                        context,
                        message: state.errorMessage,
                        type: SnackbarType.error,
                      );
                    } else {
                      AppSnackbar.show(
                        context,
                        message: 'Turno de caja abierto correctamente',
                        type: SnackbarType.success,
                      );
                      Navigator.pop(context, true);
                    }
                  },
                  builder: (context, state) {
                    return ElevatedButton(
                      onPressed:
                          (state.isLoading || widget.accounts.isEmpty)
                              ? null
                              : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child:
                          state.isLoading
                              ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                              : Text(
                                hasGap
                                    ? 'Abrir turno y ajustar'
                                    : 'Abrir turno',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _fieldLabel(String text, {required Color color}) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(
    text,
    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color),
  ),
);
