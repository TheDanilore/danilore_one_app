import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/config/performance_config.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_executive_widgets.dart';

/// Tarjeta ejecutiva de Cuentas por Pagar / Créditos a Proveedores.
///
/// Homologada al estándar HIG / Linear de [DashboardActiveCreditsCard]:
/// - Tabla estructurada con cabeceras en Tablet/Desktop y tarjetas táctiles en Móvil.
/// - Navegación con `context.push` hacia URL limpia `/supplier-credit-movements/:creditId`.
/// - Cifras tabulares (`AppColors.tabularFigures`), soporte Light/Dark mediante `AppColors`
///   y microinteracciones reactivas al hover / feedback háptico.
class DashboardSupplierCreditsCard extends StatelessWidget {
  final List<SupplierCreditPayableEntity> supplierCredits;
  final double totalPayablesGlobal;
  final int totalSuppliersCount;
  final double pendingPurchaseOrdersAmount;
  final int pendingPurchaseOrdersCount;
  final double overdueDebt;
  final String currencySymbol;
  final VoidCallback? onHide;

  const DashboardSupplierCreditsCard({
    super.key,
    required this.supplierCredits,
    this.totalPayablesGlobal = 0.0,
    this.totalSuppliersCount = 0,
    this.pendingPurchaseOrdersAmount = 0.0,
    this.pendingPurchaseOrdersCount = 0,
    this.overdueDebt = 0.0,
    this.currencySymbol = 'S/',
    this.onHide,
  });

  Future<void> _openCreditMovements(
    BuildContext context,
    SupplierCreditPayableEntity credit,
  ) async {
    HapticFeedback.selectionClick();
    if (credit.creditId.isEmpty) {
      await context.push('/supplier-credits');
      return;
    }
    final mutated = await context.push<bool>(
      '/supplier-credit-movements/${credit.creditId}',
      extra: {
        'supplierName': credit.supplierName,
        'currentDebt': credit.currentDebt,
        'creditLimit': credit.creditLimit,
      },
    );
    if (mutated == true && sl.isRegistered<DashboardCubit>()) {
      sl<DashboardCubit>().loadDashboardData(
        forceRefresh: true,
        background: true,
      );
    }
  }

  Widget _buildAvatar(BuildContext context, String name, Color tone) {
    final isDark = AppColors.isDark(context);
    final trimmed = name.trim();
    final parts =
        trimmed.isEmpty
            ? const ['P']
            : trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials =
        parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: tone.withValues(alpha: isDark ? 0.42 : 0.25),
          width: 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: tone,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String statusKey) {
    final isDark = AppColors.isDark(context);
    final Color tone;
    final String label;

    switch (statusKey) {
      case 'overdue':
        tone = isDark ? AppColors.darkDangerText : AppColors.dangerDark;
        label = 'Vencido';
      case 'due_soon':
        tone = isDark ? AppColors.darkWarningText : AppColors.warningDark;
        label = 'Próximo';
      default:
        tone = isDark ? AppColors.darkSuccessText : AppColors.successDark;
        label = 'Vigente';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tone.withValues(alpha: isDark ? 0.4 : 0.28),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: tone,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final warningTone =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;
    final double sumList = supplierCredits.fold(
      0.0,
      (sum, c) => sum + c.currentDebt,
    );
    final double displayTotal =
        totalPayablesGlobal > 0 ? totalPayablesGlobal : sumList;
    final int displayCount =
        totalSuppliersCount > 0 ? totalSuppliersCount : supplierCredits.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 620;

        return Container(
          padding: EdgeInsets.all(isMobile ? 16 : 22),
          decoration: BoxDecoration(
            color: AppColors.surf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.brd(context), width: 1.1),
            boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.03),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, isDark, isMobile, warningTone),
              const SizedBox(height: 14),
              _buildSummaryBanner(
                context,
                isDark,
                displayTotal,
                displayCount,
                warningTone,
              ),
              if (pendingPurchaseOrdersCount > 0) ...[
                const SizedBox(height: 10),
                _buildPendingOrdersChip(context, isDark),
              ],
              const SizedBox(height: 16),
              if (supplierCredits.isEmpty)
                _buildEmptyState(context, isDark)
              else if (isMobile)
                _buildMobileList(context, warningTone)
              else
                _buildDesktopTable(context, warningTone),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isDark,
    bool isMobile,
    Color warningTone,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: warningTone.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: warningTone.withValues(alpha: 0.28),
                  ),
                ),
                child: Icon(
                  Icons.local_shipping_outlined,
                  size: 20,
                  color: warningTone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Créditos a Proveedores',
                            style: TextStyle(
                              fontSize: isMobile ? 15 : 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.txtPrimary(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: warningTone.withValues(
                              alpha: isDark ? 0.2 : 0.1,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: warningTone.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            'Por Pagar',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: warningTone,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Obligaciones vigentes y vencimientos de pago',
                      style: TextStyle(
                        fontSize: isMobile ? 11 : 12,
                        color: AppColors.txtMuted(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        HoverShortcutTooltip(
          message: 'Abrir cartera completa de proveedores',
          child: TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/supplier-credits');
            },
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: warningTone,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 14),
            label: Text(
              isMobile ? 'Ver' : 'Ver Todos',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (onHide != null) ...[
          const SizedBox(width: 4),
          DashboardCardOptionsMenu(
            title: 'Créditos a Proveedores',
            onHide: onHide!,
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryBanner(
    BuildContext context,
    bool isDark,
    double total,
    int count,
    Color warningTone,
  ) {
    final hasOverdue = overdueDebt > 0;
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.dangerDark;
    final tone = hasOverdue ? dangerTone : warningTone;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.28), width: 0.8),
      ),
      child: Row(
        children: [
          Icon(
            hasOverdue
                ? Icons.warning_amber_rounded
                : Icons.receipt_long_rounded,
            size: 16,
            color: tone,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Deuda total por pagar: ${DashboardFormatters.formatMoney(total, symbol: currencySymbol)}'
              '${hasOverdue ? ' (${DashboardFormatters.formatMoney(overdueDebt, symbol: currencySymbol)} vencida)' : ''}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.txtPrimary(context),
                fontFeatures: AppColors.tabularFigures,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            count == 1 ? '1 proveedor' : '$count proveedores',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: tone,
              fontFeatures: AppColors.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingOrdersChip(BuildContext context, bool isDark) {
    final brand = AppColors.brandPrimary(context);
    return _HoverableSubBanner(
      onTap: () {
        HapticFeedback.selectionClick();
        context.push('/purchase-orders');
      },
      child: Row(
        children: [
          Icon(Icons.pending_actions_rounded, size: 15, color: brand),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$pendingPurchaseOrdersCount orden(es) directa(s) por pagar: ${DashboardFormatters.formatMoney(pendingPurchaseOrdersAmount, symbol: currencySymbol)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.txtPrimary(context),
                fontFeatures: AppColors.tabularFigures,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: AppColors.txtMuted(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    final successTone = isDark ? AppColors.darkSuccessText : AppColors.success;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfElevated(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brd(context)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: successTone.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.verified_outlined, size: 26, color: successTone),
          ),
          const SizedBox(height: 12),
          Text(
            'Sin créditos pendientes con proveedores',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Todas tus cuentas por pagar con proveedores están al día.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.txtMuted(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(BuildContext context, Color warningTone) {
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.txtMuted(context),
    );
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfElevated(context),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(width: 28, child: Text('#', style: headerStyle)),
              Expanded(flex: 4, child: Text('PROVEEDOR', style: headerStyle)),
              Expanded(
                flex: 3,
                child: Text(
                  'DEUDA ACTUAL',
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'VENCIMIENTO / DÍAS',
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'ESTADO',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        for (int index = 0; index < supplierCredits.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              color: AppColors.brd(context).withValues(alpha: 0.7),
            ),
          _DesktopSupplierCreditRow(
            credit: supplierCredits[index],
            index: index,
            currencySymbol: currencySymbol,
            avatar: _buildAvatar(
              context,
              supplierCredits[index].supplierName,
              warningTone,
            ),
            statusBadge: _buildStatusBadge(
              context,
              supplierCredits[index].statusKey,
            ),
            onTap: () => _openCreditMovements(context, supplierCredits[index]),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileList(BuildContext context, Color warningTone) {
    final isDark = AppColors.isDark(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.dangerDark;

    return Column(
      children: [
        for (final credit in supplierCredits)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AdaptiveSurfaceCard(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              enableHaptics: true,
              onTap: () => _openCreditMovements(context, credit),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildAvatar(context, credit.supplierName, warningTone),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              credit.supplierName,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.txtPrimary(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${credit.supplierRuc != null ? 'RUC ${credit.supplierRuc} · ' : ''}${credit.daysWithDebt == 1 ? '1 día con deuda' : '${credit.daysWithDebt} días con deuda'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.txtMuted(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(context, credit.statusKey),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Deuda por pagar:',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.txtMuted(context),
                            ),
                          ),
                          Text(
                            DashboardFormatters.formatMoney(
                              credit.currentDebt,
                              symbol: currencySymbol,
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color:
                                  credit.statusKey == 'overdue'
                                      ? dangerTone
                                      : AppColors.txtPrimary(context),
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Línea de crédito:',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.txtMuted(context),
                            ),
                          ),
                          Text(
                            credit.creditLimit > 0
                                ? DashboardFormatters.formatMoney(
                                  credit.creditLimit,
                                  symbol: currencySymbol,
                                )
                                : 'Sin límite',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.txtSecondary(context),
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _HoverableSubBanner extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _HoverableSubBanner({required this.child, required this.onTap});

  @override
  State<_HoverableSubBanner> createState() => _HoverableSubBannerState();
}

class _HoverableSubBannerState extends State<_HoverableSubBanner> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandPrimary(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: PerformanceConfig.animDuration(
            const Duration(milliseconds: 120),
          ),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color:
                _hovered
                    ? brand.withValues(alpha: 0.08)
                    : AppColors.surfElevated(context),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color:
                  _hovered
                      ? brand.withValues(alpha: 0.4)
                      : AppColors.brd(context),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _DesktopSupplierCreditRow extends StatefulWidget {
  final SupplierCreditPayableEntity credit;
  final int index;
  final String currencySymbol;
  final Widget avatar;
  final Widget statusBadge;
  final VoidCallback onTap;

  const _DesktopSupplierCreditRow({
    required this.credit,
    required this.index,
    required this.currencySymbol,
    required this.avatar,
    required this.statusBadge,
    required this.onTap,
  });

  @override
  State<_DesktopSupplierCreditRow> createState() =>
      _DesktopSupplierCreditRowState();
}

class _DesktopSupplierCreditRowState extends State<_DesktopSupplierCreditRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.dangerDark;
    final warningTone =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;
    final credit = widget.credit;
    final ratio = credit.utilizationRatio.clamp(0.0, 1.0);
    final barColor =
        credit.statusKey == 'overdue'
            ? dangerTone
            : (ratio > 0.85 ? warningTone : brand);

    final daysLabel =
        credit.daysWithDebt == 1
            ? '1 día con deuda'
            : '${credit.daysWithDebt} días con deuda';
    final dueLabel =
        credit.nextDueDate != null
            ? 'Vence ${DateFormat('d MMM', 'es').format(credit.nextDueDate!.toLocal())}'
            : 'Plazo ${credit.paymentTermsDays}d';

    return HoverShortcutTooltip(
      message: 'Ver historial y amortizaciones de ${credit.supplierName}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: PerformanceConfig.animDuration(
              const Duration(milliseconds: 120),
            ),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color:
                  _hovered
                      ? brand.withValues(alpha: isDark ? 0.1 : 0.045)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '${widget.index + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.txtMuted(context),
                      fontFeatures: AppColors.tabularFigures,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      widget.avatar,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              credit.supplierName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.txtPrimary(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              credit.supplierRuc != null &&
                                      credit.supplierRuc!.isNotEmpty
                                  ? 'RUC ${credit.supplierRuc}'
                                  : 'Proveedor',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.txtMuted(context),
                                fontFeatures: AppColors.tabularFigures,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        DashboardFormatters.formatMoney(
                          credit.currentDebt,
                          symbol: widget.currencySymbol,
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color:
                              credit.statusKey == 'overdue'
                                  ? dangerTone
                                  : AppColors.txtPrimary(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                      if (credit.creditLimit > 0) ...[
                        const SizedBox(height: 3),
                        SizedBox(
                          width: 76,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 3.5,
                              backgroundColor: AppColors.brd(context),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                barColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'de ${DashboardFormatters.formatMoney(credit.creditLimit, symbol: widget.currencySymbol)} lim.',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: AppColors.txtMuted(context),
                            fontFeatures: AppColors.tabularFigures,
                          ),
                        ),
                      ] else
                        Text(
                          'Sin límite definido',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: AppColors.txtMuted(context),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        dueLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.txtPrimary(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        daysLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.txtMuted(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: widget.statusBadge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
