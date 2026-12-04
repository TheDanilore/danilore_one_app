import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_date_range_picker_modal.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';

/// Selector de fechas adaptativo para barras de herramientas y cabeceras:
/// - Desktop (>= 680px): abre [AppDateRangePickerModal] en Dialog centrado.
/// - Mobile (< 680px): abre [AppDateRangePickerModal] en Modal BottomSheet.
/// - Muestra etiquetas semánticas consistentes ("Hoy", "Este mes", etc.)
///   y suprime callbacks redundantes si el rango aplicado no cambió (Zero-Shimmer).
class DateFilterCalendar extends StatelessWidget {
  final DateTimeRange? dateRange;
  final ValueChanged<DateTimeRange> onDateRangeSelected;
  final VoidCallback onClear;
  final bool isExpanded;
  final double? height;
  final BorderRadius? borderRadius;

  const DateFilterCalendar({
    super.key,
    required this.dateRange,
    required this.onDateRangeSelected,
    required this.onClear,
    this.isExpanded = false,
    this.height,
    this.borderRadius,
  });

  String _getRangeLabel() {
    if (dateRange == null) {
      return isExpanded ? 'Seleccionar fechas' : 'Fechas';
    }
    return DateRangePresetsBuilder.matchPresetLabel(dateRange!) ??
        DateRangeFormatter.formatCompactPillLabel(dateRange!);
  }

  Future<void> _openCustomPicker(BuildContext context) async {
    final now = DateTime.now();
    final picked = await AppDateRangePickerModal.show(
      context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialStartDate: dateRange?.start,
      initialEndDate: dateRange?.end,
    );

    if (picked == null) return;

    // Guardia Zero-Shimmer: no disparar recarga ni shimmers si el rango no cambió.
    if (dateRange != null && DateRangeUtils.isRangeEqual(picked, dateRange!)) {
      return;
    }

    onDateRangeSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final hasDate = dateRange != null;
    final label = _getRangeLabel();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.teal;
    final accentText = isDark ? const Color(0xFF2DD4BF) : AppColors.tealDark;
    final effectiveRadius = borderRadius ?? BorderRadius.circular(20);

    return Tooltip(
      message: 'Filtrar por período',
      child: Container(
        height: isExpanded ? null : (height ?? 36),
        padding: EdgeInsets.only(
          left: 12,
          right: hasDate ? 6 : 10,
          top: isExpanded ? 10 : 0,
          bottom: isExpanded ? 10 : 0,
        ),
        decoration: BoxDecoration(
          color:
              hasDate
                  ? accent.withValues(alpha: isDark ? 0.18 : 0.10)
                  : (isDark ? AppColors.darkSurfaceElevated : Colors.white),
          borderRadius: effectiveRadius,
          border: Border.all(
            color:
                hasDate
                    ? accent
                    : (isDark
                        ? AppColors.darkBorderSubtle
                        : const Color(0xFFCBD5E1)),
            width: hasDate ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              fit: isExpanded ? FlexFit.tight : FlexFit.loose,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: effectiveRadius,
                  onTap: () => _openCustomPicker(context),
                  child: Row(
                    mainAxisSize:
                        isExpanded ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 14,
                        color:
                            hasDate
                                ? accentText
                                : (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary),
                      ),
                      const SizedBox(width: 6),
                      if (isExpanded)
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  hasDate
                                      ? accentText
                                      : (isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.textPrimary),
                            ),
                          ),
                        )
                      else
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                hasDate ? FontWeight.w800 : FontWeight.w600,
                            color:
                                hasDate
                                    ? accentText
                                    : (isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary),
                          ),
                        ),
                      if (!hasDate) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color:
                              isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (hasDate) ...[
              const SizedBox(width: 6),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onClear,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.25 : 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: accentText,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
