import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/utils/hardware_barcode_gun_detector.dart';

/// Manejador dedicado de atajos de teclado y lectura de pistola HID para
/// [AdminCatalogScreen], respetando aislamiento estricto de foco (no intercepta
/// Ctrl+V / Cmd+V / Ctrl+C / escritura dentro de campos editables).
class CatalogKeyboardHandler {
  final FocusNode searchFocusNode;
  final TextEditingController searchController;
  final VoidCallback onFocusSearch;
  final ValueChanged<String> onBarcodeScanned;
  final bool Function() onDismissInspector;
  final VoidCallback onNavigatePos;
  final VoidCallback? onNewProduct;
  final VoidCallback onForceRefresh;
  final VoidCallback onToggleViewMode;
  final VoidCallback onToggleIngredientSearch;

  final HardwareBarcodeGunDetector _gunDetector = HardwareBarcodeGunDetector();

  CatalogKeyboardHandler({
    required this.searchFocusNode,
    required this.searchController,
    required this.onFocusSearch,
    required this.onBarcodeScanned,
    required this.onDismissInspector,
    required this.onNavigatePos,
    required this.onNewProduct,
    required this.onForceRefresh,
    required this.onToggleViewMode,
    required this.onToggleIngredientSearch,
  });

  KeyEventResult handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final isTyping = FocusUtils.isInputFieldFocused(searchFocusNode);

    // 1. Escape siempre cierra inspector o desenfoca el buscador
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (onDismissInspector()) {
        return KeyEventResult.handled;
      }
      if (searchFocusNode.hasFocus) {
        searchFocusNode.unfocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // 2. Pistola de código de barras HID (cuando NO hay modificadores activos)
    final scannedCode = _gunDetector.onKeyEvent(event);
    if (scannedCode != null) {
      searchController.text = scannedCode;
      onBarcodeScanned(scannedCode);
      return KeyEventResult.handled;
    }

    // 3. Alt + K enfoca el buscador incluso si otro input tiene foco
    if (isAlt && event.logicalKey == LogicalKeyboardKey.keyK) {
      onFocusSearch();
      return KeyEventResult.handled;
    }

    // 4. Si el usuario está escribiendo dentro de un campo editable, NO robar
    //    ningún atajo (incluido Ctrl+V pegar, Ctrl+C copiar, Ctrl+A, etc.).
    if (isTyping) {
      return KeyEventResult.ignored;
    }

    // 5. Atajos globales fuera de campos editables
    if (event.logicalKey == LogicalKeyboardKey.slash && !isAlt) {
      onFocusSearch();
      return KeyEventResult.handled;
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyP && !isAlt) ||
        (isAlt && event.logicalKey == LogicalKeyboardKey.keyP)) {
      onNavigatePos();
      return KeyEventResult.handled;
    }

    if (onNewProduct != null &&
        ((event.logicalKey == LogicalKeyboardKey.keyN && !isAlt) ||
            (isAlt && event.logicalKey == LogicalKeyboardKey.keyN))) {
      onNewProduct!();
      return KeyEventResult.handled;
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyR && !isAlt) ||
        (isAlt && event.logicalKey == LogicalKeyboardKey.keyR)) {
      onForceRefresh();
      return KeyEventResult.handled;
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyV && !isAlt) ||
        (isAlt && event.logicalKey == LogicalKeyboardKey.keyV)) {
      onToggleViewMode();
      return KeyEventResult.handled;
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyT && !isAlt) ||
        (isAlt && event.logicalKey == LogicalKeyboardKey.keyT)) {
      onToggleIngredientSearch();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }
}
