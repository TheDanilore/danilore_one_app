import 'package:intl/intl.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';

/// Utilidades memoizadas de formateo monetario y numérico para el módulo Catálogo.
///
/// Evita instanciar `NumberFormat` dentro de `build()`, centraliza los
/// separadores de miles (`#,##0.00` / `#,##0`) y garantiza resolución segura
/// de precios sin operadores `!` susceptibles a crash en runtime.
class CatalogFormatters {
  CatalogFormatters._();

  static final NumberFormat _moneyFmt = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _intFmt = NumberFormat('#,##0', 'en_US');

  static String _cleanSymbol(String symbol) {
    final trimmed = symbol.trim();
    return trimmed.isEmpty ? 'S/' : trimmed;
  }

  /// Formatea un monto con símbolo de moneda dinámico y separador de miles.
  /// Ejemplo: `formatMoney(1250.5, symbol: 'S/')` => `'S/ 1,250.50'`.
  static String formatMoney(num amount, {String symbol = 'S/'}) {
    final sym = _cleanSymbol(symbol);
    final neg = amount < 0;
    final formatted = _moneyFmt.format(amount.abs());
    return neg ? '-$sym $formatted' : '$sym $formatted';
  }

  /// Formatea enteros con separador de miles. Ejemplo: `5128` => `'5,128'`.
  static String formatInt(num value) => _intFmt.format(value.round());

  /// Devuelve el rango de costo de compra `(min, max)` entre las variantes que
  /// exponen `unitCost` (null si no hay variantes o si el usuario no tiene permiso
  /// `products.costs_view` y el servidor enmascaró el campo).
  static ({double min, double max})? costRange(ProductEntity product) {
    if (product.productVariants.isEmpty) return null;
    final costs = <double>[
      for (final v in product.productVariants)
        if (v.unitCost != null) v.unitCost!.toDouble(),
    ];
    if (costs.isEmpty) return null;
    var minVal = costs.first;
    var maxVal = costs.first;
    for (final c in costs.skip(1)) {
      if (c < minVal) minVal = c;
      if (c > maxVal) maxVal = c;
    }
    return (min: minVal, max: maxVal);
  }

  /// Formatea el costo de compra de referencia (con prefijo `Desde` si varía).
  static String? formatCostPrice(
    ProductEntity product, {
    String symbol = 'S/',
  }) {
    final range = costRange(product);
    if (range == null) return null;
    final formatted = formatMoney(range.min, symbol: symbol);
    final isMulti = product.productVariants.length > 1 && range.max > range.min;
    return isMulti ? 'Desde $formatted' : formatted;
  }

  /// Formatea de forma 100% null-safe el precio de venta de un producto.
  /// Nunca lanza excepción aunque `displaySalePrice` sea null y `minSalePrice` no.
  static String? formatSalePrice(
    ProductEntity product, {
    String symbol = 'S/',
  }) {
    final minPrice = product.minSalePrice;
    final displayPrice = product.displaySalePrice;
    final isMulti = product.productVariants.length > 1;

    if (isMulti && minPrice != null) {
      return 'Desde ${formatMoney(minPrice, symbol: symbol)}';
    }
    final effective = displayPrice ?? minPrice;
    if (effective == null) return null;
    return formatMoney(effective, symbol: symbol);
  }
}
