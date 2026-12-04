import 'package:intl/intl.dart';

/// Formateadores de fecha cacheados para evitar instanciar objetos ICU [DateFormat]
/// dentro de métodos `build()` de celdas y tarjetas de listas largas.
class AppDateFormats {
  AppDateFormats._();

  static DateFormat? _shortDateTimeEs;
  static DateFormat? _shortDateTimeYearEs;
  static DateFormat? _shortDateEs;

  static DateFormat _buildSafe(String pattern) {
    try {
      return DateFormat(pattern, 'es');
    } catch (_) {
      return DateFormat(pattern);
    }
  }

  static String formatShortDateTime(DateTime date, {int? currentYear}) {
    final local = date.toLocal();
    final refYear = currentYear ?? DateTime.now().year;
    if (local.year == refYear) {
      final fmt = _shortDateTimeEs ??= _buildSafe('dd MMM, hh:mm a');
      return fmt.format(local);
    }
    final fmt = _shortDateTimeYearEs ??= _buildSafe('dd MMM yyyy, hh:mm a');
    return fmt.format(local);
  }

  static String formatShortDate(DateTime date) {
    final fmt = _shortDateEs ??= _buildSafe('dd/MM/yyyy');
    return fmt.format(date.toLocal());
  }
}
