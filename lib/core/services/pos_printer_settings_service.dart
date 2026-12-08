import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:danilore_one_app/core/services/pos_printer_test_ticket_generator.dart'
    deferred as test_ticket;

/// Servicio centralizado de configuración y utilidades para Impresoras Térmicas POS.
class PosPrinterSettingsService {
  static const String _keyPaperWidth = 'pos_printer_paper_width';
  static const String _keyAutoPrint = 'pos_printer_auto_print';
  static const String _keyCopies = 'pos_printer_copies';
  static const String _keyShowLogo = 'pos_printer_show_logo';
  static const String _keyFooterMessage = 'pos_printer_footer_message';

  static final ValueNotifier<String> paperWidthNotifier = ValueNotifier<String>(
    '80mm',
  );
  static final ValueNotifier<bool> autoPrintNotifier = ValueNotifier<bool>(
    false,
  );
  static final ValueNotifier<int> copiesNotifier = ValueNotifier<int>(1);
  static final ValueNotifier<bool> showLogoNotifier = ValueNotifier<bool>(true);
  static final ValueNotifier<String>
  footerMessageNotifier = ValueNotifier<String>(
    '¡Gracias por su compra! Conserve este comprobante para cualquier reclamo o garantía.',
  );

  static bool _initialized = false;

  /// Carga la configuración inicial desde SharedPreferences.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      paperWidthNotifier.value = prefs.getString(_keyPaperWidth) ?? '80mm';
      autoPrintNotifier.value = prefs.getBool(_keyAutoPrint) ?? false;
      copiesNotifier.value = prefs.getInt(_keyCopies) ?? 1;
      showLogoNotifier.value = prefs.getBool(_keyShowLogo) ?? true;
      footerMessageNotifier.value =
          prefs.getString(_keyFooterMessage) ??
          '¡Gracias por su compra! Conserve este comprobante para cualquier reclamo o garantía.';
    } catch (_) {}
  }

  static Future<void> setPaperWidth(String width) async {
    paperWidthNotifier.value = width;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPaperWidth, width);
  }

  static Future<void> setAutoPrint(bool value) async {
    autoPrintNotifier.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoPrint, value);
  }

  static Future<void> setCopies(int copies) async {
    copiesNotifier.value = copies;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCopies, copies);
  }

  static Future<void> setShowLogo(bool value) async {
    showLogoNotifier.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowLogo, value);
  }

  static Future<void> setFooterMessage(String message) async {
    footerMessageNotifier.value = message;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFooterMessage, message);
  }

  /// Genera e imprime un ticket térmico de prueba para calibrar la impresora.
  static Future<bool> printTestTicket({
    required String businessName,
    required String taxId,
    required String address,
    required String phone,
    String currencySymbol = 'S/',
  }) async {
    await test_ticket.loadLibrary();
    return test_ticket.generateAndPrintTestTicket(
      businessName: businessName,
      taxId: taxId,
      address: address,
      phone: phone,
      paperWidth: paperWidthNotifier.value,
      footerMessage: footerMessageNotifier.value,
      currencySymbol: currencySymbol,
    );
  }
}
