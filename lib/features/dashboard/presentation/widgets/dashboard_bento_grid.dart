import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_active_credits_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_admin_goal_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_best_sellers_table.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_sales_cards.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_stagnant_products_table.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_supplier_credits_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/expiring_batches_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers_card.dart';

/// Bento Grid adaptativo y balanceado para el Dashboard.
///
/// Columna izquierda Nivel 2: Inventario y Producto (Mayor Rotación, Sin Rotación, Lotes FEFO).
/// Columna derecha Nivel 2: Clientes y Cartera (Clientes VIP, Créditos Vigentes).
/// Cada tarjeta queda aislada en `RepaintBoundary` para minimizar repaints en gama baja.
class DashboardBentoGrid extends StatelessWidget {
  final DashboardLoaded state;
  final Set<String> visibleWidgets;
  final String currencySymbol;
  final void Function(String widgetId, bool isVisible) onToggleWidget;
  final VoidCallback onOpenAddWidgetSheet;

  const DashboardBentoGrid({
    super.key,
    required this.state,
    required this.visibleWidgets,
    this.currencySymbol = 'S/',
    required this.onToggleWidget,
    required this.onOpenAddWidgetSheet,
  });

  List<Widget> _withSpacers(List<Widget> list, double spacing) {
    if (list.isEmpty) return const [];
    final res = <Widget>[];
    for (int i = 0; i < list.length; i++) {
      res.add(RepaintBoundary(child: list[i]));
      if (i < list.length - 1) {
        res.add(SizedBox(height: spacing));
      }
    }
    return res;
  }

  Widget _buildEmptyWidgetsPlaceholder(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow:
            isDark
                ? null
                : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color:
                    isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                        : const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.dashboard_customize_outlined,
                size: 30,
                color:
                    isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Lienzo de Dashboard Vacío',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color:
                    isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                'No hay componentes visibles o con permisos activos. Personaliza tu vista añadiendo widgets clave en cualquier momento.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color:
                      isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onOpenAddWidgetSheet,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Añadir Widgets (Atajo: W)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = state.overview;

    final canViewSales = context.hasAnyPermission(const [
      AppPermissions.reportsSales,
      AppPermissions.reportsFinancial,
      AppPermissions.reportsView,
    ]);
    final canViewInventory = context.hasAnyPermission(const [
      AppPermissions.inventoryView,
      AppPermissions.reportsInventory,
    ]);

    // ── NIVEL 1: GRÁFICOS ANALÍTICOS Y METAS ──────────────────────────────
    final hasSpline =
        visibleWidgets.contains('profit_spline') &&
        overview != null &&
        canViewSales;
    final hasWeekly =
        visibleWidgets.contains('weekly_activity') &&
        overview != null &&
        canViewSales;
    final hasGoal =
        visibleWidgets.contains('radial_goal') &&
        (context.isAdmin || canViewSales);

    Widget? level1Widget;
    if (hasSpline && (hasWeekly || hasGoal)) {
      level1Widget = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: RepaintBoundary(
              child: SalesTrendCard(
                overview: overview,
                currencySymbol: currencySymbol,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasWeekly)
                  RepaintBoundary(
                    child: WeeklyActivityCard(
                      overview: overview,
                      currencySymbol: currencySymbol,
                    ),
                  ),
                if (hasWeekly && hasGoal) const SizedBox(height: 20),
                if (hasGoal)
                  const RepaintBoundary(child: DashboardAdminGoalCard()),
              ],
            ),
          ),
        ],
      );
    } else if (hasSpline) {
      level1Widget = RepaintBoundary(
        child: SalesTrendCard(
          overview: overview,
          currencySymbol: currencySymbol,
        ),
      );
    } else if (hasWeekly || hasGoal) {
      level1Widget = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasWeekly)
            Expanded(
              flex: 6,
              child: RepaintBoundary(
                child: WeeklyActivityCard(
                  overview: overview,
                  currencySymbol: currencySymbol,
                ),
              ),
            ),
          if (hasWeekly && hasGoal) const SizedBox(width: 20),
          if (hasGoal)
            const Expanded(
              flex: 6,
              child: RepaintBoundary(child: DashboardAdminGoalCard()),
            ),
        ],
      );
    }

    // ── NIVEL 2: BALANCE VISUAL (PRODUCTO/FEFO IZQ | CLIENTES/CRÉDITO DER) ─
    final hasBestSellers =
        visibleWidgets.contains('best_sellers') && canViewSales;
    final hasStagnant =
        visibleWidgets.contains('stagnant_products') && canViewInventory;
    final hasCustomers =
        visibleWidgets.contains('customer_segments') &&
        state.topCustomers.isNotEmpty &&
        canViewSales;
    final hasActiveCredits =
        visibleWidgets.contains('active_credits') &&
        (canViewSales || canViewInventory);
    final canViewSupplierPayables = context.hasAnyPermission(const [
      AppPermissions.purchasesView,
      AppPermissions.suppliersView,
      AppPermissions.reportsFinancial,
      AppPermissions.financialAccountsManage,
    ]);
    final hasSupplierCredits =
        visibleWidgets.contains('supplier_credits') && canViewSupplierPayables;
    final hasBatches =
        visibleWidgets.contains('expiring_batches') && canViewInventory;

    final leftLevel2 = <Widget>[
      if (hasBestSellers)
        DashboardBestSellersTable(
          bestSellers: state.sales.bestSellers,
          criticalBatches: state.criticalBatches,
          currencySymbol: currencySymbol,
        ),
      if (hasStagnant)
        DashboardStagnantProductsTable(
          stagnantProducts: state.stagnantProducts,
          totalCapitalGlobal: state.financialSummary.stagnantTotalCapital,
          totalCountGlobal: state.financialSummary.stagnantTotalCount,
          currencySymbol: currencySymbol,
        ),
      if (hasBatches) ExpiringBatchesCard(batches: state.criticalBatches),
    ];

    final rightLevel2 = <Widget>[
      if (hasCustomers)
        TopCustomersCard(
          customers: state.topCustomers,
          displayMode: TopCustomersDisplayMode.desktop,
          currencySymbol: currencySymbol,
        ),
      if (hasActiveCredits)
        DashboardActiveCreditsCard(
          activeCredits: state.activeCredits,
          totalReceivablesGlobal: state.financialSummary.receivablesTotal,
          totalReceivablesCount: state.financialSummary.receivablesCount,
          currencySymbol: currencySymbol,
        ),
      if (hasSupplierCredits)
        DashboardSupplierCreditsCard(
          supplierCredits: state.supplierCredits,
          totalPayablesGlobal: state.financialSummary.payablesTotal,
          totalSuppliersCount: state.financialSummary.payablesSupplierCount,
          pendingPurchaseOrdersAmount: state.financialSummary.payablesPoPending,
          pendingPurchaseOrdersCount: state.financialSummary.payablesPoCount,
          overdueDebt: state.financialSummary.payablesOverdue,
          currencySymbol: currencySymbol,
          onHide: () => onToggleWidget('supplier_credits', false),
        ),
    ];

    Widget? level2Widget;
    if (leftLevel2.isNotEmpty && rightLevel2.isNotEmpty) {
      level2Widget = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withSpacers(leftLevel2, 20),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withSpacers(rightLevel2, 20),
            ),
          ),
        ],
      );
    } else if (leftLevel2.isNotEmpty) {
      level2Widget = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _withSpacers(leftLevel2, 20),
      );
    } else if (rightLevel2.isNotEmpty) {
      level2Widget = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _withSpacers(rightLevel2, 20),
      );
    }

    final allLevels = <Widget>[
      if (level1Widget != null) level1Widget,
      if (level2Widget != null) level2Widget,
    ];

    if (allLevels.isEmpty) {
      return _buildEmptyWidgetsPlaceholder(context);
    }

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        final widgetId = details.data;
        if (!visibleWidgets.contains(widgetId)) {
          onToggleWidget(widgetId, true);
          AppFeedbackService.mediumImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Widget añadido al Dashboard con éxito'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Color(0xFF16A34A),
            ),
          );
        }
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;

        return Container(
          padding: EdgeInsets.all(isHovering ? 8 : 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border:
                isHovering
                    ? Border.all(color: const Color(0xFF2563EB), width: 2)
                    : null,
            color:
                isHovering
                    ? const Color(0xFFEFF6FF).withValues(alpha: 0.25)
                    : Colors.transparent,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _withSpacers(allLevels, 20),
          ),
        );
      },
    );
  }
}
