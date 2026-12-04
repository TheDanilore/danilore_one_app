import 'package:intl/intl.dart';

/// Utilidades puras de dominio para formateo monetario y normalización de tipos
/// financieros sin dependencias de Flutter/UI.
class FinancialCurrencyUtils {
  FinancialCurrencyUtils._();

  static final NumberFormat _amountFmt = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _penFmt = NumberFormat.currency(
    customPattern: 'S/ #,##0.00',
    decimalDigits: 2,
  );
  static final NumberFormat _usdFmt = NumberFormat.currency(
    customPattern: r'$ #,##0.00',
    decimalDigits: 2,
  );
  static final NumberFormat _eurFmt = NumberFormat.currency(
    customPattern: '€ #,##0.00',
    decimalDigits: 2,
  );

  /// Símbolo de moneda estandarizado para UI y reportes.
  static String formatSymbol(String currencyCode) {
    switch (currencyCode.toUpperCase().trim()) {
      case 'USD':
        return r'$';
      case 'EUR':
        return '€';
      case 'PEN':
      default:
        return 'S/';
    }
  }

  /// Formatea un monto con separador de miles y 2 decimales usando el símbolo correspondiente.
  static String formatAmount(double amount, {String currencyCode = 'PEN'}) {
    switch (currencyCode.toUpperCase().trim()) {
      case 'USD':
        return _usdFmt.format(amount);
      case 'EUR':
        return _eurFmt.format(amount);
      case 'PEN':
      default:
        return _penFmt.format(amount);
    }
  }

  /// Formatea solo el valor numérico (`1,234.50`) reutilizando instancia estática.
  static String formatPlainNumber(double amount) => _amountFmt.format(amount);

  /// Normaliza variantes históricas de tipo de cuenta (`BILLETERA_DIGITAL` → `DIGITAL`).
  static String normalizeAccountType(String type) {
    final upper = type.toUpperCase().trim();
    if (upper == 'BILLETERA_DIGITAL' || upper == 'WALLET') {
      return 'DIGITAL';
    }
    return upper;
  }

  /// Etiqueta legible para UI a partir del tipo normalizado.
  static String accountTypeLabel(String type) {
    switch (normalizeAccountType(type)) {
      case 'CAJA':
        return 'Caja';
      case 'BANCO':
        return 'Banco';
      case 'DIGITAL':
        return 'Billetera';
      case 'OTRO':
        return 'Otro';
      default:
        return type;
    }
  }
}
