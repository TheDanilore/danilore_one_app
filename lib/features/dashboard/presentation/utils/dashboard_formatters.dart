import 'package:intl/intl.dart';

/// Resultado tipado de la variación porcentual real contra el período anterior.
class DashboardDeltaResult {
  final String text;
  final bool isPositive;
  final bool isNeutral;

  const DashboardDeltaResult({
    required this.text,
    required this.isPositive,
    required this.isNeutral,
  });
}

/// Formateadores memoizados y utilidades numéricas para el Dashboard.
///
/// Evita instanciar `NumberFormat` dentro de `build()` o en cada frame de animación,
/// y centraliza separadores de miles (`#,##0.00`) + símbolo de moneda dinámico.
class DashboardFormatters {
  DashboardFormatters._();

  static final NumberFormat _moneyNumberFmt = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _intFmt = NumberFormat('#,##0', 'en_US');

  /// Formatea un monto con símbolo de moneda dinámico y separadores de miles.
  /// Ejemplo: `formatMoney(81172.04, symbol: 'S/')` => `'S/ 81,172.04'`.
  static String formatMoney(num amount, {String symbol = 'S/'}) {
    final cleanSymbol = symbol.trim().isEmpty ? 'S/' : symbol.trim();
    final isNeg = amount < 0;
    final formatted = _moneyNumberFmt.format(amount.abs());
    return isNeg ? '-$cleanSymbol $formatted' : '$cleanSymbol $formatted';
  }

  /// Formatea montos enteros sin decimales con símbolo de moneda (ej. ejes/chips).
  static String formatMoneyCompact(num amount, {String symbol = 'S/'}) {
    final cleanSymbol = symbol.trim().isEmpty ? 'S/' : symbol.trim();
    final abs = amount.abs();
    final prefix = amount < 0 ? '-$cleanSymbol ' : '$cleanSymbol ';
    if (abs >= 1000000) {
      return '$prefix${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 10000) {
      return '$prefix${(abs / 1000).toStringAsFixed(1)}k';
    }
    return '$prefix${_intFmt.format(abs.round())}';
  }

  /// Formatea enteros con separadores de miles. Ejemplo: `2786` => `'2,786'`.
  static String formatInt(num value) => _intFmt.format(value.round());

  /// Calcula la variación porcentual REAL entre período actual y anterior.
  /// Nunca inventa porcentajes falsos cuando no hay base previa o ventas = 0.
  static DashboardDeltaResult computeRealDelta({
    required double current,
    required double previous,
  }) {
    if (previous <= 0) {
      if (current <= 0) {
        return const DashboardDeltaResult(
          text: 'Sin cambio',
          isPositive: false,
          isNeutral: true,
        );
      }
      return const DashboardDeltaResult(
        text: 'Nuevo',
        isPositive: true,
        isNeutral: false,
      );
    }

    final pct = ((current - previous) / previous) * 100.0;
    if (pct.abs() < 0.05) {
      return const DashboardDeltaResult(
        text: '0.0%',
        isPositive: false,
        isNeutral: true,
      );
    }

    return DashboardDeltaResult(
      text: '${pct.abs().toStringAsFixed(1)}%',
      isPositive: pct > 0,
      isNeutral: false,
    );
  }
}
