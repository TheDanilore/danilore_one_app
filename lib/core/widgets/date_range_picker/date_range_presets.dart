import 'package:flutter/material.dart';

/// Representa un acceso rápido precalculado y acotado a límites válidos.
class DateRangePreset {
  final String label;
  final DateTime start;
  final DateTime end;

  const DateRangePreset({
    required this.label,
    required this.start,
    required this.end,
  });

  DateTimeRange get range => DateTimeRange(start: start, end: end);
}

/// Utilidades puras e inmutables para cálculo y validación defensiva de fechas.
abstract final class DateRangeUtils {
  /// Normaliza una fecha a medianoche local (00:00:00) eliminando horas/ms.
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Compara si dos fechas representan el mismo día calendario.
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Compara si dos rangos cubren exactamente los mismos días de inicio y fin.
  static bool isRangeEqual(DateTimeRange a, DateTimeRange b) =>
      isSameDay(a.start, b.start) && isSameDay(a.end, b.end);

  /// Verifica si [date] está dentro del rango inclusivo [[start], [end]].
  static bool isInRange(DateTime date, DateTime start, DateTime end) {
    final normalizedDate = normalizeDate(date);
    final normalizedStart = normalizeDate(start);
    final normalizedEnd = normalizeDate(end);
    return !normalizedDate.isBefore(normalizedStart) &&
        !normalizedDate.isAfter(normalizedEnd);
  }

  /// Acota [date] de forma segura al intervalo inclusivo [[min], [max]].
  static DateTime clampDate(DateTime date, DateTime min, DateTime max) {
    final d = normalizeDate(date);
    final lo = normalizeDate(min);
    final hi = normalizeDate(max);
    final effectiveHi = lo.isAfter(hi) ? lo : hi;

    if (d.isBefore(lo)) return lo;
    if (d.isAfter(effectiveHi)) return effectiveHi;
    return d;
  }

  /// Calcula días calendario inclusive entre [start] y [end] usando UTC.
  ///
  /// Evita desfases de +-1 día en cambios de horario de verano (DST).
  static int daysBetweenUtc(DateTime start, DateTime end) {
    final utcStart = DateTime.utc(start.year, start.month, start.day);
    final utcEnd = DateTime.utc(end.year, end.month, end.day);
    final diff = utcEnd.difference(utcStart).inDays;
    return (diff < 0 ? 0 : diff) + 1;
  }
}

/// Formateador O(1) en español sin depender de asignaciones `DateFormat` ni
/// inicialización previa de `intl` (`initializeDateFormatting`).
abstract final class DateRangeFormatter {
  static const List<String> _monthsFull = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> _monthsShort = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  static String monthFull(int month) =>
      (month >= 1 && month <= 12) ? _monthsFull[month - 1] : '';

  static String monthShort(int month) =>
      (month >= 1 && month <= 12) ? _monthsShort[month - 1] : '';

  static String formatMonthYear(DateTime date) =>
      '${monthFull(date.month)} ${date.year}';

  static String formatNumericDdMmYyyy(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static String formatShortDate(DateTime date) =>
      '${date.day} ${monthShort(date.month)}, ${date.year}';

  static String formatFooterSummary(DateTime start, DateTime? end) {
    if (end == null) {
      return '${formatShortDate(start)} · 1 día (elige fin)';
    }
    if (DateRangeUtils.isSameDay(start, end)) {
      return '${formatShortDate(start)} · 1 día';
    }
    return '${formatShortDate(start)} – ${formatShortDate(end)}';
  }

  static String formatCompactPillLabel(DateTimeRange range) {
    final start = range.start;
    final end = range.end;
    if (DateRangeUtils.isSameDay(start, end)) {
      return '${start.day} ${monthShort(start.month)}';
    }
    if (start.month == end.month && start.year == end.year) {
      return '${start.day} - ${end.day} ${monthShort(start.month)}';
    }
    return '${start.day}/${start.month} - ${end.day}/${end.month}';
  }
}

/// Fuente única de verdad para calcular presets de fechas en todo el ERP.
abstract final class DateRangePresetsBuilder {
  /// Construye presets válidos y estrictamente acotados a [[firstDate], [lastDate]].
  static List<DateRangePreset> buildModalPresets({
    required DateTime firstDate,
    required DateTime lastDate,
    DateTime? referenceNow,
  }) {
    final minDate = DateRangeUtils.normalizeDate(firstDate);
    var maxDate = DateRangeUtils.normalizeDate(lastDate);
    if (minDate.isAfter(maxDate)) {
      maxDate = minDate;
    }

    final today = DateRangeUtils.normalizeDate(referenceNow ?? DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    final startOf7Days = today.subtract(const Duration(days: 6));
    final startOfThisMonth = DateTime(today.year, today.month, 1);
    final lastOfPrevMonth = startOfThisMonth.subtract(const Duration(days: 1));
    final firstOfPrevMonth = DateTime(
      lastOfPrevMonth.year,
      lastOfPrevMonth.month,
      1,
    );
    final startOf30Days = today.subtract(const Duration(days: 29));
    final startOfYear = DateTime(today.year, 1, 1);

    final candidates = <(String, DateTime, DateTime)>[
      ('Hoy', today, today),
      ('Ayer', yesterday, yesterday),
      ('Esta semana', startOfWeek, endOfWeek),
      ('Últimos 7 días', startOf7Days, today),
      ('Este mes', startOfThisMonth, today),
      ('Mes anterior', firstOfPrevMonth, lastOfPrevMonth),
      ('Últimos 30 días', startOf30Days, today),
      ('Año actual', startOfYear, today),
      ('Histórico', minDate, today),
    ];

    final result = <DateRangePreset>[];
    for (final (label, rawStart, rawEnd) in candidates) {
      final s = DateRangeUtils.normalizeDate(rawStart);
      final e = DateRangeUtils.normalizeDate(rawEnd);

      // Si todo el intervalo candidato cae fuera de los límites, omitirlo.
      if (e.isBefore(minDate) || s.isAfter(maxDate)) {
        continue;
      }

      final clampedStart = DateRangeUtils.clampDate(s, minDate, maxDate);
      final clampedEnd = DateRangeUtils.clampDate(e, minDate, maxDate);
      if (clampedStart.isAfter(clampedEnd)) {
        continue;
      }

      result.add(
        DateRangePreset(label: label, start: clampedStart, end: clampedEnd),
      );
    }

    return result;
  }

  /// Devuelve el nombre semántico del preset si coincide exactamente con [range].
  static String? matchPresetLabel(
    DateTimeRange range, {
    DateTime? referenceNow,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    final today = DateRangeUtils.normalizeDate(referenceNow ?? DateTime.now());
    final presets = buildModalPresets(
      firstDate: firstDate ?? DateTime(2020, 1, 1),
      lastDate: lastDate ?? DateTime(today.year + 1, 12, 31),
      referenceNow: today,
    );
    for (final preset in presets) {
      if (DateRangeUtils.isRangeEqual(preset.range, range)) {
        return preset.label;
      }
    }
    return null;
  }
}

/// Caché ligera L1 de sesión en memoria para recordar el último rango aplicado
/// cuando un llamador abre el selector sin fechas iniciales explícitas.
abstract final class DateRangePickerMemory {
  static DateTimeRange? _lastRange;

  static DateTimeRange? get lastRange => _lastRange;

  static void remember(DateTimeRange range) {
    final start = DateRangeUtils.normalizeDate(range.start);
    final end = DateRangeUtils.normalizeDate(range.end);
    _lastRange = DateTimeRange(
      start: start,
      end: end.isBefore(start) ? start : end,
    );
  }

  static void reset() {
    _lastRange = null;
  }
}
