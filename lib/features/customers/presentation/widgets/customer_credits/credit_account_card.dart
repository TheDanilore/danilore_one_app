import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_surface_card.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';

/// Tarjeta camaleónica de cuenta de crédito con soporte Dark/Light,
/// hover reactivo (120ms), figuras tabulares y feedback háptico táctil.
class CreditAccountCard extends StatelessWidget {
  final CustomerCreditEntity account;
  final VoidCallback onTap;
  final VoidCallback? onPayTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onReportTap;

  const CreditAccountCard({
    super.key,
    required this.account,
    required this.onTap,
    this.onPayTap,
    this.onHistoryTap,
    this.onReportTap,
  });

  bool get _isTouch =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return 'CL';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bool isUnlimited = account.isUnlimited;
    final double pct = account.usagePercent;
    final bool isMaxedOut = account.isMaxedOut;
    final bool isRisk = !isUnlimited && pct >= 0.8 && !isMaxedOut;

    final Color statusColor =
        !account.isActive || isMaxedOut
            ? AppColors.dangerText(context)
            : (isRisk
                ? AppColors.warningText(context)
                : (account.currentDebt > 0
                    ? AppColors.warningText(context)
                    : AppColors.successText(context)));

    return AdaptiveSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderRadius: AppColors.radius,
      borderColor: isMaxedOut ? AppColors.dangerBorder(context) : null,
      hoverBorderColor:
          isMaxedOut
              ? AppColors.dangerText(context).withValues(alpha: 0.6)
              : AppColors.brandPrimary(context).withValues(alpha: 0.4),
      enableHaptics: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary(
                    context,
                  ).withValues(alpha: isDark ? 0.20 : 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  _getInitials(account.customerName),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brandPrimarySoft(context),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.customerName ?? 'Cliente Desconocido',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.txtPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.customerDocument != null &&
                              account.customerDocument!.isNotEmpty
                          ? 'Doc: ${account.customerDocument}'
                          : (account.customerPhone != null &&
                                  account.customerPhone!.isNotEmpty
                              ? 'Tel: ${account.customerPhone}'
                              : 'Línea de Crédito'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.txtMutedAccessible(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(context, isMaxedOut, isRisk),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deuda actual',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.txtSecondary(context),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'S/ ${account.currentDebt.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          fontFeatures: AppColors.tabularFigures,
                          color:
                              account.currentDebt > 0
                                  ? (isMaxedOut || isRisk
                                      ? AppColors.dangerText(context)
                                      : AppColors.txtPrimary(context))
                                  : AppColors.successText(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isUnlimited
                          ? 'Disp.: Ilimitado'
                          : 'Disp.: S/ ${account.availableCredit.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppColors.tabularFigures,
                        color:
                            account.isActive
                                ? AppColors.tealText(context)
                                : AppColors.txtMutedAccessible(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isUnlimited
                          ? 'Límite: Sin límite (∞)'
                          : 'Límite: S/ ${account.creditLimit.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontFeatures: AppColors.tabularFigures,
                        color: AppColors.txtMutedAccessible(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(
                      begin: 0,
                      end: isUnlimited ? 0.0 : pct.clamp(0.0, 1.0),
                    ),
                    builder:
                        (_, val, _) => LinearProgressIndicator(
                          value: val,
                          minHeight: 6,
                          backgroundColor: AppColors.rowDivider(context),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            statusColor,
                          ),
                        ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                isUnlimited
                    ? 'Ilimitado (∞)'
                    : '${(pct * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppColors.tabularFigures,
                  color: statusColor,
                ),
              ),
            ],
          ),
          if (onPayTap != null ||
              onHistoryTap != null ||
              onReportTap != null) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: AppColors.rowDivider(context)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (onReportTap != null)
                    SizedBox(
                      height: 38,
                      child: TextButton.icon(
                        onPressed: () {
                          if (_isTouch) HapticFeedback.selectionClick();
                          onReportTap!();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 15,
                          color: AppColors.txtSecondary(context),
                        ),
                        label: Text(
                          'Reporte',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.txtSecondary(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (onHistoryTap != null)
                    SizedBox(
                      height: 38,
                      child: TextButton.icon(
                        onPressed: () {
                          if (_isTouch) HapticFeedback.selectionClick();
                          onHistoryTap!();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(
                          Icons.history_rounded,
                          size: 16,
                          color: AppColors.txtSecondary(context),
                        ),
                        label: Text(
                          'Historial',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.txtSecondary(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (onPayTap != null &&
                      account.isActive &&
                      account.currentDebt > 0)
                    SizedBox(
                      height: 38,
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          if (_isTouch) HapticFeedback.lightImpact();
                          onPayTap!();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.successBg(context),
                          foregroundColor: AppColors.successText(context),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.payments_rounded, size: 15),
                        label: const Text(
                          'Abonar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, bool isMaxedOut, bool isRisk) {
    final String label;
    final Color bg;
    final Color fg;
    final Color border;

    if (!account.isActive) {
      label = 'SUSPENDIDO';
      bg = AppColors.dangerBg(context);
      fg = AppColors.dangerText(context);
      border = AppColors.dangerBorder(context);
    } else if (isMaxedOut) {
      label = 'AL LÍMITE';
      bg = AppColors.dangerBg(context);
      fg = AppColors.dangerText(context);
      border = AppColors.dangerBorder(context);
    } else if (isRisk) {
      label = 'RIESGO';
      bg = AppColors.warningBg(context);
      fg = AppColors.warningText(context);
      border = AppColors.warningBorder(context);
    } else if (account.currentDebt > 0) {
      label = 'CON DEUDA';
      bg = AppColors.successBg(context);
      fg = AppColors.successText(context);
      border = AppColors.successBorder(context);
    } else {
      label = 'AL DÍA';
      bg = AppColors.chipBg(context);
      fg = AppColors.txtSecondary(context);
      border = AppColors.brd(context);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
