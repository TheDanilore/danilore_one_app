import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_financial_summary_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_executive_widgets.dart';

/// Franja de Posición Financiera y Liquidez en tiempo real:
/// - Cuentas por Cobrar (clientes)
/// - Cuentas por Pagar (créditos a proveedores + órdenes de compra pendientes)
/// - Liquidez en Tesorería (bancos y cajas activas PEN / USD)
/// - Gastos Operativos y Utilidad Neta del período
class DashboardFinancialPositionStrip extends StatelessWidget {
  final DashboardLoaded state;
  final bool isTabletOrMobile;
  final String currencySymbol;

  const DashboardFinancialPositionStrip({
    super.key,
    required this.state,
    this.isTabletOrMobile = false,
    this.currencySymbol = 'S/',
  });

  @override
  Widget build(BuildContext context) {
    final canViewReceivables = context.hasAnyPermission(const [
      AppPermissions.customersView,
      AppPermissions.creditsManage,
      AppPermissions.reportsFinancial,
    ]);
    final canViewPayables = context.hasAnyPermission(const [
      AppPermissions.purchasesView,
      AppPermissions.suppliersView,
      AppPermissions.reportsFinancial,
      AppPermissions.financialAccountsManage,
    ]);
    final canViewTreasury = context.hasAnyPermission(const [
      AppPermissions.financialAccountsManage,
      AppPermissions.financialMovementsCreate,
      AppPermissions.reportsFinancial,
    ]);

    if (!canViewReceivables && !canViewPayables && !canViewTreasury) {
      return const SizedBox.shrink();
    }

    final DashboardFinancialSummaryEntity fs = state.financialSummary;
    final grossProfit = state.sales.totalProfit;
    final netProfit = fs.netProfitFor(grossProfit);
    final hasUsd = fs.treasuryUsd.abs() >= 0.01;
    final hasOverduePayables = fs.payablesOverdue > 0;
    final hasPendingPos = fs.payablesPoCount > 0;

    final cards = <Widget>[
      if (canViewReceivables)
        DashboardKpiStripCard(
          title: 'Por Cobrar',
          value: DashboardFormatters.formatMoney(
            fs.receivablesTotal,
            symbol: currencySymbol,
          ),
          deltaText:
              fs.receivablesCount == 1
                  ? '1 cliente'
                  : '${fs.receivablesCount} clientes',
          isPositiveDelta: false,
          isNeutralDelta: fs.receivablesTotal <= 0,
          subtitle: 'Cartera total de créditos a favor',
          icon: Icons.call_received_rounded,
          accentColor: const Color(0xFF4F46E5),
          onTap: () => context.go('/customer-credits'),
        ),
      if (canViewPayables)
        DashboardKpiStripCard(
          title: 'Por Pagar',
          value: DashboardFormatters.formatMoney(
            fs.payablesTotal,
            symbol: currencySymbol,
          ),
          deltaText:
              hasOverduePayables
                  ? 'Vencido: ${DashboardFormatters.formatMoney(fs.payablesOverdue, symbol: currencySymbol)}'
                  : fs.payablesSupplierCount == 1
                  ? '1 prov.'
                  : '${fs.payablesSupplierCount} prov.',
          isPositiveDelta: !hasOverduePayables && fs.payablesTotal == 0,
          isNeutralDelta: !hasOverduePayables,
          subtitle:
              hasPendingPos
                  ? 'Prov: ${DashboardFormatters.formatMoney(fs.payablesSupplierCredits, symbol: currencySymbol)} · ${fs.payablesPoCount} OC'
                  : 'Créditos a proveedores y OC',
          icon: Icons.outbound_rounded,
          accentColor:
              hasOverduePayables
                  ? const Color(0xFFE11D48)
                  : const Color(0xFFF59E0B),
          onTap: () => context.go('/supplier-credits'),
        ),
      if (canViewTreasury)
        DashboardKpiStripCard(
          title: 'Liquidez Tesorería',
          value: DashboardFormatters.formatMoney(
            fs.treasuryPen,
            symbol: currencySymbol,
          ),
          deltaText:
              fs.treasuryAccountsCount == 1
                  ? '1 cuenta'
                  : '${fs.treasuryAccountsCount} cuentas',
          isPositiveDelta: fs.treasuryPen > 0,
          isNeutralDelta: fs.treasuryPen <= 0,
          subtitle:
              hasUsd
                  ? 'Adicional USD: \$ ${fs.treasuryUsd.toStringAsFixed(2)}'
                  : 'Cajas, billeteras y cuentas activas',
          icon: Icons.account_balance_rounded,
          accentColor: const Color(0xFF0D9488),
          onTap: () => context.go('/financial-accounts'),
        ),
      if (canViewTreasury)
        DashboardKpiStripCard(
          title: 'Utilidad Neta (Período)',
          value: DashboardFormatters.formatMoney(
            netProfit,
            symbol: currencySymbol,
          ),
          deltaText:
              'Gastos: ${DashboardFormatters.formatMoney(fs.periodExpenses, symbol: currencySymbol)}',
          isPositiveDelta: netProfit > 0,
          isNeutralDelta: netProfit == 0,
          subtitle:
              'Compras: ${DashboardFormatters.formatMoney(fs.periodPurchases, symbol: currencySymbol)}',
          icon: Icons.savings_rounded,
          accentColor:
              netProfit >= 0
                  ? const Color(0xFF10B981)
                  : const Color(0xFFE11D48),
          onTap: () => context.go('/financial-accounts'),
        ),
    ];

    if (cards.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w < 680) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }

        if (isTabletOrMobile || w < 1080) {
          final rows = <Widget>[];
          for (var i = 0; i < cards.length; i += 2) {
            final left = cards[i];
            final right = i + 1 < cards.length ? cards[i + 1] : null;
            rows.add(
              Row(
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 14),
                  Expanded(child: right ?? const SizedBox.shrink()),
                ],
              ),
            );
            if (i + 2 < cards.length) rows.add(const SizedBox(height: 14));
          }
          return Column(children: rows);
        }

        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 16),
            ],
          ],
        );
      },
    );
  }
}
