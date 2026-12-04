import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';

class PosHardwareKeyHandler {
  final int Function() getSelectedTab;
  final ValueChanged<String> onBarcodeScanned;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onFocusSearch;
  final VoidCallback onTriggerDraft;
  final VoidCallback onOpenClientSearch;
  final VoidCallback onQuickCreateCustomer;
  final VoidCallback onToggleIngredientSearch;
  final VoidCallback onRefreshTab;
  final VoidCallback onTriggerCheckout;
  final VoidCallback onCameraScanner;
  final VoidCallback onUnfocusSearch;

  final StringBuffer _barcodeBuffer = StringBuffer();
  DateTime _lastBarcodeKeystrokeTime = DateTime.now();
  bool _isAttached = false;

  PosHardwareKeyHandler({
    required this.getSelectedTab,
    required this.onBarcodeScanned,
    required this.onTabSelected,
    required this.onFocusSearch,
    required this.onTriggerDraft,
    required this.onOpenClientSearch,
    required this.onQuickCreateCustomer,
    required this.onToggleIngredientSearch,
    required this.onRefreshTab,
    required this.onTriggerCheckout,
    required this.onCameraScanner,
    required this.onUnfocusSearch,
  });

  void attach() {
    if (!_isAttached) {
      _isAttached = true;
      HardwareKeyboard.instance.addHandler(handleKeyEvent);
    }
  }

  void detach() {
    if (_isAttached) {
      _isAttached = false;
      HardwareKeyboard.instance.removeHandler(handleKeyEvent);
      _barcodeBuffer.clear();
    }
  }

  bool handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    try {
      // Garantiza paso libre inmediato a Ctrl+C, Ctrl+V, Ctrl+X, Ctrl+A, Cmd+*, etc.
      if (FocusUtils.hasSystemModifier) {
        _barcodeBuffer.clear();
        return false;
      }

      final isAlt = HardwareKeyboard.instance.isAltPressed;

      // ── Detección de Pistola / Lector de Código de Barras Hardware (HID) ──
      // Las pistolas envían una ráfaga muy rápida de pulsaciones (<60ms entre teclas)
      // terminando con la tecla Enter.
      final char = event.character;
      final now = DateTime.now();
      final diffMs = now.difference(_lastBarcodeKeystrokeTime).inMilliseconds;
      _lastBarcodeKeystrokeTime = now;

      if (!isAlt) {
        if (event.logicalKey == LogicalKeyboardKey.enter) {
          if (_barcodeBuffer.length >= 3 && diffMs < 150) {
            final scannedCode = _barcodeBuffer.toString().trim();
            _barcodeBuffer.clear();
            if (scannedCode.isNotEmpty) {
              onBarcodeScanned(scannedCode);
              return true;
            }
          }
          _barcodeBuffer.clear();
        } else if (char != null &&
            char.isNotEmpty &&
            char.codeUnitAt(0) >= 32) {
          if (diffMs > 250) {
            _barcodeBuffer.clear();
          }
          _barcodeBuffer.write(char);
        }
      } else {
        _barcodeBuffer.clear();
      }

      // ── Regla de Aislamiento de Foco Pro Tools ───────────────────────────
      // Si el usuario tiene el foco en un campo de texto editable y NO presiona Alt,
      // dejamos pasar todas las teclas de escritura normal (excepto Esc).
      if (!isAlt && FocusUtils.isInputFieldFocused()) {
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          onUnfocusSearch();
          return true;
        }
        return false;
      }

      final activeTab = getSelectedTab();
      final key = event.logicalKey;

      // Atajo de apertura de escáner de cámara (F3 o Alt+E o Alt+S)
      if (key == LogicalKeyboardKey.f3 ||
          (isAlt && key == LogicalKeyboardKey.keyE) ||
          (isAlt && key == LogicalKeyboardKey.keyS)) {
        if (activeTab == 0) {
          onCameraScanner();
          return true;
        }
      }

      // Tab 0: Venta POS (V, Alt+V, Alt+1, 1 numpad)
      if ((!isAlt && key == LogicalKeyboardKey.keyV) ||
          (isAlt && key == LogicalKeyboardKey.keyV) ||
          (isAlt && key == LogicalKeyboardKey.digit1) ||
          (!isAlt && key == LogicalKeyboardKey.numpad1)) {
        onTabSelected(0);
        return true;
      }

      // Tab 1: Lotes / Inventario (L, Alt+L, Alt+2, 2 numpad)
      if ((!isAlt && key == LogicalKeyboardKey.keyL) ||
          (isAlt && key == LogicalKeyboardKey.keyL) ||
          (isAlt && key == LogicalKeyboardKey.digit2) ||
          (!isAlt && key == LogicalKeyboardKey.numpad2)) {
        onTabSelected(1);
        return true;
      }

      // Tab 2: Historial de Ventas (H, Alt+H, Alt+3, 3 numpad)
      if ((!isAlt && key == LogicalKeyboardKey.keyH) ||
          (isAlt && key == LogicalKeyboardKey.keyH) ||
          (isAlt && key == LogicalKeyboardKey.digit3) ||
          (!isAlt && key == LogicalKeyboardKey.numpad3)) {
        onTabSelected(2);
        return true;
      }

      // Tab 3: Turnos de Caja (T, Alt+T, Alt+4, 4 numpad)
      if ((!isAlt && key == LogicalKeyboardKey.keyT) ||
          (isAlt && key == LogicalKeyboardKey.keyT) ||
          (isAlt && key == LogicalKeyboardKey.digit4) ||
          (!isAlt && key == LogicalKeyboardKey.numpad4)) {
        onTabSelected(3);
        return true;
      }

      // Foco en Buscador de Productos (/ o K o Alt+K)
      if ((!isAlt &&
              (key == LogicalKeyboardKey.slash ||
                  key == LogicalKeyboardKey.keyK)) ||
          (isAlt && key == LogicalKeyboardKey.keyK)) {
        if (activeTab == 0) {
          onFocusSearch();
          return true;
        }
      }

      // Guardar Borrador (B o Alt+B)
      if (key == LogicalKeyboardKey.keyB) {
        if (activeTab == 0) {
          onTriggerDraft();
          return true;
        }
      }

      // Abrir Buscador de Cliente (C o Alt+C)
      if (key == LogicalKeyboardKey.keyC) {
        if (activeTab == 0) {
          onOpenClientSearch();
          return true;
        }
      }

      // Nuevo Cliente Express (N o Alt+A o Alt+N)
      if ((!isAlt && key == LogicalKeyboardKey.keyN) ||
          (isAlt && key == LogicalKeyboardKey.keyA) ||
          (isAlt && key == LogicalKeyboardKey.keyN)) {
        if (activeTab == 0) {
          onQuickCreateCustomer();
          return true;
        }
      }

      // Alternar modo Producto vs Ingrediente Activo (I o Alt+I)
      if (key == LogicalKeyboardKey.keyI) {
        if (activeTab == 0) {
          onToggleIngredientSearch();
          return true;
        }
      }

      // Cobrar Inmediato en Desktop (F2 o Alt+Enter)
      if (key == LogicalKeyboardKey.f2 ||
          (isAlt && key == LogicalKeyboardKey.enter)) {
        if (activeTab == 0) {
          onTriggerCheckout();
          return true;
        }
      }

      // Recargar datos de la pestaña activa (R o Alt+R)
      if (key == LogicalKeyboardKey.keyR) {
        onRefreshTab();
        return true;
      }
    } catch (e, st) {
      LoggerService.w(
        'Error procesando atajo de teclado en POS',
        tag: 'PosHardwareKeyHandler',
        error: e,
        stackTrace: st,
      );
      return false;
    }

    return false;
  }
}
