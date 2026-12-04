import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

class TypePill extends StatefulWidget {
  final String label;
  final int count;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const TypePill({
    super.key,
    required this.label,
    required this.count,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  @override
  State<TypePill> createState() => _TypePillState();
}

class _TypePillState extends State<TypePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final activeColor = widget.color ?? AppColors.brandPrimary(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color:
                widget.isSelected
                    ? activeColor
                    : (_hovered
                        ? AppColors.surfElevated(context)
                        : AppColors.surf(context)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color:
                  widget.isSelected
                      ? activeColor
                      : (_hovered
                          ? activeColor.withValues(alpha: 0.45)
                          : AppColors.brd(context)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      widget.isSelected ? FontWeight.bold : FontWeight.w600,
                  color:
                      widget.isSelected
                          ? Colors.white
                          : AppColors.txtSecondary(context),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color:
                      widget.isSelected
                          ? Colors.white.withValues(alpha: 0.24)
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.rowDividerLight),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${widget.count}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color:
                        widget.isSelected
                            ? Colors.white
                            : AppColors.txtSecondary(context),
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DateFilterChip extends StatefulWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const DateFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<DateFilterChip> createState() => _DateFilterChipState();
}

class _DateFilterChipState extends State<DateFilterChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandPrimary(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color:
                widget.isSelected
                    ? brand.withValues(alpha: 0.12)
                    : (_hovered
                        ? AppColors.surfElevated(context)
                        : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.isSelected ? brand : Colors.transparent,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: widget.isSelected ? FontWeight.bold : FontWeight.w500,
              color: widget.isSelected ? brand : AppColors.txtMuted(context),
            ),
          ),
        ),
      ),
    );
  }
}

class MovementsFilterToolbar extends StatelessWidget {
  final String typeFilter;
  final String dateFilter;
  final int totalCount;
  final int chargeCount;
  final int paymentCount;
  final void Function(String type) onTypeFilterChanged;
  final void Function(String date) onDateFilterChanged;

  const MovementsFilterToolbar({
    super.key,
    required this.typeFilter,
    required this.dateFilter,
    required this.totalCount,
    required this.chargeCount,
    required this.paymentCount,
    required this.onTypeFilterChanged,
    required this.onDateFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTotal =
        (chargeCount + paymentCount) > 0
            ? (chargeCount + paymentCount)
            : totalCount;

    final isDark = AppColors.isDark(context);
    final successColor = isDark ? AppColors.darkSuccessText : AppColors.success;
    final chargeColor =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brd(context)),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.02),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TypePill(
                      label: 'Todos',
                      count: effectiveTotal,
                      isSelected: typeFilter == 'ALL',
                      onTap: () => onTypeFilterChanged('ALL'),
                    ),
                    TypePill(
                      label: 'Abonos (-)',
                      count: paymentCount,
                      isSelected: typeFilter == 'PAYMENT',
                      color: successColor,
                      onTap: () => onTypeFilterChanged('PAYMENT'),
                    ),
                    TypePill(
                      label: 'Cargos (+)',
                      count: chargeCount,
                      isSelected: typeFilter == 'CHARGE',
                      color: chargeColor,
                      onTap: () => onTypeFilterChanged('CHARGE'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    DateFilterChip(
                      label: 'Todo',
                      isSelected: dateFilter == 'all',
                      onTap: () => onDateFilterChanged('all'),
                    ),
                    DateFilterChip(
                      label: 'Este mes',
                      isSelected: dateFilter == 'this_month',
                      onTap: () => onDateFilterChanged('this_month'),
                    ),
                    DateFilterChip(
                      label: 'Últimos 30 días',
                      isSelected: dateFilter == '30_days',
                      onTap: () => onDateFilterChanged('30_days'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
