import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';

/// Acciones de barra superior para [FinancialAccountsScreen], con feedback
/// reactivo de recarga manual (`isRefreshing`), tooltips con atajos y Dark Mode.
class FinancialHeaderActionsBuilder {
  FinancialHeaderActionsBuilder._();

  static List<Widget> build({
    required BuildContext context,
    required bool isMobile,
    required bool canCreateMovements,
    required bool canManageAccounts,
    required VoidCallback onRefresh,
    required VoidCallback onNewMovement,
    required VoidCallback onNewAccount,
    FinancialAccountsCubit? accountsCubit,
  }) {
    final resolvedAccountsCubit =
        accountsCubit ?? context.read<FinancialAccountsCubit>();
    final refreshBtn =
        BlocSelector<FinancialAccountsCubit, FinancialAccountsState, bool>(
          bloc: resolvedAccountsCubit,
          selector:
              (state) =>
                  state is FinancialAccountsLoading ||
                  (state is FinancialAccountsLoaded && state.isRefreshing),
          builder: (context, isRefreshing) {
            return IconButton(
              tooltip: isRefreshing ? 'Actualizando...' : 'Actualizar (R)',
              onPressed: isRefreshing ? null : onRefresh,
              icon:
                  isRefreshing
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.teal,
                        ),
                      )
                      : const Icon(Icons.refresh_rounded),
            );
          },
        );

    if (isMobile) {
      return [refreshBtn];
    }

    final titleColor = AppColors.txtPrimary(context);
    final borderColor = AppColors.brdSubtle(context);
    final surfaceBg = AppColors.surfElevated(context);

    return [
      if (canCreateMovements)
        Tooltip(
          message: 'Registrar nuevo movimiento (N)',
          child: FilledButton.icon(
            onPressed: onNewMovement,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'Nuevo Movimiento',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      if (canCreateMovements && canManageAccounts) const SizedBox(width: 8),
      if (canManageAccounts)
        Tooltip(
          message: 'Crear nueva cuenta o caja (C)',
          child: OutlinedButton.icon(
            onPressed: onNewAccount,
            icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
            label: const Text(
              'Nueva Cuenta',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: titleColor,
              backgroundColor:
                  AppColors.isDark(context) ? surfaceBg : Colors.transparent,
              side: BorderSide(color: borderColor),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      const SizedBox(width: 4),
      refreshBtn,
      const SizedBox(width: 4),
    ];
  }
}
