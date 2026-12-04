import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_kpi_metrics_bar.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';

class GlobalStatsBar extends StatelessWidget {
  final double totalDebt;
  final int activeAccounts;
  final int suspendedAccounts;
  final int maxedOutAccounts;
  final int accountsWithDebt;
  final VoidCallback? onShowAllAccounts;
  final VoidCallback? onShowDebtAccounts;

  const GlobalStatsBar({
    super.key,
    required this.totalDebt,
    required this.activeAccounts,
    required this.suspendedAccounts,
    required this.maxedOutAccounts,
    this.accountsWithDebt = 0,
    this.onShowAllAccounts,
    this.onShowDebtAccounts,
  });

  String _compact(double v) =>
      v >= 1000
          ? 'S/ ${(v / 1000).toStringAsFixed(1)}K'
          : 'S/ ${v.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final cleanSurface =
        isDark
            ? [AppColors.darkSurface, AppColors.darkSurfaceElevated]
            : [AppColors.surface, AppColors.surface];
    final cleanBorder = AppColors.brd(context);

    final tealAccent = AppColors.tealText(context);
    final dangerAccent =
        maxedOutAccounts > 0
            ? AppColors.dangerText(context)
            : AppColors.successText(context);
    final debtAccent =
        totalDebt > 0
            ? AppColors.brandPrimarySoft(context)
            : AppColors.successText(context);

    return StaggeredReveal(
      index: 0,
      offsetY: 6.0,
      duration: const Duration(milliseconds: 280),
      child: AdminKpiMetricsBar(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        items: [
          AdminKpiItem(
            title: 'Cuentas Activas',
            value: '$activeAccounts',
            subtitle:
                suspendedAccounts > 0
                    ? '$suspendedAccounts suspendidas'
                    : '100% habilitadas',
            icon: Icons.people_alt_rounded,
            accentColor: tealAccent,
            gradientColors: cleanSurface,
            iconBgColor: AppColors.tealBg(context),
            iconColor: tealAccent,
            borderColor: cleanBorder,
            glowColor: AppColors.teal.withValues(alpha: 0.14),
            onTap: onShowAllAccounts,
          ),
          AdminKpiItem(
            title: 'Al Límite (Riesgo)',
            value: '$maxedOutAccounts',
            subtitle:
                maxedOutAccounts > 0
                    ? 'Requiere atención'
                    : 'Líneas saludables',
            icon: Icons.warning_amber_rounded,
            accentColor: dangerAccent,
            gradientColors: cleanSurface,
            iconBgColor:
                maxedOutAccounts > 0
                    ? AppColors.dangerBg(context)
                    : AppColors.successBg(context),
            iconColor: dangerAccent,
            borderColor:
                maxedOutAccounts > 0
                    ? AppColors.dangerBorder(context)
                    : cleanBorder,
            glowColor:
                maxedOutAccounts > 0
                    ? AppColors.danger.withValues(alpha: 0.16)
                    : AppColors.success.withValues(alpha: 0.14),
            valueColor:
                maxedOutAccounts > 0
                    ? AppColors.dangerText(context)
                    : AppColors.txtPrimary(context),
            isAlert: maxedOutAccounts > 0,
            onTap: onShowDebtAccounts,
          ),
          AdminKpiItem(
            title: 'Total por Cobrar',
            value: _compact(totalDebt),
            subtitle:
                totalDebt > 0
                    ? (accountsWithDebt > 0
                        ? '$accountsWithDebt clientes con saldo'
                        : 'Deuda total por cobrar')
                    : 'Cuentas al día',
            icon: Icons.account_balance_wallet_rounded,
            accentColor: debtAccent,
            gradientColors: cleanSurface,
            iconBgColor:
                totalDebt > 0
                    ? AppColors.brandPrimary(
                      context,
                    ).withValues(alpha: isDark ? 0.18 : 0.10)
                    : AppColors.successBg(context),
            iconColor: debtAccent,
            borderColor: cleanBorder,
            glowColor:
                totalDebt > 0
                    ? AppColors.brandPrimary(context).withValues(alpha: 0.12)
                    : AppColors.success.withValues(alpha: 0.14),
            valueColor:
                totalDebt > 0
                    ? AppColors.txtPrimary(context)
                    : AppColors.successText(context),
            onTap: onShowDebtAccounts,
          ),
        ],
      ),
    );
  }
}
