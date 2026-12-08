import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_state.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/open_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/close_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/domain/utils/pos_calculator_utils.dart';

class PosShiftActionChip extends StatefulWidget {
  final PosState posState;
  final bool isShiftOpen;

  const PosShiftActionChip({
    super.key,
    required this.posState,
    required this.isShiftOpen,
  });

  @override
  State<PosShiftActionChip> createState() => _PosShiftActionChipState();
}

class _PosShiftActionChipState extends State<PosShiftActionChip> {
  bool _isActionBusy = false;

  AuthUserEntity? _tryReadUser({bool watch = false}) {
    try {
      return watch
          ? context.select((AuthCubit c) => c.state.currentUser)
          : context.read<AuthCubit>().state.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool _canCloseShift(AuthUserEntity? user, CashShiftEntity? shift) {
    if (shift == null || !shift.isOpen) return false;
    if (user == null) return true;
    if (!user.hasPermission(AppPermissions.posCashShiftClose) &&
        !user.hasPermission(AppPermissions.financialAccountsManage)) {
      return false;
    }
    if (user.isAdmin ||
        user.hasPermission(AppPermissions.financialAccountsManage) ||
        user.hasPermission(AppPermissions.warehousesViewAll)) {
      return true;
    }
    final shiftWarehouseId = shift.accountWarehouseId;
    if (shiftWarehouseId == null) return true;
    final activeWarehouseId = widget.posState.selectedWarehouseId;
    if (activeWarehouseId != null && shiftWarehouseId == activeWarehouseId) {
      return true;
    }
    if (user.warehouseId == null) return true;
    return shiftWarehouseId == user.warehouseId;
  }

  bool _canOpenShift(AuthUserEntity? user) {
    if (user == null) return true;
    return user.hasAnyPermission([
      AppPermissions.posCashShiftOpen,
      AppPermissions.financialAccountsManage,
    ]);
  }

  Future<void> _handleShiftAction() async {
    if (_isActionBusy) return;
    final user = _tryReadUser();
    final canViewTreasury =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.reportsFinancial,
          AppPermissions.financialAccountsManage,
        ]);
    final canWithdrawOnClose =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.financialMovementsCreate,
          AppPermissions.financialAccountsManage,
        ]);
    final canAdjustBalance =
        user == null ||
        user.hasPermission(AppPermissions.financialAccountsManage);

    setState(() => _isActionBusy = true);

    try {
      if (widget.isShiftOpen) {
        final activeShift = widget.posState.activeShift;
        if (activeShift == null || !_canCloseShift(user, activeShift)) return;

        final shiftsCubit = context.read<CashShiftsCubit>();
        final breakdown = await shiftsCubit.getShiftBreakdown(activeShift);
        final expected =
            breakdown?.expectedClosing ??
            await shiftsCubit.calcExpected(
              activeShift.id,
              activeShift.accountId ?? '',
              activeShift.openingAmount,
            );
        var destAccounts = const <Map<String, dynamic>>[];
        if (canWithdrawOnClose) {
          destAccounts =
              widget.posState.accounts
                  .where((a) => a['id'] != activeShift.accountId)
                  .toList();
          if (destAccounts.isEmpty &&
              (activeShift.accountId?.isNotEmpty ?? false)) {
            destAccounts = await shiftsCubit.getTransferDestinationAccounts(
              activeShift.accountId!,
            );
          }
        }
        if (!mounted) return;

        final closed = await CloseShiftSheet.show(
          context,
          shift: activeShift,
          expectedAmount: expected,
          breakdown: breakdown,
          destinationAccounts: destAccounts,
          canViewTreasury: canViewTreasury,
          canWithdraw: canWithdrawOnClose,
        );
        if (closed == true && mounted) {
          context.read<PosCubit>().clearActiveShift();
          await context.read<PosCubit>().refreshAccountsAndShift();
          if (mounted) {
            context.read<CashShiftsCubit>().fetchShifts();
          }
        }
      } else {
        if (!_canOpenShift(user)) return;
        final posCubit = context.read<PosCubit>();
        await posCubit.refreshAccountsAndShift();
        if (!mounted) return;
        final allCashAccounts =
            posCubit.state.accounts
                .where((a) => PosCalculatorUtils.accountRequiresShift(a))
                .toList();
        final selectedWhId = posCubit.state.selectedWarehouseId;
        final scopedCashAccounts =
            selectedWhId == null
                ? allCashAccounts
                : allCashAccounts
                    .where(
                      (a) =>
                          a['warehouse_id'] == null ||
                          a['warehouse_id'] == selectedWhId,
                    )
                    .toList();
        final cashAccounts =
            scopedCashAccounts.isNotEmpty
                ? scopedCashAccounts
                : allCashAccounts;
        final opened = await OpenShiftSheet.show(
          context,
          accounts: cashAccounts,
          canAdjustBalance: canAdjustBalance,
          showAccountBalance: true,
        );
        if (opened == true && mounted) {
          await context.read<PosCubit>().refreshAccountsAndShift();
          if (mounted) {
            context.read<CashShiftsCubit>().fetchShifts();
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isActionBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final posState = widget.posState;
    final isShiftOpen = widget.isShiftOpen;

    if (posState.isLoading &&
        posState.activeShift == null &&
        posState.accounts.isEmpty) {
      return Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Verificando turno...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final activeShift = posState.activeShift;
    final user = _tryReadUser(watch: true);
    final canOperate =
        isShiftOpen ? _canCloseShift(user, activeShift) : _canOpenShift(user);
    final rawName = activeShift?.openedByName?.trim() ?? '';
    final openerLabel = rawName.isNotEmpty ? rawName : 'Cajero en turno';
    final canViewTreasury =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.reportsFinancial,
          AppPermissions.financialAccountsManage,
        ]);

    final String tooltipMsg;
    if (isShiftOpen) {
      if (!canOperate) {
        tooltipMsg = 'Sin permisos para cerrar este turno de caja.';
      } else if (canViewTreasury) {
        tooltipMsg =
            'Abierto por: $openerLabel • Apertura: S/ ${activeShift?.openingAmount.toStringAsFixed(2) ?? "0.00"}\n(Clic para cerrar turno)';
      } else {
        tooltipMsg = 'Abierto por: $openerLabel\n(Clic para cerrar turno)';
      }
    } else {
      tooltipMsg =
          canOperate
              ? 'La caja física está cerrada. Clic para abrir turno.'
              : 'Caja cerrada. No tienes permiso para abrir turno.';
    }

    return Tooltip(
      message: tooltipMsg,
      child: InkWell(
        mouseCursor:
            canOperate ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onTap: canOperate ? _handleShiftAction : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color:
                isShiftOpen
                    ? AppColors.success.withValues(alpha: 0.1)
                    : const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color:
                  isShiftOpen
                      ? AppColors.success.withValues(alpha: 0.4)
                      : const Color(0xFFF59E0B).withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isShiftOpen) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
              ] else ...[
                const Icon(
                  Icons.lock_clock_rounded,
                  size: 16,
                  color: Color(0xFFB45309),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                isShiftOpen
                    ? (() {
                      final rawName = activeShift?.openedByName?.trim() ?? '';
                      final firstName =
                          rawName.isNotEmpty ? rawName.split(' ').first : '';
                      return firstName.isNotEmpty
                          ? 'Turno Abierto ($firstName)'
                          : 'Turno Abierto • S/ ${activeShift!.openingAmount.toStringAsFixed(2)}';
                    })()
                    : 'Caja Física Cerrada • Abrir Turno',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color:
                      isShiftOpen
                          ? const Color(0xFF065F46)
                          : const Color(0xFF92400E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
