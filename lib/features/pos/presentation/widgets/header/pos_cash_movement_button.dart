import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form_sheet.dart';
import 'package:danilore_one_app/features/pos/domain/utils/pos_calculator_utils.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_state.dart';

class PosCashMovementButton extends StatefulWidget {
  final PosState posState;

  const PosCashMovementButton({super.key, required this.posState});

  static Future<void> openMovement(
    BuildContext context,
    PosState posState, {
    String? initialType,
  }) async {
    AuthUserEntity? user;
    try {
      user = context.read<AuthCubit>().state.currentUser;
    } catch (_) {
      user = null;
    }

    final hasFullTreasury =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.financialMovementsCreate,
          AppPermissions.financialAccountsManage,
        ]);
    final canViewTreasury =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.reportsFinancial,
          AppPermissions.financialAccountsManage,
        ]);
    final canViewMovements =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.financialMovementsCreate,
          AppPermissions.financialAccountsManage,
          AppPermissions.reportsFinancial,
        ]);

    String? cashAccountId = posState.activeShift?.accountId;
    if (cashAccountId == null) {
      final selectedWhId = posState.selectedWarehouseId;
      final cashAcc = posState.accounts.firstWhere(
        (a) =>
            PosCalculatorUtils.accountRequiresShift(a) &&
            (selectedWhId == null ||
                a['warehouse_id'] == null ||
                a['warehouse_id'] == selectedWhId),
        orElse:
            () => posState.accounts.firstWhere(
              (a) => PosCalculatorUtils.accountRequiresShift(a),
              orElse:
                  () =>
                      posState.accounts.isNotEmpty
                          ? posState.accounts.first
                          : <String, dynamic>{},
            ),
      );
      cashAccountId = cashAcc['id'] as String?;
    }

    final saved = await MovementFormSheet.show(
      context,
      initialType: initialType ?? 'INCOME',
      preselectedAccountId: cashAccountId,
      allowTransfer: false,
      showBalances: canViewTreasury,
      onlyCashAccounts: !hasFullTreasury,
      lockedAccountId: !hasFullTreasury ? cashAccountId : null,
      refreshMovementsAfterSave: canViewMovements,
    );

    if (saved == true && context.mounted) {
      context.read<PosCubit>().refreshAccountsAndShift();
    }
  }

  @override
  State<PosCashMovementButton> createState() => _PosCashMovementButtonState();
}

class _PosCashMovementButtonState extends State<PosCashMovementButton> {
  bool _isBusy = false;

  Future<void> _handleSelected(String type) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await PosCashMovementButton.openMovement(
        context,
        widget.posState,
        initialType: type == 'ANY' ? 'INCOME' : type,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceBg = AppColors.surf(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.inputFill(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: PopupMenuButton<String>(
        tooltip: 'Registrar movimiento de caja (Ingreso / Egreso)',
        offset: const Offset(0, 48),
        color: surfaceBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        onSelected: _handleSelected,
        itemBuilder:
            (context) => [
              PopupMenuItem(
                value: 'INCOME',
                child: Row(
                  children: [
                    const Icon(
                      Icons.arrow_downward_rounded,
                      color: AppColors.tealDark,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Registrar Ingreso',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'EXPENSE',
                child: Row(
                  children: [
                    const Icon(
                      Icons.arrow_upward_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Registrar Egreso',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.payments_outlined,
                  size: 16,
                  color: AppColors.brandPrimarySoft(context),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Movimiento',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_drop_down_rounded, size: 20, color: mutedColor),
            ],
          ),
        ),
      ),
    );
  }
}
