import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/admin_kpi_metrics_bar.dart';

/// Bento KPI Bar para Gestión de Pedidos (Estilo Stripe / Linear)
/// Muestra métricas globales exactas del conjunto filtrado calculadas en PostgreSQL.
class OrdersBentoKpiBar extends StatelessWidget {
  final int totalRecords;
  final double totalBilled;
  final int pendingCount;
  final double pendingDebt;
  final bool isWide;
  final bool isLoading;

  const OrdersBentoKpiBar({
    super.key,
    required this.totalRecords,
    required this.totalBilled,
    required this.pendingCount,
    required this.pendingDebt,
    required this.isWide,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AdminKpiMetricsBar(
      isDesktop: isWide,
      isLoading: isLoading && totalRecords == 0,
      padding: EdgeInsets.zero,
      items: [
        AdminKpiItem.teal(
          title: 'Total Pedidos',
          value: '$totalRecords',
          subtitle: 'En filtros actuales',
          icon: Icons.receipt_long_rounded,
        ),
        AdminKpiItem.green(
          title: 'Total Facturado',
          value: 'S/ ${totalBilled.toStringAsFixed(2)}',
          subtitle: 'Ventas vigentes',
          icon: Icons.payments_rounded,
        ),
        AdminKpiItem.amber(
          title: pendingDebt > 0 ? 'Por Cobrar' : 'Pendientes',
          value:
              pendingDebt > 0
                  ? 'S/ ${pendingDebt.toStringAsFixed(2)}'
                  : '$pendingCount',
          subtitle:
              pendingDebt > 0
                  ? '$pendingCount borrador${pendingCount == 1 ? '' : 'es'} · Créditos'
                  : 'Borradores por completar',
          icon:
              pendingDebt > 0
                  ? Icons.credit_card_rounded
                  : Icons.pending_actions_rounded,
        ),
      ],
    );
  }
}
