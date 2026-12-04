import 'package:flutter/foundation.dart';

/// Helper centralizado para generar etiquetas de atajos de teclado consistentes.
///
/// Todos los comandos con modificador usan `Alt` (en Web, Windows, macOS y Linux)
/// para evitar cualquier conflicto con atajos del sistema o navegador (`Ctrl+C`, `Ctrl+V`, etc.).
class AppShortcutLabels {
  AppShortcutLabels._();

  static bool get isApple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Modificador estándar unificado para atajos de la aplicación: `'Alt'`
  static String get mod => 'Alt';

  /// Prefijo con signo `'+'`: `'Alt+'`
  static String get modPlus => 'Alt+';

  /// Etiqueta compacta de búsqueda: `'Alt K'`
  static String get search => 'Alt K';

  /// Etiqueta con signo: `'Alt+K'`
  static String get searchPlus => 'Alt+K';

  /// Etiqueta para nuevo registro: `'Alt+N'`
  static String get newRecord => 'Alt+N';

  /// Etiqueta para alternar vistas: `'Alt+V'`
  static String get toggleView => 'Alt+V';

  /// Etiqueta para atajos numéricos de pestañas: `'Alt+1'`, `'Alt+2'`, ...
  static String tab(int index) => 'Alt+$index';
}
