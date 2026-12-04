import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';

class MovementsCard extends StatefulWidget {
  final AccountMovementEntity movement;
  final VoidCallback? onTap;

  const MovementsCard({super.key, required this.movement, this.onTap});

  @override
  State<MovementsCard> createState() => _MovementsCardState();
}

class _MovementsCardState extends State<MovementsCard> {
  bool _isHovered = false;
  static final _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');

  @override
  Widget build(BuildContext context) {
    final movement = widget.movement;
    final isIncome = movement.movementType == 'INCOME';
    final isExpense = movement.movementType == 'EXPENSE';
    final color =
        isIncome
            ? AppColors.tealText(context)
            : (isExpense
                ? AppColors.dangerText(context)
                : AppColors.infoText(context));
    final badgeBg =
        isIncome
            ? AppColors.tealBg(context)
            : (isExpense
                ? AppColors.dangerBg(context)
                : AppColors.infoText(context).withValues(alpha: 0.12));
    final icon =
        isIncome
            ? Icons.arrow_downward_rounded
            : (isExpense
                ? Icons.arrow_upward_rounded
                : Icons.swap_horiz_rounded);
    final symbol = FinancialCurrencyUtils.formatSymbol(movement.currencyCode);
    final mutedColor = AppColors.txtSecondary(context);
    final isZero = movement.amount == 0.0;
    final amountLabel =
        isZero
            ? '$symbol 0.00'
            : '${isIncome ? '+' : '-'} $symbol ${FinancialCurrencyUtils.formatPlainNumber(movement.amount.abs())}';

    return RepaintBoundary(
      child: MouseRegion(
        cursor:
            widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color:
                _isHovered
                    ? AppColors.surfHover(context)
                    : AppColors.surf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  _isHovered
                      ? AppColors.tealBorder(context)
                      : AppColors.brdSubtle(context),
              width: _isHovered ? 1.4 : 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 19),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            movement.description,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.txtPrimary(context),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 8,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.account_balance_wallet_rounded,
                                    size: 12,
                                    color: AppColors.tealText(context),
                                  ),
                                  const SizedBox(width: 4),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 140,
                                    ),
                                    child: Text(
                                      movement.accountName ?? 'Sin cuenta',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: mutedColor,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 12,
                                    color: AppColors.txtMuted(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _dateFormat.format(
                                      movement.createdAt.toLocal(),
                                    ),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: mutedColor,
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
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          amountLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: isZero ? mutedColor : color,
                            fontFeatures: AppColors.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          movement.createdByName?.split(' ').first ?? 'Sistema',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.txtMuted(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
