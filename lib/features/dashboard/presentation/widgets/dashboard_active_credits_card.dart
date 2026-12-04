import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';

/// Tarjeta ejecutiva de Créditos Vigentes y Cobranzas.
///
/// Corregido el renderizado de filas (sin `InkWell` huérfano ni `setState` de hover)
/// y la barra de uso de crédito con ancho acotado explícito (`76px`).
class DashboardActiveCreditsCard extends StatelessWidget {
  final List<CustomerCreditAgingEntity> activeCredits;
  final double? totalReceivablesGlobal;
  final int? totalReceivablesCount;
  final String currencySymbol;
  final VoidCallback? onHide;

  const DashboardActiveCreditsCard({
    super.key,
    required this.activeCredits,
    this.totalReceivablesGlobal,
    this.totalReceivablesCount,
    this.currencySymbol = 'S/',
    this.onHide,
  });

  Widget _buildAvatar(BuildContext context, String name) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final trimmed = name.trim();
    final parts =
        trimmed.isEmpty
            ? const ['C']
            : trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials =
        parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: brand.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: brand.withValues(alpha: isDark ? 0.42 : 0.25),
          width: 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: brand,
        ),
      ),
    );
  }

  Widget _buildRiskBadge(BuildContext context, String riskLevel) {
    final isDark = AppColors.isDark(context);
    final Color tone;
    final String label;

    switch (riskLevel) {
      case 'MOROSO':
        tone = isDark ? AppColors.darkDangerText : AppColors.dangerDark;
        label = 'Moroso (+30d)';
      case 'ATENCIÓN':
        tone = isDark ? AppColors.darkWarningText : AppColors.warningDark;
        label = 'Atención (+15d)';
      default:
        tone = isDark ? AppColors.darkSuccessText : AppColors.successDark;
        label = 'Al Día';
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

  void _openCreditMovements(BuildContext context, CustomerCreditAgingEntity c) {
    HapticFeedback.selectionClick();
    context.push(
      '/customer-credit-movements/${c.creditId}',
      extra: {
        'customerName': c.customerName,
        'currentDebt': c.currentDebt,
        'creditLimit': c.creditLimit,
        'customerId': c.customerId,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final credits = activeCredits;
    final canViewCredits = context.hasAnyPermission(const [
      AppPermissions.customersView,
      AppPermissions.reportsFinancial,
      AppPermissions.reportsSales,
    ]);

    final double listTotalDebt = credits.fold<double>(
      0.0,
      (sum, c) => sum + c.currentDebt,
    );
    final double totalDebt =
        (totalReceivablesGlobal != null && totalReceivablesGlobal! > 0)
            ? totalReceivablesGlobal!
            : listTotalDebt;
    final int totalCount =
        (totalReceivablesCount != null && totalReceivablesCount! > 0)
            ? totalReceivablesCount!
            : credits.length;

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
              // ── Header ────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: brand.withValues(
                              alpha: isDark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: brand.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Icon(
                            Icons.account_balance_wallet_outlined,
                            color: brand,
                            size: 20,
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
                                      'Créditos Vigentes y Cobranzas',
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
                                      color: brand.withValues(
                                        alpha: isDark ? 0.2 : 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: brand.withValues(alpha: 0.28),
                                      ),
                                    ),
                                    child: Text(
                                      'Por Cobrar',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: brand,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Deudas vigentes y tiempo promedio de pago',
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
                  if (canViewCredits) ...[
                    const SizedBox(width: 8),
                    HoverShortcutTooltip(
                      message: 'Abrir cartera completa de créditos',
                      child: TextButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          context.push('/customer-credits');
                        },
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: brand,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                        label: Text(
                          isMobile ? 'Ver' : 'Ver Todos',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // ── Summary Strip ─────────────────────────────────────────
              if (credits.isNotEmpty && totalDebt > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: brand.withValues(alpha: isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: brand.withValues(alpha: 0.26),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.payments_outlined, size: 15, color: brand),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Total pendiente de cobro: ${DashboardFormatters.formatMoney(totalDebt, symbol: currencySymbol)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.txtPrimary(context),
                            fontFeatures: AppColors.tabularFigures,
                          ),
                        ),
                      ),
                      Text(
                        totalCount == 1 ? '1 cliente' : '$totalCount clientes',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: brand,
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // ── Content ───────────────────────────────────────────────
              if (credits.isEmpty)
                _buildEmptyState(context, isDark)
              else if (isMobile)
                _buildMobileList(context, credits)
              else
                _buildDesktopTable(context, credits),
            ],
          ),
        );
      },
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
            '¡Cartera 100% al Día!',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No hay créditos pendientes de cobro en este momento.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.txtMuted(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<CustomerCreditAgingEntity> credits,
  ) {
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
              Expanded(flex: 4, child: Text('CLIENTE', style: headerStyle)),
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
                  'DEMORA EN PAGAR',
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'DIAGNÓSTICO',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        for (int index = 0; index < credits.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              color: AppColors.brd(context).withValues(alpha: 0.7),
            ),
          _DesktopCreditRow(
            credit: credits[index],
            index: index,
            currencySymbol: currencySymbol,
            avatar: _buildAvatar(context, credits[index].customerName),
            riskBadge: _buildRiskBadge(context, credits[index].riskLevel),
            onTap: () => _openCreditMovements(context, credits[index]),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<CustomerCreditAgingEntity> credits,
  ) {
    final isDark = AppColors.isDark(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;

    return Column(
      children: [
        for (final c in credits)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AdaptiveSurfaceCard(
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              enableHaptics: true,
              onTap: () => _openCreditMovements(context, c),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildAvatar(context, c.customerName),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.customerName,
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
                              c.currentDebtAgingLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.txtMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildRiskBadge(context, c.riskLevel),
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
                            'Deuda pendiente:',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.txtMuted(context),
                            ),
                          ),
                          Text(
                            DashboardFormatters.formatMoney(
                              c.currentDebt,
                              symbol: currencySymbol,
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: dangerTone,
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Demora promedio:',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.txtMuted(context),
                            ),
                          ),
                          Text(
                            c.totalPaymentsCount == 0
                                ? 'Sin pagos previos'
                                : (c.averagePaymentDays.round() == 1
                                    ? '~1 día'
                                    : '~${c.averagePaymentDays.round()} días'),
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

class _DesktopCreditRow extends StatefulWidget {
  final CustomerCreditAgingEntity credit;
  final int index;
  final String currencySymbol;
  final Widget avatar;
  final Widget riskBadge;
  final VoidCallback onTap;

  const _DesktopCreditRow({
    required this.credit,
    required this.index,
    required this.currencySymbol,
    required this.avatar,
    required this.riskBadge,
    required this.onTap,
  });

  @override
  State<_DesktopCreditRow> createState() => _DesktopCreditRowState();
}

class _DesktopCreditRowState extends State<_DesktopCreditRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;
    final c = widget.credit;
    final usageRatio = c.usagePercent.clamp(0.0, 1.0);
    final barColor = usageRatio > 0.85 ? dangerTone : brand;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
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
                            c.customerName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  _hovered
                                      ? brand
                                      : AppColors.txtPrimary(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.customerPhone ??
                                c.customerDocument ??
                                'Cliente Registrado',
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
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      DashboardFormatters.formatMoney(
                        c.currentDebt,
                        symbol: widget.currencySymbol,
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: dangerTone,
                        fontFeatures: AppColors.tabularFigures,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (c.creditLimit > 0) ...[
                      const SizedBox(height: 5),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0.0,
                          end: usageRatio < 0.06 ? 0.06 : usageRatio,
                        ),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder:
                            (context, value, _) => Container(
                              width: 76,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.brd(context),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: value,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'de ${DashboardFormatters.formatMoneyCompact(c.creditLimit, symbol: widget.currencySymbol)} lím.',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: AppColors.txtMuted(context),
                          fontFeatures: AppColors.tabularFigures,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfElevated(context),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_rounded, size: 13, color: brand),
                          const SizedBox(width: 4),
                          Text(
                            c.totalPaymentsCount == 0
                                ? 'Sin abonos'
                                : (c.averagePaymentDays.round() == 1
                                    ? '~1 día'
                                    : '~${c.averagePaymentDays.round()} días'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.txtSecondary(context),
                              fontFeatures: AppColors.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      c.currentDebtAgingLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.txtMuted(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: widget.riskBadge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
