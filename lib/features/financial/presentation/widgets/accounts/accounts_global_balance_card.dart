import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/config/performance_config.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

/// Tarjeta resumen interactiva de liquidez disponible agrupada por moneda.
/// Funciona además como selector de vista consolidada ("Todas las cuentas").
class AccountsGlobalBalanceCard extends StatefulWidget {
  final List<FinancialAccountEntity> activeAccounts;
  final bool isSelected;
  final VoidCallback? onTap;

  const AccountsGlobalBalanceCard({
    super.key,
    required this.activeAccounts,
    this.isSelected = true,
    this.onTap,
  });

  @override
  State<AccountsGlobalBalanceCard> createState() =>
      _AccountsGlobalBalanceCardState();
}

class _AccountsGlobalBalanceCardState extends State<AccountsGlobalBalanceCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    final totalsByCurrency = <String, double>{};
    for (final acc in widget.activeAccounts) {
      final code = acc.currencyCode.toUpperCase();
      totalsByCurrency[code] = (totalsByCurrency[code] ?? 0.0) + acc.balance;
    }

    final penTotal = totalsByCurrency['PEN'] ?? 0.0;
    final secondaryCurrencies =
        totalsByCurrency.entries
            .where(
              (e) =>
                  e.key != 'PEN' &&
                  (e.value != 0.0 || totalsByCurrency.length > 1),
            )
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key));

    // Si solo hay USD/EUR (sin cuentas PEN), mostrar la primera moneda como principal.
    final hasPen = totalsByCurrency.containsKey('PEN');
    final primaryCode =
        hasPen
            ? 'PEN'
            : (totalsByCurrency.isNotEmpty
                ? totalsByCurrency.keys.first
                : 'PEN');
    final primaryAmount =
        hasPen
            ? penTotal
            : (totalsByCurrency.isNotEmpty
                ? totalsByCurrency[primaryCode]!
                : 0.0);
    final extraCurrencies =
        hasPen
            ? secondaryCurrencies
            : secondaryCurrencies.where((e) => e.key != primaryCode).toList();

    final isInteractive = widget.onTap != null;
    final formattedPrimary = FinancialCurrencyUtils.formatAmount(
      primaryAmount,
      currencyCode: primaryCode,
    );

    final borderColor =
        widget.isSelected
            ? (dark
                ? AppColors.darkTealText.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.50))
            : (_isHovered
                ? (dark
                    ? AppColors.darkTealText.withValues(alpha: 0.40)
                    : Colors.white.withValues(alpha: 0.35))
                : (dark
                    ? AppColors.darkTealText.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.14)));

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: MouseRegion(
          cursor:
              isInteractive
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: PerformanceConfig.animDuration(
              const Duration(milliseconds: 160),
            ),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: AppColors.treasuryHeroGradient(
                context,
                isSelected: widget.isSelected,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor,
                width: widget.isSelected ? 1.5 : 1.0,
              ),
              boxShadow: [
                if (!dark && !PerformanceConfig.isLowPowerWeb)
                  BoxShadow(
                    color: AppColors.tealDark.withValues(
                      alpha: _isHovered ? 0.28 : 0.20,
                    ),
                    blurRadius: 6,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap:
                    isInteractive
                        ? () {
                          AppFeedbackService.selectionClick();
                          widget.onTap!();
                        }
                        : null,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -10,
                        bottom: -20,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 108,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.shield_outlined,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Balance Global Disponible',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isInteractive)
                                AnimatedContainer(
                                  duration: PerformanceConfig.animDuration(
                                    const Duration(milliseconds: 160),
                                  ),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        widget.isSelected
                                            ? Colors.white.withValues(
                                              alpha: 0.22,
                                            )
                                            : Colors.white.withValues(
                                              alpha: 0.12,
                                            ),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: widget.isSelected ? 0.35 : 0.18,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        widget.isSelected
                                            ? Icons.check_circle_rounded
                                            : Icons.layers_outlined,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        widget.isSelected
                                            ? 'Consolidado'
                                            : 'Ver todas',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${widget.activeAccounts.length} activas',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            switchInCurve: Curves.easeOutCubic,
                            child: Text(
                              formattedPrimary,
                              key: ValueKey(formattedPrimary),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                fontFeatures: AppColors.tabularFigures,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (!widget.isSelected && isInteractive)
                                ? '${widget.activeAccounts.length} cuentas activas · Toca para quitar filtro'
                                : '${widget.activeAccounts.length} cuentas activas',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (extraCurrencies.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final entry in extraCurrencies)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.22,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '${entry.key}: ${FinancialCurrencyUtils.formatAmount(entry.value, currencyCode: entry.key)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: AppColors.tabularFigures,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
