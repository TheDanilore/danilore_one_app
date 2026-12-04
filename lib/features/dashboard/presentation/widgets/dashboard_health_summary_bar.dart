import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Barra ejecutiva que resume la salud operativa de inventario y lotes críticos.
/// Stateless y sin ticker infinito (0% consumo CPU/GPU en reposo).
class DashboardHealthSummaryBar extends StatelessWidget {
  final int lowStockCount;
  final int criticalBatchesCount;

  const DashboardHealthSummaryBar({
    super.key,
    required this.lowStockCount,
    required this.criticalBatchesCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (lowStockCount == 0 && criticalBatchesCount == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color:
              isDark
                  ? AppColors.darkSurface
                  : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                isDark
                    ? const Color(0xFF059669).withValues(alpha: 0.35)
                    : AppColors.success.withValues(alpha: 0.25),
          ),
          boxShadow:
              isDark
                  ? []
                  : [
                    BoxShadow(
                      color: AppColors.success.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              'Inventario y Lotes Saludables · Cero Alertas Críticas',
              style: TextStyle(
                color: isDark ? const Color(0xFFF8FAFC) : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    final totalAlerts = lowStockCount + criticalBatchesCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:
            isDark
                ? const Color(0xFF78350F).withValues(alpha: 0.22)
                : AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark
                  ? const Color(0xFFB45309).withValues(alpha: 0.45)
                  : AppColors.warning.withValues(alpha: 0.3),
        ),
        boxShadow:
            isDark
                ? null
                : [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color:
                  isDark
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.2)
                      : AppColors.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFF59E0B),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$totalAlerts Alertas de Salud Operativa',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color:
                        isDark
                            ? const Color(0xFFF8FAFC)
                            : AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$lowStockCount stock bajo · $criticalBatchesCount lotes en alerta',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              if (criticalBatchesCount > 0) {
                context.go('/inventory?tab=batches');
              } else {
                context.go('/inventory');
              }
            },
            style: TextButton.styleFrom(
              foregroundColor:
                  isDark ? const Color(0xFFFBBF24) : AppColors.warning,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(44, 38),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Revisar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
