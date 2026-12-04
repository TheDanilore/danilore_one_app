import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_calendar_grid.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_picker_chrome.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_picker_tokens.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets_panel.dart';

/// Modal corporativo de selección de rango de fechas para el ERP.
///
/// Orquesta la selección responsiva (Dialog en Desktop/Tablet, BottomSheet en
/// Mobile) delegando tokens, presets acotados, grilla aislada y cabecera/pie a
/// subcomponentes modulares para minimizar RAM/GC en equipos de baja gama.
class AppDateRangePickerModal extends StatefulWidget {
  final DateTime initialStartDate;
  final DateTime initialEndDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const AppDateRangePickerModal({
    super.key,
    required this.initialStartDate,
    required this.initialEndDate,
    required this.firstDate,
    required this.lastDate,
  });

  /// Abre el selector de fechas adaptativo (Dialog en Desktop, BottomSheet en Mobile).
  static Future<DateTimeRange?> show(
    BuildContext context, {
    DateTime? initialStartDate,
    DateTime? initialEndDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final now = DateTime.now();
    final remembered =
        (initialStartDate == null && initialEndDate == null)
            ? DateRangePickerMemory.lastRange
            : null;
    final effectiveStart =
        initialStartDate ??
        remembered?.start ??
        now.subtract(const Duration(days: 7));
    final effectiveEnd = initialEndDate ?? remembered?.end ?? now;
    final effectiveFirst = firstDate ?? DateTime(2020, 1, 1);
    final effectiveLast = lastDate ?? now.add(const Duration(days: 365));

    final viewportSize = MediaQuery.sizeOf(context);
    final isDesktop = viewportSize.width >= 680;

    if (isDesktop) {
      return showDialog<DateTimeRange>(
        context: context,
        useRootNavigator: true,
        builder: (dialogContext) {
          final tokens = DateRangePickerTokens.of(dialogContext);
          return Dialog(
            backgroundColor: tokens.surface,
            elevation: 16,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: tokens.border),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780, maxHeight: 580),
              child: AppDateRangePickerModal(
                initialStartDate: effectiveStart,
                initialEndDate: effectiveEnd,
                firstDate: effectiveFirst,
                lastDate: effectiveLast,
              ),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<DateTimeRange>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final tokens = DateRangePickerTokens.of(sheetContext);
        return Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.90,
          ),
          child: SafeArea(
            child: AppDateRangePickerModal(
              initialStartDate: effectiveStart,
              initialEndDate: effectiveEnd,
              firstDate: effectiveFirst,
              lastDate: effectiveLast,
            ),
          ),
        );
      },
    );
  }

  @override
  State<AppDateRangePickerModal> createState() =>
      _AppDateRangePickerModalState();
}

class _AppDateRangePickerModalState extends State<AppDateRangePickerModal> {
  late DateTime _today;
  late DateTime _minDate;
  late DateTime _maxDate;
  late DateTime _startDate;
  late DateTime? _endDate;
  late DateTime _displayedMonth;
  late List<DateRangePreset> _presets;

  @override
  void initState() {
    super.initState();
    _initNormalizedState();
  }

  void _initNormalizedState() {
    _today = DateRangeUtils.normalizeDate(DateTime.now());
    _minDate = DateRangeUtils.normalizeDate(widget.firstDate);
    var rawMax = DateRangeUtils.normalizeDate(widget.lastDate);
    if (_minDate.isAfter(rawMax)) {
      rawMax = _minDate;
    }
    _maxDate = rawMax;

    var start = DateRangeUtils.clampDate(
      widget.initialStartDate,
      _minDate,
      _maxDate,
    );
    var end = DateRangeUtils.clampDate(
      widget.initialEndDate,
      _minDate,
      _maxDate,
    );
    if (end.isBefore(start)) {
      final tmp = start;
      start = end;
      end = tmp;
    }

    _startDate = start;
    _endDate = end;
    _displayedMonth = DateTime(_startDate.year, _startDate.month, 1);
    _presets = DateRangePresetsBuilder.buildModalPresets(
      firstDate: _minDate,
      lastDate: _maxDate,
      referenceNow: _today,
    );
  }

  void _onDayTapped(DateTime day) {
    AppFeedbackService.selectionClick();
    final normalizedDay = DateRangeUtils.clampDate(day, _minDate, _maxDate);
    setState(() {
      if (_endDate != null || normalizedDay.isBefore(_startDate)) {
        _startDate = normalizedDay;
        _endDate = null;
      } else {
        _endDate = normalizedDay;
      }
    });
  }

  void _applyPreset(DateRangePreset preset) {
    AppFeedbackService.selectionClick();
    setState(() {
      _startDate = preset.start;
      _endDate = preset.end;
      _displayedMonth = DateTime(_startDate.year, _startDate.month, 1);
    });
  }

  void _prevMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
        1,
      );
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + 1,
        1,
      );
    });
  }

  void _goToTodayMonth() {
    AppFeedbackService.selectionClick();
    setState(() {
      _displayedMonth = DateTime(_today.year, _today.month, 1);
    });
  }

  void _onApply() {
    AppFeedbackService.selectionClick();
    final effectiveEnd = _endDate ?? _startDate;
    final result = DateTimeRange(start: _startDate, end: effectiveEnd);
    DateRangePickerMemory.remember(result);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 680;
    final tokens = DateRangePickerTokens.of(context);
    final daysCount = DateRangeUtils.daysBetweenUtc(
      _startDate,
      _endDate ?? _startDate,
    );

    final canShowGoToToday =
        !_today.isBefore(_minDate) &&
        !_today.isAfter(_maxDate) &&
        (_displayedMonth.year != _today.year ||
            _displayedMonth.month != _today.month);

    final calendarGrid = DateRangeCalendarGrid(
      displayedMonth: _displayedMonth,
      startDate: _startDate,
      endDate: _endDate,
      minDate: _minDate,
      maxDate: _maxDate,
      today: _today,
      tokens: tokens,
      onDayTapped: _onDayTapped,
      onPrevMonth: _prevMonth,
      onNextMonth: _nextMonth,
      onGoToToday: canShowGoToToday ? _goToTodayMonth : null,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isDesktop) const AppSheetDragHandle(),
        DateRangePickerHeader(
          tokens: tokens,
          onClose: () => Navigator.of(context).pop(),
        ),
        Divider(height: 1, color: tokens.border),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child:
                isDesktop
                    ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: calendarGrid),
                        const SizedBox(width: 24),
                        Container(width: 1, height: 360, color: tokens.border),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 9,
                          child: DateRangePresetsPanel(
                            presets: _presets,
                            startDate: _startDate,
                            endDate: _endDate,
                            daysCount: daysCount,
                            tokens: tokens,
                            onPresetSelected: _applyPreset,
                          ),
                        ),
                      ],
                    )
                    : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DateRangePresetsChips(
                          presets: _presets,
                          startDate: _startDate,
                          endDate: _endDate,
                          tokens: tokens,
                          onPresetSelected: _applyPreset,
                        ),
                        const SizedBox(height: 16),
                        DateRangeInputCards(
                          startDate: _startDate,
                          endDate: _endDate,
                          tokens: tokens,
                        ),
                        const SizedBox(height: 20),
                        calendarGrid,
                      ],
                    ),
          ),
        ),
        Divider(height: 1, color: tokens.border),
        DateRangePickerFooter(
          startDate: _startDate,
          endDate: _endDate,
          tokens: tokens,
          onCancel: () => Navigator.of(context).pop(),
          onApply: _onApply,
        ),
      ],
    );
  }
}
