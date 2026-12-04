import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_confirm_dialog.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/shift_breakdown_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_state.dart';

class CloseShiftSheet {
  /// Muestra un Dialog centrado en desktop y un BottomSheet en mobile.
  static Future<bool?> show(
    BuildContext context, {
    required CashShiftEntity shift,
    required double expectedAmount,
    ShiftBreakdownEntity? breakdown,
    List<Map<String, dynamic>> destinationAccounts = const [],
    bool canViewTreasury = true,
    bool canWithdraw = true,
  }) {
    final cashShiftsCubit = context.read<CashShiftsCubit>();
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    final content = _CloseShiftContent(
      shift: shift,
      expectedAmount: expectedAmount,
      breakdown: breakdown,
      destinationAccounts: destinationAccounts,
      canViewTreasury: canViewTreasury,
      canWithdraw: canWithdraw,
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
                  horizontal: 40,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 520,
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
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.92,
              ),
              child: content,
            ),
          ),
    );
  }
}

class _CloseShiftContent extends StatefulWidget {
  final CashShiftEntity shift;
  final double expectedAmount;
  final ShiftBreakdownEntity? breakdown;
  final List<Map<String, dynamic>> destinationAccounts;
  final bool canViewTreasury;
  final bool canWithdraw;

  const _CloseShiftContent({
    required this.shift,
    required this.expectedAmount,
    this.breakdown,
    this.destinationAccounts = const [],
    this.canViewTreasury = true,
    this.canWithdraw = true,
  });

  @override
  State<_CloseShiftContent> createState() => _CloseShiftContentState();
}

class _CloseShiftContentState extends State<_CloseShiftContent> {
  final _actualCtrl = TextEditingController();
  final _withdrawCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  double? _actualParsed;
  double? _difference;
  bool _withdrawEnabled = false;
  String? _withdrawToAccountId;

  String get _currencyCode => widget.breakdown?.currencyCode ?? 'PEN';

  double? get _visibleAccountBalance =>
      widget.canViewTreasury ? widget.breakdown?.accountBalance : null;

  /// Monto esperado para reconciliación física real de la caja.
  /// Si hay visibilidad de tesorería y saldo contable real, ese saldo ya incluye
  /// fondos previos + movimientos del turno, evitando falsos sobrantes.
  double get _expectedForReconciliation =>
      _visibleAccountBalance ??
      widget.breakdown?.expectedClosing ??
      widget.expectedAmount;

  @override
  void initState() {
    super.initState();
    if (widget.canWithdraw && widget.destinationAccounts.isNotEmpty) {
      _withdrawToAccountId = widget.destinationAccounts.first['id'] as String?;
    }
  }

  void _setActualAmount(double value) {
    final clamped = value < 0 ? 0.0 : value;
    final text = clamped.toStringAsFixed(2);
    _actualCtrl.text = text;
    _actualCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
    _onAmountChanged(text);
  }

  void _onAmountChanged(String v) {
    final text = v.trim().replaceAll(',', '.');
    final actual = double.tryParse(text);
    setState(() {
      _actualParsed = actual;
      _difference = actual != null ? actual - _expectedForReconciliation : null;
    });
  }

  void _setWithdrawAmount(double value) {
    final clamped = value < 0 ? 0.0 : value;
    final text = clamped.toStringAsFixed(2);
    _withdrawCtrl.text = text;
    _withdrawCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
    setState(() {});
  }

  double get _parsedWithdrawAmount {
    if (!widget.canWithdraw || !_withdrawEnabled) return 0.0;
    final text = _withdrawCtrl.text.trim().replaceAll(',', '.');
    return double.tryParse(text) ?? 0.0;
  }

  String get _accountName {
    final shiftName = widget.shift.accountName?.trim() ?? '';
    if (shiftName.isNotEmpty) return shiftName;
    final breakdownName = widget.breakdown?.accountName.trim() ?? '';
    if (breakdownName.isNotEmpty) return breakdownName;
    return 'Caja';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final sanitized = _actualCtrl.text.trim().replaceAll(',', '.');
    final actual = double.tryParse(sanitized) ?? 0.0;
    final withdraw =
        (widget.canWithdraw && _withdrawEnabled) ? _parsedWithdrawAmount : 0.0;

    final expectedOrOpening =
        widget.canViewTreasury
            ? _expectedForReconciliation
            : (widget.breakdown?.openingAmount ?? widget.shift.openingAmount);

    if (actual < 0.01 && expectedOrOpening > 0.01) {
      final confirmed = await AppConfirmDialog.show(
        context,
        title: 'Cerrar caja en ${_fmt(0)}',
        message:
            'Estás cerrando $_accountName con ${_fmt(0)} en efectivo físico. Si confirmas, el saldo contable de esta caja quedará en ${_fmt(0)}. ¿Confirmas que el cajón está vacío?',
        confirmText: 'Sí, cerrar en ${_fmt(0)}',
        cancelText: 'Revisar monto',
        icon: Icons.warning_amber_rounded,
        confirmColor: AppColors.danger,
      );
      if (confirmed != true || !mounted) return;
    }

    context.read<CashShiftsCubit>().closeShift(
      widget.shift.id,
      actual,
      notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      reconcileBalance: true,
      withdrawAmount: withdraw,
      withdrawToAccountId: withdraw > 0 ? _withdrawToAccountId : null,
    );
  }

  @override
  void dispose() {
    _actualCtrl.dispose();
    _withdrawCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmt(double amount) =>
      FinancialCurrencyUtils.formatAmount(amount, currencyCode: _currencyCode);

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;
    final bottomInset =
        isDesktop ? 0.0 : MediaQuery.viewInsetsOf(context).bottom;
    final isDark = AppColors.isDark(context);
    final breakdown = widget.breakdown;
    final accountName = _accountName;
    final openingAmount =
        breakdown?.openingAmount ?? widget.shift.openingAmount;
    final accountBalance = _visibleAccountBalance;
    final expectedReal = _expectedForReconciliation;

    final shiftNet =
        breakdown != null
            ? (breakdown.totalIncomes -
                breakdown.totalExpenses +
                breakdown.netAdjustments)
            : (expectedReal - openingAmount);
    final hasLegacyOpeningGap =
        accountBalance != null &&
        ((accountBalance - shiftNet) - openingAmount).abs() >= 0.01;
    final preShiftBalance =
        hasLegacyOpeningGap ? (accountBalance - shiftNet) : openingAmount;

    final surfaceColor = AppColors.surf(context);
    final cardBg = AppColors.surfSubtle(context);
    final inputFill = AppColors.inputFill(context);
    final borderColor = AppColors.brd(context);
    final dividerColor = AppColors.dividerColor(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);

    final hasDifference = _difference != null && _difference!.abs() >= 0.01;
    final requiresNote = widget.canViewTreasury && hasDifference;
    final isShortage = _difference != null && _difference! < -0.009;

    final remainingInCaja =
        _actualParsed != null
            ? (_actualParsed! - _parsedWithdrawAmount).clamp(
              0.0,
              double.infinity,
            )
            : null;
    final showWithdrawSection =
        widget.canWithdraw && widget.destinationAccounts.isNotEmpty;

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
            // ── 1. Header fijo ────────────────────────────────────────────────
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
                          color: AppColors.dangerBg(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_clock_rounded,
                          color: AppColors.dangerText(context),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Cerrar turno de caja',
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

            // ── 2. Cuerpo scrollable ──────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Resumen adaptado al permiso financiero del usuario
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SummaryRow('Cuenta', accountName),
                          if (widget.shift.openedByName?.trim().isNotEmpty ==
                              true) ...[
                            const SizedBox(height: 6),
                            _SummaryRow(
                              'Abierto por',
                              widget.shift.openedByName!.trim(),
                            ),
                          ],
                          const SizedBox(height: 8),
                          if (!widget.canViewTreasury) ...[
                            _SummaryRow('Monto inicial', _fmt(openingAmount)),
                            const SizedBox(height: 10),
                            Text(
                              'Cuenta todo el efectivo físico del cajón (fondo inicial + ventas - egresos) e ingresa el total exacto para el arqueo.',
                              style: TextStyle(
                                fontSize: 12,
                                color: mutedColor,
                                height: 1.35,
                              ),
                            ),
                          ] else ...[
                            if (hasLegacyOpeningGap)
                              _SummaryRow(
                                'Saldo previo en caja',
                                _fmt(preShiftBalance),
                                subtitle:
                                    'Apertura registrada: ${_fmt(openingAmount)}',
                              )
                            else
                              _SummaryRow('Monto inicial', _fmt(openingAmount)),
                            if (breakdown != null) ...[
                              const SizedBox(height: 6),
                              _SummaryRow(
                                '+ Ingresos del turno',
                                '+ ${_fmt(breakdown.totalIncomes)}',
                                color:
                                    breakdown.totalIncomes > 0
                                        ? AppColors.successText(context)
                                        : mutedColor,
                              ),
                              const SizedBox(height: 6),
                              _SummaryRow(
                                '- Egresos del turno',
                                breakdown.totalExpenses > 0
                                    ? '- ${_fmt(breakdown.totalExpenses)}'
                                    : _fmt(0),
                                color:
                                    breakdown.totalExpenses > 0
                                        ? AppColors.dangerText(context)
                                        : mutedColor,
                              ),
                              if (breakdown.netAdjustments.abs() >= 0.01) ...[
                                const SizedBox(height: 6),
                                _SummaryRow(
                                  'Ajustes del turno',
                                  breakdown.netAdjustments >= 0
                                      ? '+ ${_fmt(breakdown.netAdjustments)}'
                                      : '- ${_fmt(breakdown.netAdjustments.abs())}',
                                  color: mutedColor,
                                ),
                              ],
                            ] else ...[
                              const SizedBox(height: 6),
                              _SummaryRow(
                                'Movimientos netos del turno',
                                shiftNet >= 0
                                    ? '+ ${_fmt(shiftNet)}'
                                    : '- ${_fmt(shiftNet.abs())}',
                                color:
                                    shiftNet > 0
                                        ? AppColors.successText(context)
                                        : (shiftNet < 0
                                            ? AppColors.dangerText(context)
                                            : mutedColor),
                              ),
                            ],
                            Divider(height: 18, color: dividerColor),
                            _SummaryRow(
                              'Efectivo esperado en caja',
                              expectedReal >= 0
                                  ? _fmt(expectedReal)
                                  : '- ${_fmt(expectedReal.abs())}',
                              isHighlight: true,
                              color:
                                  expectedReal < 0
                                      ? AppColors.dangerText(context)
                                      : AppColors.brandPrimarySoft(context),
                            ),
                            if (breakdown != null &&
                                breakdown.salesByMethod.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    breakdown.salesByMethod.map((m) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: Text(
                                          '${m.paymentMethod} (${m.transactions}): ${_fmt(m.totalAmount)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: mutedColor,
                                            fontFeatures:
                                                AppColors.tabularFigures,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo monto físico contado
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _fieldLabel(
                            'Monto Físico/Real contado',
                            color: titleColor,
                          ),
                          if (widget.canViewTreasury && expectedReal >= 0)
                            _QuickFillChip(
                              label: 'Usar esperado (${_fmt(expectedReal)})',
                              onTap: () => _setActualAmount(expectedReal),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _actualCtrl,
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
                      onChanged: _onAmountChanged,
                      decoration: _inputDecoration(
                        context,
                        prefixText:
                            '${FinancialCurrencyUtils.formatSymbol(_currencyCode)} ',
                        hintText: '0.00',
                        isLargeNumeric: true,
                      ),
                      validator: (v) {
                        final text = v?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Ingresa el monto físico en caja';
                        }
                        final parsed = double.tryParse(
                          text.replaceAll(',', '.'),
                        );
                        if (parsed == null) {
                          return 'Monto inválido (ej. 150.00)';
                        }
                        if (parsed < 0) {
                          return 'El monto físico no puede ser negativo';
                        }
                        return null;
                      },
                    ),

                    if (widget.canViewTreasury && _difference != null) ...[
                      const SizedBox(height: 10),
                      if (!hasDifference)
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
                                  'Cuadre exacto (${_fmt(0)})',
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
                        )
                      else
                        Container(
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
                                          ? '- ${_fmt(_difference!.abs())} (Faltante)'
                                          : '+ ${_fmt(_difference!)} (Sobrante)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color:
                                            isShortage
                                                ? AppColors.dangerText(context)
                                                : AppColors.warningText(
                                                  context,
                                                ),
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
                                                : AppColors.warningText(
                                                  context,
                                                ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],

                    // Retiro / Depósito al cierre (solo si tiene permiso financiero)
                    if (showWithdrawSection) ...[
                      const SizedBox(height: 14),
                      Material(
                        color: cardBg,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borderColor),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _withdrawEnabled = !_withdrawEnabled;
                                  if (!_withdrawEnabled) _withdrawCtrl.clear();
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: mutedColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Switch(
                                      value: _withdrawEnabled,
                                      onChanged: (v) {
                                        setState(() {
                                          _withdrawEnabled = v;
                                          if (!v) _withdrawCtrl.clear();
                                        });
                                      },
                                      activeTrackColor: AppColors.teal,
                                      activeThumbColor: Colors.white,
                                      inactiveTrackColor:
                                          isDark
                                              ? AppColors.darkBorder
                                              : const Color(0xFFE2E8F0),
                                      inactiveThumbColor: Colors.white,
                                      trackOutlineColor:
                                          WidgetStateProperty.all(
                                            Colors.transparent,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child:
                                  _withdrawEnabled
                                      ? Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          0,
                                          12,
                                          12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Divider(
                                              height: 12,
                                              color: dividerColor,
                                            ),
                                            const SizedBox(height: 6),
                                            _fieldLabel(
                                              'Cuenta destino',
                                              color: titleColor,
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: inputFill,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: borderColor,
                                                ),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  value: _withdrawToAccountId,
                                                  isExpanded: true,
                                                  dropdownColor: surfaceColor,
                                                  items:
                                                      widget.destinationAccounts.map((
                                                        acc,
                                                      ) {
                                                        final bal =
                                                            (acc['balance']
                                                                    as num?)
                                                                ?.toDouble() ??
                                                            0.0;
                                                        final code =
                                                            acc['currency_code']
                                                                as String? ??
                                                            'PEN';
                                                        return DropdownMenuItem<
                                                          String
                                                        >(
                                                          value:
                                                              acc['id']
                                                                  as String?,
                                                          child: Text(
                                                            '${acc['name'] ?? ''} (${FinancialCurrencyUtils.formatAmount(bal, currencyCode: code)})',
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: titleColor,
                                                              fontFeatures:
                                                                  AppColors
                                                                      .tabularFigures,
                                                            ),
                                                          ),
                                                        );
                                                      }).toList(),
                                                  onChanged:
                                                      (v) => setState(
                                                        () =>
                                                            _withdrawToAccountId =
                                                                v,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            SizedBox(
                                              width: double.infinity,
                                              child: Wrap(
                                                alignment:
                                                    WrapAlignment.spaceBetween,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                spacing: 8,
                                                runSpacing: 6,
                                                children: [
                                                  _fieldLabel(
                                                    'Monto a retirar',
                                                    color: titleColor,
                                                  ),
                                                  if (_actualParsed != null &&
                                                      _actualParsed! > 0)
                                                    Wrap(
                                                      spacing: 6,
                                                      runSpacing: 6,
                                                      children: [
                                                        _QuickFillChip(
                                                          label: 'Todo',
                                                          onTap:
                                                              () => _setWithdrawAmount(
                                                                _actualParsed!,
                                                              ),
                                                        ),
                                                        if (_actualParsed! >
                                                            100)
                                                          _QuickFillChip(
                                                            label:
                                                                'Dejar S/ 100',
                                                            onTap:
                                                                () => _setWithdrawAmount(
                                                                  _actualParsed! -
                                                                      100,
                                                                ),
                                                          ),
                                                        if (_actualParsed! >
                                                            200)
                                                          _QuickFillChip(
                                                            label:
                                                                'Dejar S/ 200',
                                                            onTap:
                                                                () => _setWithdrawAmount(
                                                                  _actualParsed! -
                                                                      200,
                                                                ),
                                                          ),
                                                      ],
                                                    ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            TextFormField(
                                              controller: _withdrawCtrl,
                                              onChanged: (_) => setState(() {}),
                                              style: TextStyle(
                                                color: titleColor,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures:
                                                    AppColors.tabularFigures,
                                              ),
                                              keyboardType:
                                                  const TextInputType.numberWithOptions(
                                                    decimal: true,
                                                  ),
                                              inputFormatters: [
                                                FilteringTextInputFormatter.allow(
                                                  RegExp(r'[0-9.,]'),
                                                ),
                                              ],
                                              decoration: _inputDecoration(
                                                context,
                                                prefixText:
                                                    '${FinancialCurrencyUtils.formatSymbol(_currencyCode)} ',
                                                hintText: '0.00',
                                              ),
                                              validator: (v) {
                                                if (!widget.canWithdraw ||
                                                    !_withdrawEnabled) {
                                                  return null;
                                                }
                                                final text = v?.trim() ?? '';
                                                if (text.isEmpty) {
                                                  return 'Ingresa el monto a retirar o desactiva el retiro';
                                                }
                                                final parsed = double.tryParse(
                                                  text.replaceAll(',', '.'),
                                                );
                                                if (parsed == null ||
                                                    parsed <= 0) {
                                                  return 'Ingresa un monto mayor a 0';
                                                }
                                                final actual =
                                                    _actualParsed ?? 0.0;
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
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.successBg(
                                                    context,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color:
                                                        AppColors.successBorder(
                                                          context,
                                                        ),
                                                  ),
                                                ),
                                                child: Text(
                                                  'Quedará en $accountName para el próximo turno: ${_fmt(remainingInCaja)}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.successText(
                                                          context,
                                                        ),
                                                    fontFeatures:
                                                        AppColors
                                                            .tabularFigures,
                                                  ),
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
                      ),
                    ],
                    const SizedBox(height: 14),

                    _fieldLabel(
                      requiresNote
                          ? 'Motivo de la diferencia *'
                          : 'Observaciones (opcional)',
                      color:
                          requiresNote
                              ? (isShortage
                                  ? AppColors.dangerText(context)
                                  : AppColors.warningText(context))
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
                      decoration: _inputDecoration(
                        context,
                        hintText:
                            requiresNote
                                ? 'Ej. Faltante por pago de pasajes o vuelto mal dado...'
                                : 'Ej. Novedades del turno...',
                        borderColorOverride:
                            requiresNote
                                ? (isShortage
                                    ? AppColors.dangerBorder(context)
                                    : AppColors.warningBorder(context))
                                : null,
                      ),
                      validator: (v) {
                        if (requiresNote) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Indica el motivo del faltante o sobrante al cerrar caja';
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
                        message: 'Turno de caja cerrado correctamente',
                        type: SnackbarType.success,
                      );
                      Navigator.pop(context, true);
                    }
                  },
                  builder: (context, state) {
                    return ElevatedButton(
                      onPressed: state.isLoading ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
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
                                requiresNote
                                    ? 'Cerrar turno y ajustar'
                                    : 'Cerrar turno',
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

  InputDecoration _inputDecoration(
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
        borderSide: BorderSide(color: AppColors.teal, width: 1.5),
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

class _QuickFillChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickFillChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.teal.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.brandPrimarySoft(context),
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final bool isHighlight;
  final Color? color;

  const _SummaryRow(
    this.label,
    this.value, {
    this.subtitle,
    this.isHighlight = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isHighlight ? titleColor : mutedColor,
                  fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
                  fontSize: isHighlight ? 14 : 13,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.txtMuted(context),
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: color ?? titleColor,
            fontWeight: FontWeight.w700,
            fontSize: isHighlight ? 15.5 : 13,
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ],
    );
  }
}
