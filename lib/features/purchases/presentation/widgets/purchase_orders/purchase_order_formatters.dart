import 'package:intl/intl.dart';

/// Formateadores estáticos compartidos para el módulo de Órdenes de Compra.
/// Evita instanciar [DateFormat] en cada `build()` y garantiza conversión a hora local.
class PurchaseOrderFormatters {
  const PurchaseOrderFormatters._();

  static final DateFormat _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm', 'es');
  static final DateFormat _tableDateTimeFmt = DateFormat(
    'dd MMM, hh:mm a',
    'es',
  );
  static final DateFormat _shortDateFmt = DateFormat('dd MMM yyyy', 'es');

  static String formatLocalDateTime(DateTime? dt) {
    if (dt == null) return '—';
    return _dateTimeFmt.format(dt.toLocal());
  }

  static String formatTableDateTime(DateTime? dt) {
    if (dt == null) return '—';
    return _tableDateTimeFmt.format(dt.toLocal());
  }

  static String formatShortLocalDate(DateTime? dt) {
    if (dt == null) return '—';
    return _shortDateFmt.format(dt.toLocal());
  }

  static String formatShortId(String id) {
    if (id.isEmpty) return '—';
    final prefix = id.length >= 8 ? id.substring(0, 8) : id;
    return '#${prefix.toUpperCase()}';
  }
}
