import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Carga y memoriza fuentes TrueType con soporte Unicode completo para PDFs.
///
/// Evita las advertencias `Helvetica has no Unicode support` causadas por
/// tildes, símbolos (`—`, `•`, `S/`) o caracteres especiales en español,
/// con fallback seguro a Helvetica si falla la descarga de fuentes.
class PdfFontHelper {
  PdfFontHelper._();

  static pw.ThemeData? _cachedUnicodeTheme;

  /// Retorna un [pw.ThemeData] con fuentes Inter (Unicode) cacheadas.
  static Future<pw.ThemeData> loadUnicodeTheme() async {
    if (_cachedUnicodeTheme != null) return _cachedUnicodeTheme!;
    try {
      final results = await Future.wait([
        PdfGoogleFonts.interRegular(),
        PdfGoogleFonts.interBold(),
        PdfGoogleFonts.interItalic(),
      ]);
      final theme = pw.ThemeData.withFont(
        base: results[0],
        bold: results[1],
        italic: results[2],
      );
      _cachedUnicodeTheme = theme;
      return theme;
    } catch (_) {
      return pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        italic: pw.Font.helveticaOblique(),
      );
    }
  }
}
