import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

Widget closeShiftFieldLabel(String text, {required Color color}) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(
    text,
    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color),
  ),
);

class CloseShiftQuickFillChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const CloseShiftQuickFillChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.teal.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.brandPrimarySoft(context),
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ),
    );
  }
}

class CloseShiftSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final bool isHighlight;
  final Color? color;

  const CloseShiftSummaryRow(
    this.label,
    this.value, {
    super.key,
    this.subtitle,
    this.isHighlight = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isHighlight ? titleColor : mutedColor,
                  fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
                  fontSize: isHighlight ? 14 : 13,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.txtMuted(context),
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: color ?? titleColor,
            fontWeight: FontWeight.w700,
            fontSize: isHighlight ? 15.5 : 13,
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
      ],
    );
  }
}
