import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/friendly_error_message.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form/movement_account_selector.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form/movement_shift_warning_banner.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form/movement_type_toggle.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';

class MovementFormSheet extends StatefulWidget {
  final bool isSlideOver;
  final String? initialType;
  final String? preselectedAccountId;
  final bool allowTransfer;
  final bool showBalances;
  final bool onlyCashAccounts;
  final String? lockedAccountId;
  final bool refreshMovementsAfterSave;

  const MovementFormSheet({
    super.key,
    this.isSlideOver = false,
    this.initialType,
    this.preselectedAccountId,
    this.allowTransfer = true,
    this.showBalances = true,
    this.onlyCashAccounts = false,
    this.lockedAccountId,
    this.refreshMovementsAfterSave = true,
  });

  static Future<bool?> show(
    BuildContext context, {
    String? initialType,
    String? preselectedAccountId,
    bool allowTransfer = true,
    bool showBalances = true,
    bool onlyCashAccounts = false,
    String? lockedAccountId,
    bool refreshMovementsAfterSave = true,
  }) {
    FinancialAccountsCubit accCubit;
    try {
      accCubit = context.read<FinancialAccountsCubit>();
    } catch (_) {
      accCubit = sl<FinancialAccountsCubit>()..fetchAccounts();
    }

    AccountMovementsCubit movCubit;
    try {
      movCubit = context.read<AccountMovementsCubit>();
    } catch (_) {
      movCubit = sl<AccountMovementsCubit>();
    }

    CashShiftsCubit shiftCubit;
    try {
      shiftCubit = context.read<CashShiftsCubit>();
    } catch (_) {
      shiftCubit = sl<CashShiftsCubit>();
    }

    PosCubit? posCubit;
    try {
      posCubit = context.read<PosCubit>();
    } catch (_) {}

    return AdaptiveDetailSheet.show<bool>(
      context,
      desktopWidth: 500.0,
      enableGlassmorphism: false,
      builder:
          (dialogCtx) => MultiBlocProvider(
            providers: [
              // Los fallback provienen de @lazySingleton en GetIt; no se deben cerrar aquí.
              BlocProvider.value(value: accCubit),
              BlocProvider.value(value: movCubit),
              BlocProvider.value(value: shiftCubit),
              if (posCubit != null) BlocProvider.value(value: posCubit),
            ],
            child: MovementFormSheet(
              isSlideOver: AdaptiveDetailSheet.isSideSheet(dialogCtx),
              initialType: initialType,
              preselectedAccountId: preselectedAccountId,
              allowTransfer: allowTransfer,
              showBalances: showBalances,
              onlyCashAccounts: onlyCashAccounts,
              lockedAccountId: lockedAccountId,
              refreshMovementsAfterSave: refreshMovementsAfterSave,
            ),
          ),
    );
  }

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  late String _type;
  String? _sourceAccountId;
  String? _destAccountId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final requestedType = widget.initialType ?? 'INCOME';
    _type =
        (!widget.allowTransfer && requestedType == 'TRANSFER')
            ? 'INCOME'
            : requestedType;
    _sourceAccountId = widget.lockedAccountId ?? widget.preselectedAccountId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final accCubit = context.read<FinancialAccountsCubit>();
      if (accCubit.state is FinancialAccountsInitial) {
        accCubit.fetchAccounts();
      }
      final shiftCubit = context.read<CashShiftsCubit>();
      if (shiftCubit.state.openAccountIds.isEmpty &&
          shiftCubit.state.shifts.isEmpty &&
          !shiftCubit.state.isLoading) {
        shiftCubit.fetchShifts();
      }
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _syncSelectedAccounts(List<FinancialAccountEntity> activeAccounts) {
    if (activeAccounts.isEmpty) return;
    if (_sourceAccountId == null ||
        !activeAccounts.any((a) => a.id == _sourceAccountId)) {
      _sourceAccountId = activeAccounts.first.id;
    }
    if (_destAccountId == null ||
        !activeAccounts.any((a) => a.id == _destAccountId)) {
      if (activeAccounts.length > 1) {
        _destAccountId =
            activeAccounts
                .firstWhere(
                  (a) => a.id != _sourceAccountId,
                  orElse: () => activeAccounts.first,
                )
                .id;
      } else {
        _destAccountId = activeAccounts.first.id;
      }
    }
  }

  bool _isCajaWithoutShift(
    String? accountId,
    List<FinancialAccountEntity> accounts,
    Set<String> openAccountIds,
    String? posShiftAccountId,
  ) {
    if (accountId == null) return false;
    final acc = accounts.where((a) => a.id == accountId).firstOrNull;
    if (acc == null ||
        FinancialCurrencyUtils.normalizeAccountType(acc.type) != 'CAJA') {
      return false;
    }
    if (posShiftAccountId != null && posShiftAccountId == accountId) {
      return false;
    }
    if (openAccountIds.contains(accountId)) {
      return false;
    }
    return true;
  }

  String? _buildShiftBlockerMessage({
    required List<FinancialAccountEntity> accounts,
    required bool sourceBlocked,
    required bool destBlocked,
  }) {
    if (!sourceBlocked && !destBlocked) return null;
    String msg;
    if (_type == 'TRANSFER') {
      final sName =
          accounts.where((a) => a.id == _sourceAccountId).firstOrNull?.name ??
          'la caja de origen';
      final dName =
          accounts.where((a) => a.id == _destAccountId).firstOrNull?.name ??
          'la caja de destino';
      if (sourceBlocked && destBlocked) {
        msg =
            'Tanto "$sName" como "$dName" no tienen un turno de caja abierto.';
      } else if (destBlocked) {
        msg = 'La caja destino "$dName" no tiene un turno de caja abierto.';
      } else {
        msg = 'La caja origen "$sName" no tiene un turno de caja abierto.';
      }
    } else {
      final sName =
          accounts.where((a) => a.id == _sourceAccountId).firstOrNull?.name ??
          'la caja seleccionada';
      msg =
          '"$sName" requiere un turno de caja abierto para registrar movimientos.';
    }
    return '$msg Abre el turno desde el Punto de Venta antes de registrar este movimiento.';
  }

  String? _buildCurrencyMismatchMessage(List<FinancialAccountEntity> accounts) {
    if (_type != 'TRANSFER') return null;
    final src = accounts.where((a) => a.id == _sourceAccountId).firstOrNull;
    final dst = accounts.where((a) => a.id == _destAccountId).firstOrNull;
    if (src == null || dst == null) return null;
    if (src.currencyCode.toUpperCase() != dst.currencyCode.toUpperCase()) {
      return 'No puedes transferir directamente entre cuentas de distinta moneda (${src.currencyCode} → ${dst.currencyCode}).';
    }
    return null;
  }

  Future<void> _save(
    List<FinancialAccountEntity> accounts,
    String? shiftBlockerMsg,
    String? currencyMismatchMsg,
  ) async {
    if (!_formKey.currentState!.validate() || _sourceAccountId == null) return;

    if (_type == 'TRANSFER' && _sourceAccountId == _destAccountId) {
      AppSnackbar.show(
        context,
        message: 'La cuenta origen y destino no pueden ser la misma',
        type: SnackbarType.warning,
      );
      return;
    }

    if (currencyMismatchMsg != null) {
      AppSnackbar.show(
        context,
        message: currencyMismatchMsg,
        type: SnackbarType.warning,
      );
      return;
    }

    if (shiftBlockerMsg != null) {
      AppSnackbar.show(
        context,
        message: shiftBlockerMsg,
        type: SnackbarType.warning,
      );
      return;
    }

    final amount =
        double.tryParse(_amountCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final description = _descCtrl.text.trim();

    final sourceAccount =
        accounts.where((a) => a.id == _sourceAccountId).firstOrNull;
    if (sourceAccount != null && (_type == 'EXPENSE' || _type == 'TRANSFER')) {
      if (amount > sourceAccount.balance) {
        final symbol = FinancialCurrencyUtils.formatSymbol(
          sourceAccount.currencyCode,
        );
        final msg =
            widget.showBalances
                ? 'Saldo insuficiente en "${sourceAccount.name}". Saldo disponible: $symbol ${sourceAccount.balance.toStringAsFixed(2)}'
                : 'Saldo insuficiente en "${sourceAccount.name}" para registrar este egreso.';
        AppSnackbar.show(context, message: msg, type: SnackbarType.warning);
        return;
      }
    }

    setState(() => _saving = true);

    if (_type == 'TRANSFER') {
      if (_destAccountId == null) {
        AppSnackbar.show(
          context,
          message: 'Seleccione una cuenta destino',
          type: SnackbarType.warning,
        );
        setState(() => _saving = false);
        return;
      }
      await context.read<AccountMovementsCubit>().transferFunds(
        sourceAccountId: _sourceAccountId!,
        destAccountId: _destAccountId!,
        amount: amount,
        description: description,
      );
    } else {
      await context.read<AccountMovementsCubit>().saveMovement(
        accountId: _sourceAccountId!,
        movementType: _type,
        amount: amount,
        description: description,
        refreshList: widget.refreshMovementsAfterSave,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accState = context.select<
      FinancialAccountsCubit,
      FinancialAccountsState
    >((c) => c.state);
    final openAccountIds = context.select<CashShiftsCubit, Set<String>>(
      (c) => c.state.openAccountIds,
    );
    String? posShiftAccountId;
    try {
      posShiftAccountId = context.select<PosCubit?, String?>(
        (c) => c?.state.activeShift?.accountId,
      );
    } catch (_) {
      posShiftAccountId = null;
    }

    final allAccounts = switch (accState) {
      FinancialAccountsLoaded(:final accounts) => accounts,
      FinancialAccountSaving(:final previousAccounts) => previousAccounts,
      FinancialAccountSaved(:final accounts) => accounts,
      FinancialAccountSaveError(:final previousAccounts) => previousAccounts,
      _ => <FinancialAccountEntity>[],
    };
    var activeAccounts = allAccounts.where((a) => a.isActive).toList();
    if (widget.onlyCashAccounts) {
      activeAccounts =
          activeAccounts
              .where(
                (a) =>
                    FinancialCurrencyUtils.normalizeAccountType(a.type) ==
                    'CAJA',
              )
              .toList();
    }
    if (widget.lockedAccountId != null) {
      final lockedMatches =
          activeAccounts.where((a) => a.id == widget.lockedAccountId).toList();
      if (lockedMatches.isNotEmpty) {
        activeAccounts = lockedMatches;
      }
    }
    _syncSelectedAccounts(activeAccounts);

    final sourceBlocked = _isCajaWithoutShift(
      _sourceAccountId,
      activeAccounts,
      openAccountIds,
      posShiftAccountId,
    );
    final destBlocked =
        _type == 'TRANSFER' &&
        _isCajaWithoutShift(
          _destAccountId,
          activeAccounts,
          openAccountIds,
          posShiftAccountId,
        );
    final shiftBlockerMsg = _buildShiftBlockerMessage(
      accounts: activeAccounts,
      sourceBlocked: sourceBlocked,
      destBlocked: destBlocked,
    );
    final currencyMismatchMsg = _buildCurrencyMismatchMessage(activeAccounts);

    return BlocListener<AccountMovementsCubit, AccountMovementsState>(
      listener: (context, state) {
        if (state is AccountMovementSaved) {
          context.read<FinancialAccountsCubit>().fetchAccounts(force: true);
          AppSnackbar.show(
            context,
            message: 'Movimiento registrado correctamente',
            type: SnackbarType.success,
          );
          Navigator.pop(context, true);
        } else if (state is AccountMovementSaveError) {
          setState(() => _saving = false);
          AppSnackbar.show(
            context,
            message: FriendlyErrorMessage.format(state.message),
            type: SnackbarType.error,
          );
        }
      },
      child:
          widget.isSlideOver
              ? _buildSlideOverLayout(
                accState,
                activeAccounts,
                shiftBlockerMsg,
                currencyMismatchMsg,
              )
              : _buildBottomSheetLayout(
                accState,
                activeAccounts,
                shiftBlockerMsg,
                currencyMismatchMsg,
              ),
    );
  }

  Widget _buildUnavailableBody(
    FinancialAccountsState accState, {
    required bool isSlideOver,
  }) {
    final surface = AppColors.surf(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);

    Widget content;
    if (accState is FinancialAccountsLoading ||
        accState is FinancialAccountsInitial) {
      content = const Center(child: CircularProgressIndicator());
    } else if (accState is FinancialAccountsError) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.danger,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                accState.message,
                textAlign: TextAlign.center,
                style: TextStyle(color: titleColor, fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cerrar'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed:
                        () => context
                            .read<FinancialAccountsCubit>()
                            .fetchAccounts(force: true),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: mutedColor,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                'No hay cuentas financieras activas disponibles.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      );
    }

    if (isSlideOver) {
      return ColoredBox(color: surface, child: content);
    }

    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: content,
    );
  }

  Widget _buildSlideOverLayout(
    FinancialAccountsState accState,
    List<FinancialAccountEntity> activeAccounts,
    String? shiftBlockerMsg,
    String? currencyMismatchMsg,
  ) {
    if (activeAccounts.isEmpty) {
      return _buildUnavailableBody(accState, isSlideOver: true);
    }

    final surface = AppColors.surf(context);
    final border = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final tealAccent = AppColors.tealText(context);
    final hasBlocker = shiftBlockerMsg != null || currencyMismatchMsg != null;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
          decoration: BoxDecoration(
            color: surface,
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  color: tealAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nuevo Movimiento Financiero',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.allowTransfer
                          ? 'Registra ingresos, egresos o traspasos de saldo'
                          : 'Registra ingresos o egresos de caja',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cerrar [Esc]',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: _buildFormFields(
                activeAccounts,
                shiftBlockerMsg,
                currencyMismatchMsg,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: surface,
            border: Border(top: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: titleColor,
                    side: BorderSide(color: AppColors.brdSubtle(context)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed:
                      _saving || hasBlocker
                          ? null
                          : () => _save(
                            activeAccounts,
                            shiftBlockerMsg,
                            currencyMismatchMsg,
                          ),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _type == 'INCOME'
                            ? AppColors.tealDark
                            : (_type == 'EXPENSE'
                                ? AppColors.danger
                                : AppColors.primary),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon:
                      _saving
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    _saving
                        ? 'Guardando...'
                        : (currencyMismatchMsg != null
                            ? 'Moneda incompatible'
                            : (shiftBlockerMsg != null
                                ? 'Caja sin turno abierto'
                                : 'Guardar Movimiento')),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomSheetLayout(
    FinancialAccountsState accState,
    List<FinancialAccountEntity> activeAccounts,
    String? shiftBlockerMsg,
    String? currencyMismatchMsg,
  ) {
    if (activeAccounts.isEmpty) {
      return _buildUnavailableBody(accState, isSlideOver: false);
    }

    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final hasBlocker = shiftBlockerMsg != null || currencyMismatchMsg != null;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSheetDragHandle(padding: EdgeInsets.only(bottom: 16)),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Nuevo Movimiento',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: -0.3,
                      color: AppColors.txtPrimary(context),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: _buildFormFields(
                  activeAccounts,
                  shiftBlockerMsg,
                  currencyMismatchMsg,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed:
                    _saving || hasBlocker
                        ? null
                        : () => _save(
                          activeAccounts,
                          shiftBlockerMsg,
                          currencyMismatchMsg,
                        ),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _type == 'INCOME'
                          ? AppColors.tealDark
                          : (_type == 'EXPENSE'
                              ? AppColors.danger
                              : AppColors.primary),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child:
                    _saving
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : Text(
                          currencyMismatchMsg != null
                              ? 'Moneda incompatible'
                              : (shiftBlockerMsg != null
                                  ? 'Caja sin turno abierto'
                                  : 'Guardar movimiento'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormFields(
    List<FinancialAccountEntity> activeAccounts,
    String? shiftBlockerMsg,
    String? currencyMismatchMsg,
  ) {
    final currentSource =
        activeAccounts.where((a) => a.id == _sourceAccountId).firstOrNull;
    final currencySymbol = FinancialCurrencyUtils.formatSymbol(
      currentSource?.currencyCode ?? 'PEN',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Tipo de movimiento *'),
        Row(
          children: [
            Expanded(
              child: MovementTypeToggle(
                label: 'Ingreso',
                icon: Icons.arrow_downward_rounded,
                color: AppColors.tealText(context),
                isSelected: _type == 'INCOME',
                onTap: () => setState(() => _type = 'INCOME'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MovementTypeToggle(
                label: 'Egreso',
                icon: Icons.arrow_upward_rounded,
                color: AppColors.danger,
                isSelected: _type == 'EXPENSE',
                onTap: () => setState(() => _type = 'EXPENSE'),
              ),
            ),
            if (widget.allowTransfer) ...[
              const SizedBox(width: 8),
              Expanded(
                child: MovementTypeToggle(
                  label: 'Transfer.',
                  icon: Icons.swap_horiz_rounded,
                  color: AppColors.primary,
                  isSelected: _type == 'TRANSFER',
                  onTap: () => setState(() => _type = 'TRANSFER'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        _fieldLabel(
          widget.lockedAccountId != null
              ? 'Caja Física *'
              : (_type == 'TRANSFER'
                  ? 'Cuenta Origen (Sale el dinero) *'
                  : 'Cuenta Financiera *'),
        ),
        MovementAccountSelector(
          value: _sourceAccountId,
          accounts: activeAccounts,
          showBalances: widget.showBalances,
          locked: widget.lockedAccountId != null,
          onChanged: (v) => setState(() => _sourceAccountId = v),
        ),
        const SizedBox(height: 14),
        if (_type == 'TRANSFER') ...[
          _fieldLabel('Cuenta Destino (Entra el dinero) *'),
          MovementAccountSelector(
            value: _destAccountId,
            accounts: activeAccounts,
            showBalances: widget.showBalances,
            onChanged: (v) => setState(() => _destAccountId = v),
          ),
          const SizedBox(height: 14),
        ],
        if (currencyMismatchMsg != null) ...[
          MovementShiftWarningBanner(
            message: currencyMismatchMsg,
            isError: true,
          ),
          const SizedBox(height: 14),
        ],
        if (shiftBlockerMsg != null) ...[
          MovementShiftWarningBanner(message: shiftBlockerMsg),
          const SizedBox(height: 14),
        ],
        _fieldLabel('Monto ($currencySymbol) *'),
        TextFormField(
          controller: _amountCtrl,
          style: TextStyle(color: AppColors.txtPrimary(context)),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: _inputDeco(context, '0.00').copyWith(
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text(
                '$currencySymbol ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.txtPrimary(context),
                  fontSize: 15,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Ingresa un monto';
            final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
            if (parsed <= 0) return 'Monto debe ser mayor a 0';
            return null;
          },
        ),
        const SizedBox(height: 14),
        _fieldLabel('Descripción o motivo *'),
        TextFormField(
          controller: _descCtrl,
          style: TextStyle(color: AppColors.txtPrimary(context)),
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDeco(
            context,
            'Ej. Depósito ventas del día, Pago de servicios, etc.',
          ),
          validator:
              (v) =>
                  (v == null || v.trim().isEmpty) && _type != 'TRANSFER'
                      ? 'La descripción es obligatoria'
                      : null,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        color: AppColors.txtPrimary(context),
      ),
    ),
  );

  InputDecoration _inputDeco(BuildContext context, String hint) {
    final dark = AppColors.isDark(context);
    final fill = dark ? AppColors.darkBackground : AppColors.surface;
    final border = AppColors.brdSubtle(context);

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13.5, color: AppColors.txtMuted(context)),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: fill,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }
}
