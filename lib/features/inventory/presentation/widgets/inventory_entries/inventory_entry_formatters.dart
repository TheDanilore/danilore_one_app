import 'package:intl/intl.dart';

/// Formateadores estáticos compartidos para el módulo de Entradas de Inventario.
/// Evita instanciar [DateFormat] en cada `build()` y garantiza conversión a hora local.
class InventoryEntryFormatters {
  const InventoryEntryFormatters._();

  static final DateFormat _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _dateFmt = DateFormat('dd/MM/yyyy');

  static String formatLocalDateTime(DateTime? dt) {
    if (dt == null) return '—';
    return _dateTimeFmt.format(dt.toLocal());
  }

  static String formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return _dateFmt.format(dt.toLocal());
  }

  static String formatShortId(String id) {
    if (id.isEmpty) return '—';
    final prefix = id.length >= 8 ? id.substring(0, 8) : id;
    return '#${prefix.toUpperCase()}';
  }

  static String formatQuantity(double qty) {
    if (qty % 1 == 0) return qty.toInt().toString();
    return qty
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
