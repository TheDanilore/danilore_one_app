import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_picker_tokens.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';

/// Grilla mensual interactiva aislada con `RepaintBoundary` y hover local.
///
/// Usa filas estáticas (`Column` + `Row`) en lugar de `GridView(shrinkWrap: true)`
/// y un `ValueNotifier<DateTime?>` local para evitar reconstruir todo el modal
/// al mover el cursor sobre las celdas.
class DateRangeCalendarGrid extends StatefulWidget {
  final DateTime displayedMonth;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime minDate;
  final DateTime maxDate;
  final DateTime today;
  final DateRangePickerTokens tokens;
  final ValueChanged<DateTime> onDayTapped;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onGoToToday;

  const DateRangeCalendarGrid({
    super.key,
    required this.displayedMonth,
    required this.startDate,
    required this.endDate,
    required this.minDate,
    required this.maxDate,
    required this.today,
    required this.tokens,
    required this.onDayTapped,
    required this.onPrevMonth,
    required this.onNextMonth,
    this.onGoToToday,
  });

  @override
  State<DateRangeCalendarGrid> createState() => _DateRangeCalendarGridState();
}

class _DateRangeCalendarGridState extends State<DateRangeCalendarGrid> {
  final ValueNotifier<DateTime?> _hoveredDate = ValueNotifier<DateTime?>(null);

  @override
  void didUpdateWidget(covariant DateRangeCalendarGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.endDate != null ||
        !DateRangeUtils.isSameDay(
          widget.displayedMonth,
          oldWidget.displayedMonth,
        )) {
      _hoveredDate.value = null;
    }
  }

  @override
  void dispose() {
    _hoveredDate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final canGoPrev = widget.displayedMonth.isAfter(
      DateTime(widget.minDate.year, widget.minDate.month, 1),
    );
    final canGoNext = widget.displayedMonth.isBefore(
      DateTime(widget.maxDate.year, widget.maxDate.month, 1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Navegación del mes: < Mes Año [Hoy] >
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: canGoPrev ? widget.onPrevMonth : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                color: tokens.navIcon,
                disabledColor: tokens.navIconDisabled,
                splashRadius: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        DateRangeFormatter.formatMonthYear(
                          widget.displayedMonth,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    if (widget.onGoToToday != null) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: widget.onGoToToday,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.accentBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Hoy',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.accentLight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: canGoNext ? widget.onNextMonth : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                color: tokens.navIcon,
                disabledColor: tokens.navIconDisabled,
                splashRadius: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Encabezado días de la semana
        const Row(
          children: [
            _WeekdayLabel('LU'),
            _WeekdayLabel('MA'),
            _WeekdayLabel('MI'),
            _WeekdayLabel('JU'),
            _WeekdayLabel('VI'),
            _WeekdayLabel('SA'),
            _WeekdayLabel('DO'),
          ],
        ),
        const SizedBox(height: 8),

        // Matriz estática aislada en su propio RepaintBoundary
        RepaintBoundary(
          child: MouseRegion(
            onExit: (_) {
              if (_hoveredDate.value != null) {
                _hoveredDate.value = null;
              }
            },
            child: ValueListenableBuilder<DateTime?>(
              valueListenable: _hoveredDate,
              builder: (context, hoveredDate, _) => _buildMatrix(hoveredDate),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMatrix(DateTime? hoveredDate) {
    final year = widget.displayedMonth.year;
    final month = widget.displayedMonth.month;
    final firstDayOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingDaysCount = firstDayOfMonth.weekday - 1;
    final prevMonthLastDay = DateTime(year, month, 0).day;
    final rowCount = ((leadingDaysCount + daysInMonth) / 7).ceil();

    final effectiveEnd =
        widget.endDate ??
        (hoveredDate != null && hoveredDate.isAfter(widget.startDate)
            ? hoveredDate
            : widget.startDate);

    final rows = <Widget>[];
    for (var row = 0; row < rowCount; row++) {
      final cells = <Widget>[];
      for (var col = 0; col < 7; col++) {
        final index = row * 7 + col;
        cells.add(
          Expanded(
            child: SizedBox(
              height: 36,
              child: _buildCell(
                index: index,
                year: year,
                month: month,
                leadingDaysCount: leadingDaysCount,
                daysInMonth: daysInMonth,
                prevMonthLastDay: prevMonthLastDay,
                effectiveEnd: effectiveEnd,
              ),
            ),
          ),
        );
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: row < rowCount - 1 ? 4 : 0),
          child: Row(children: cells),
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }

  Widget _buildCell({
    required int index,
    required int year,
    required int month,
    required int leadingDaysCount,
    required int daysInMonth,
    required int prevMonthLastDay,
    required DateTime effectiveEnd,
  }) {
    final tokens = widget.tokens;

    if (index < leadingDaysCount) {
      final dayNum = prevMonthLastDay - (leadingDaysCount - 1 - index);
      return Center(
        child: Text(
          '$dayNum',
          style: TextStyle(
            fontSize: 12,
            color: tokens.textDisabled,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }

    final dayNum = index - leadingDaysCount + 1;
    if (dayNum > daysInMonth) {
      final nextMonthDay = dayNum - daysInMonth;
      return Center(
        child: Text(
          '$nextMonthDay',
          style: TextStyle(
            fontSize: 12,
            color: tokens.textDisabled,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }

    final cellDate = DateTime(year, month, dayNum);
    final isStart = DateRangeUtils.isSameDay(cellDate, widget.startDate);
    final isEnd = DateRangeUtils.isSameDay(cellDate, effectiveEnd);
    final isBetween =
        DateRangeUtils.isInRange(cellDate, widget.startDate, effectiveEnd) &&
        !isStart &&
        !isEnd;
    final isSingleDay = isStart && isEnd;
    final isToday = DateRangeUtils.isSameDay(cellDate, widget.today);
    final isSelectable =
        !cellDate.isBefore(widget.minDate) && !cellDate.isAfter(widget.maxDate);

    return MouseRegion(
      cursor:
          isSelectable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (!isSelectable || widget.endDate != null) return;
        if (cellDate.isAfter(widget.startDate)) {
          final current = _hoveredDate.value;
          if (current == null || !DateRangeUtils.isSameDay(current, cellDate)) {
            _hoveredDate.value = cellDate;
          }
        } else if (_hoveredDate.value != null) {
          _hoveredDate.value = null;
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isSelectable ? () => widget.onDayTapped(cellDate) : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if ((isStart && !isSingleDay) ||
                (isEnd && !isSingleDay) ||
                isBetween)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.rangeBandBg,
                    borderRadius: BorderRadius.horizontal(
                      left: isStart ? const Radius.circular(20) : Radius.zero,
                      right: isEnd ? const Radius.circular(20) : Radius.zero,
                    ),
                  ),
                ),
              ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: (isStart || isEnd) ? tokens.accent : Colors.transparent,
                shape: BoxShape.circle,
                border:
                    (isToday && !isStart && !isEnd)
                        ? Border.all(color: tokens.accentLight, width: 1.5)
                        : null,
                boxShadow:
                    (isStart || isEnd)
                        ? [
                          BoxShadow(
                            color: tokens.dayShadowColor,
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                        : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '$dayNum',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      (isStart || isEnd)
                          ? FontWeight.w700
                          : (isBetween || isToday
                              ? FontWeight.w600
                              : FontWeight.w500),
                  color:
                      (isStart || isEnd)
                          ? Colors.white
                          : (isBetween
                              ? tokens.rangeBandText
                              : (isSelectable
                                  ? (isToday
                                      ? tokens.accentLight
                                      : tokens.textPrimary)
                                  : tokens.textDisabled)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;

  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}
