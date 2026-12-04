import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

class MovementsDashboardSummary extends StatelessWidget {
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;

  const MovementsDashboardSummary({
    super.key,
    required this.totalIncome,
    required this.totalExpense,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surf(context);
    final border = AppColors.brd(context);
    final divider = AppColors.dividerColor(context);
    final tealAccent = AppColors.tealText(context);
    final dangerAccent = AppColors.dangerText(context);

    final balance = totalIncome - totalExpense;
    final totalVolume = totalIncome + totalExpense;
    final incomeRatio =
        totalVolume > 0 ? (totalIncome / totalVolume).clamp(0.0, 1.0) : 0.0;
    final incomePct =
        totalVolume > 0
            ? '${(incomeRatio * 100).toStringAsFixed(1)}% del flujo'
            : 'Sin ingresos';
    final expensePct =
        totalVolume > 0
            ? '${((1 - incomeRatio) * 100).toStringAsFixed(1)}% del flujo'
            : 'Sin egresos';
    final netCaption =
        totalVolume == 0
            ? 'Sin movimientos'
            : (balance >= 0 ? 'Balance positivo' : 'Balance negativo');
    final symbol = FinancialCurrencyUtils.formatSymbol(currencyCode);
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _DashItem(
                    title: 'Ingresos',
                    amountText:
                        '$symbol ${FinancialCurrencyUtils.formatPlainNumber(totalIncome)}',
                    caption: incomePct,
                    color: tealAccent,
                    bgColor: AppColors.tealBg(context),
                    icon: Icons.arrow_downward_rounded,
                    alignStart: isWide,
                  ),
                ),
                Container(
                  width: 1,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: divider,
                ),
                Expanded(
                  child: _DashItem(
                    title: 'Egresos',
                    amountText:
                        '$symbol ${FinancialCurrencyUtils.formatPlainNumber(totalExpense)}',
                    caption: expensePct,
                    color: dangerAccent,
                    bgColor: AppColors.dangerBg(context),
                    icon: Icons.arrow_upward_rounded,
                    alignStart: isWide,
                  ),
                ),
                Container(
                  width: 1,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: divider,
                ),
                Expanded(
                  child: _DashItem(
                    title: isMixedCurrency ? 'Flujo Neto (Base)' : 'Flujo Neto',
                    amountText:
                        '${balance < 0 ? '-' : ''}$symbol ${FinancialCurrencyUtils.formatPlainNumber(balance.abs())}',
                    caption: netCaption,
                    color: balance >= 0 ? tealAccent : dangerAccent,
                    bgColor:
                        balance >= 0
                            ? AppColors.tealBg(context)
                            : AppColors.dangerBg(context),
                    icon: Icons.account_balance_wallet_rounded,
                    alignStart: isWide,
                  ),
                ),
              ],
            ),
            if (isMixedCurrency) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.chipBg(context),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.chipBorder(context)),
                  ),
                  child: Text(
                    'Monedas mixtas convertidas a moneda base',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.txtSecondary(context),
                    ),
                  ),
                ),
              ),
            ],
            if (totalVolume > 0) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth;
                  final incomeWidth = maxWidth * incomeRatio;
                  return Container(
                    height: 5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: dangerAccent.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: incomeWidth,
                      height: 5,
                      decoration: BoxDecoration(
                        color: tealAccent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashItem extends StatelessWidget {
  final String title;
  final String amountText;
  final String caption;
  final Color color;
  final Color bgColor;
  final IconData icon;
  final bool alignStart;

  const _DashItem({
    required this.title,
    required this.amountText,
    required this.caption,
    required this.color,
    required this.bgColor,
    required this.icon,
    required this.alignStart,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignStart ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment:
              alignStart ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, size: 11.5, color: color),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.txtSecondary(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          child: Text(
            amountText,
            key: ValueKey(amountText),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: alignStart ? 17 : 14.5,
              color: color,
              letterSpacing: -0.35,
              fontFeatures: AppColors.tabularFigures,
            ),
            textAlign: alignStart ? TextAlign.left : TextAlign.center,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.txtMuted(context),
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ],
    );
  }
}
