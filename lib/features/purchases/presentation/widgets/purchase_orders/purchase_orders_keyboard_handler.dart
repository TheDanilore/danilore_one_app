import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';

/// Manejador aislado de atajos de teclado y focus shield para Órdenes de Compra.
class PurchaseOrdersKeyboardHandler {
  const PurchaseOrdersKeyboardHandler._();

  static bool isInputFieldFocused(FocusNode searchFocusNode) {
    if (searchFocusNode.hasFocus) return true;
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null) return false;
    final ctx = primaryFocus.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null ||
        ctx.findAncestorStateOfType<EditableTextState>() != null;
  }

  static KeyEventResult handle({
    required KeyEvent event,
    required FocusNode searchFocusNode,
    required FocusNode screenFocusNode,
    required TextEditingController searchController,
    required List<PurchaseOrderModel> orders,
    required PurchaseOrderModel? selectedOrder,
    required VoidCallback onNewOrder,
    required VoidCallback onRefresh,
    required VoidCallback onToggleView,
    required VoidCallback onClearSelection,
    required ValueChanged<String> onSearchClear,
    required ValueChanged<String> onStatusFilter,
    required ValueChanged<PurchaseOrderModel> onSelectOrder,
    required ValueChanged<PurchaseOrderModel> onOpenOrder,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    if (isInputFieldFocused(searchFocusNode)) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        searchFocusNode.unfocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final key = event.logicalKey;

    if ((isAlt && key == LogicalKeyboardKey.keyK) ||
        (!isAlt && key == LogicalKeyboardKey.slash)) {
      searchFocusNode.requestFocus();
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape) {
      if (searchFocusNode.hasFocus) {
        searchFocusNode.unfocus();
        screenFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      if (selectedOrder != null) {
        onClearSelection();
        return KeyEventResult.handled;
      }
      if (searchController.text.isNotEmpty) {
        searchController.clear();
        onSearchClear('');
        return KeyEventResult.handled;
      }
    }

    if (isAlt) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.keyN) {
      onNewOrder();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyR) {
      onRefresh();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyV) {
      onToggleView();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      onStatusFilter('Todos');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      onStatusFilter('PENDING');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      onStatusFilter('SENT');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      onStatusFilter('PARTIAL');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      onStatusFilter('RECEIVED');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      onStatusFilter('CANCELLED');
      return KeyEventResult.handled;
    }

    if (orders.isNotEmpty) {
      final currentIndex =
          selectedOrder != null
              ? orders.indexWhere((o) => o.id == selectedOrder.id)
              : -1;

      if (key == LogicalKeyboardKey.arrowDown) {
        final nextIndex =
            currentIndex == -1
                ? 0
                : (currentIndex + 1).clamp(0, orders.length - 1);
        onSelectOrder(orders[nextIndex]);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.arrowUp) {
        final prevIndex =
            currentIndex == -1
                ? 0
                : (currentIndex - 1).clamp(0, orders.length - 1);
        onSelectOrder(orders[prevIndex]);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        onOpenOrder(selectedOrder ?? orders.first);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
