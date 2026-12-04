import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_executive_widgets.dart';

/// Franja o cuadrícula de las 4 tarjetas KPI principales del Dashboard con
/// deltas reales calculados contra el período anterior y moneda dinámica.
class DashboardKpisSection extends StatelessWidget {
  final DashboardLoaded state;
  final bool isTabletOrMobile;
  final String currencySymbol;

  const DashboardKpisSection({
    super.key,
    required this.state,
    this.isTabletOrMobile = false,
    this.currencySymbol = 'S/',
  });

  @override
  Widget build(BuildContext context) {
    final canViewSales = context.hasAnyPermission(const [
      AppPermissions.reportsSales,
      AppPermissions.reportsFinancial,
      AppPermissions.reportsView,
    ]);
    final canViewInventory = context.hasAnyPermission(const [
      AppPermissions.inventoryView,
      AppPermissions.reportsInventory,
    ]);
    final canViewFinancial = context.hasAnyPermission(const [
      AppPermissions.reportsFinancial,
      AppPermissions.productsCostsView,
    ]);

    final overview = state.overview;

    // Variación real de Ventas Totales contra período anterior (sin valores mock)
    final salesDelta =
        overview != null
            ? DashboardFormatters.computeRealDelta(
              current: overview.totalRevenue,
              previous: overview.prevRevenue,
            )
            : const DashboardDeltaResult(
              text: 'Sin base',
              isPositive: false,
              isNeutral: true,
            );

    // Variación real de Ticket Promedio contra período anterior
    final prevAvgTicket =
        overview != null && overview.prevOrders > 0
            ? overview.prevRevenue / overview.prevOrders
            : 0.0;
    final ticketDelta =
        overview != null
            ? DashboardFormatters.computeRealDelta(
              current: state.sales.averageTicket,
              previous: prevAvgTicket,
            )
            : const DashboardDeltaResult(
              text: 'Sin base',
              isPositive: false,
              isNeutral: true,
            );

    final marginPct = state.sales.salesMargin;
    final hasRevenue = state.sales.totalRevenue > 0;

    final totalSalesKpi =
        canViewSales
            ? DashboardKpiStripCard(
              title: 'Ventas Totales',
              value: DashboardFormatters.formatMoney(
                state.sales.totalRevenue,
                symbol: currencySymbol,
              ),
              deltaText: salesDelta.text,
              isPositiveDelta: salesDelta.isPositive,
              isNeutralDelta: salesDelta.isNeutral,
              subtitle:
                  '${DashboardFormatters.formatInt(state.sales.totalSales)} órdenes en período',
              icon: Icons.point_of_sale_rounded,
              accentColor: const Color(0xFF2563EB),
            )
            : null;

    final averageTicketKpi =
        canViewSales
            ? DashboardKpiStripCard(
              title: 'Ticket Promedio',
              value: DashboardFormatters.formatMoney(
                state.sales.averageTicket,
                symbol: currencySymbol,
              ),
              deltaText: ticketDelta.text,
              isPositiveDelta: ticketDelta.isPositive,
              isNeutralDelta: ticketDelta.isNeutral,
              subtitle: 'Gasto medio por orden',
              icon: Icons.calculate_rounded,
              accentColor: const Color(0xFF0D9488),
            )
            : null;

    final totalStockKpi =
        canViewInventory
            ? DashboardKpiStripCard(
              title: 'Stock Total',
              value:
                  '${DashboardFormatters.formatInt(state.inventory.totalStock)} unid.',
              deltaText:
                  state.inventory.lowStockProducts > 0
                      ? '${DashboardFormatters.formatInt(state.inventory.lowStockProducts)} alertas'
                      : 'Óptimo',
              isPositiveDelta: state.inventory.lowStockProducts == 0,
              subtitle:
                  '${DashboardFormatters.formatInt(state.inventory.totalProducts)} prods.',
              icon: Icons.inventory_2_rounded,
              accentColor: const Color(0xFF0EA5E9),
            )
            : null;

    final grossProfitKpi =
        canViewFinancial
            ? DashboardKpiStripCard(
              title: 'Ganancia Bruta',
              value: DashboardFormatters.formatMoney(
                state.sales.totalProfit,
                symbol: currencySymbol,
              ),
              deltaText: '${marginPct.toStringAsFixed(1)}%',
              isPositiveDelta: hasRevenue && marginPct > 0,
              isNeutralDelta: !hasRevenue,
              subtitle:
                  'Fondo: ${DashboardFormatters.formatMoney(state.sales.replacementFund, symbol: currencySymbol)}',
              icon: Icons.trending_up_rounded,
              accentColor: const Color(0xFF10B981),
            )
            : null;

    final visibleKpis = [
      if (totalSalesKpi != null) totalSalesKpi,
      if (averageTicketKpi != null) averageTicketKpi,
      if (totalStockKpi != null) totalStockKpi,
      if (grossProfitKpi != null) grossProfitKpi,
    ];

    if (visibleKpis.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!isTabletOrMobile) {
      return Row(
        children: [
          for (int i = 0; i < visibleKpis.length; i++) ...[
            Expanded(child: visibleKpis[i]),
            if (i < visibleKpis.length - 1) const SizedBox(width: 14),
          ],
        ],
      );
    }

    if (visibleKpis.length <= 2) {
      return Row(
        children: [
          for (int i = 0; i < visibleKpis.length; i++) ...[
            Expanded(child: visibleKpis[i]),
            if (i < visibleKpis.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    final mid = (visibleKpis.length / 2).ceil();
    final firstRow = visibleKpis.sublist(0, mid);
    final secondRow = visibleKpis.sublist(mid);

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < firstRow.length; i++) ...[
              Expanded(child: firstRow[i]),
              if (i < firstRow.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (int i = 0; i < secondRow.length; i++) ...[
              Expanded(child: secondRow[i]),
              if (i < secondRow.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      ],
    );
  }
}
