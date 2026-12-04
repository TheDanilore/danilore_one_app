import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';

/// Manejador de atajos de teclado para [OrdersScreen].
/// Extraído para reducir la complejidad del estado de pantalla.
class OrdersKeyboardHandler {
  static bool isInputFieldFocused(FocusNode searchFocusNode) {
    if (searchFocusNode.hasFocus) return true;
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null) return false;
    final context = primaryFocus.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorWidgetOfExactType<EditableText>() != null ||
        context.findAncestorStateOfType<EditableTextState>() != null;
  }

  static KeyEventResult handle({
    required KeyEvent event,
    required FocusNode searchFocusNode,
    required FocusNode screenFocusNode,
    required TextEditingController searchCtrl,
    required OrderEntity? selectedOrder,
    required List<OrderEntity> orders,
    required VoidCallback onClearSelection,
    required VoidCallback onClearSearch,
    required ValueChanged<OrderEntity> onPrintTicket,
    required VoidCallback onRefresh,
    required VoidCallback onToggleView,
    required ValueChanged<String> onSetStatusFilter,
    required ValueChanged<OrderEntity> onSelectOrder,
    required ValueChanged<OrderEntity> onOpenOrderDetails,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    if (isInputFieldFocused(searchFocusNode)) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        searchFocusNode.unfocus();
        screenFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final key = event.logicalKey;

    if ((isAlt && key == LogicalKeyboardKey.keyK) ||
        (!isAlt && key == LogicalKeyboardKey.slash)) {
      searchFocusNode.requestFocus();
      searchCtrl.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchCtrl.text.length,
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
      if (searchCtrl.text.isNotEmpty) {
        onClearSearch();
        return KeyEventResult.handled;
      }
    }

    if ((key == LogicalKeyboardKey.keyP ||
            (isAlt && key == LogicalKeyboardKey.keyP)) &&
        selectedOrder != null) {
      onPrintTicket(selectedOrder);
      return KeyEventResult.handled;
    }

    if (!isAlt && key == LogicalKeyboardKey.keyR) {
      onRefresh();
      return KeyEventResult.handled;
    }

    if (!isAlt && key == LogicalKeyboardKey.keyV) {
      onToggleView();
      return KeyEventResult.handled;
    }

    if (!isAlt &&
        (key == LogicalKeyboardKey.digit1 ||
            key == LogicalKeyboardKey.numpad1)) {
      onSetStatusFilter('ALL');
      return KeyEventResult.handled;
    }
    if (!isAlt &&
        (key == LogicalKeyboardKey.digit2 ||
            key == LogicalKeyboardKey.numpad2)) {
      onSetStatusFilter('PENDING');
      return KeyEventResult.handled;
    }
    if (!isAlt &&
        (key == LogicalKeyboardKey.digit3 ||
            key == LogicalKeyboardKey.numpad3)) {
      onSetStatusFilter('COMPLETED');
      return KeyEventResult.handled;
    }
    if (!isAlt &&
        (key == LogicalKeyboardKey.digit4 ||
            key == LogicalKeyboardKey.numpad4)) {
      onSetStatusFilter('CANCELLED');
      return KeyEventResult.handled;
    }
    if (!isAlt &&
        (key == LogicalKeyboardKey.digit5 ||
            key == LogicalKeyboardKey.numpad5)) {
      onSetStatusFilter('RETURNED');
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
      } else if (key == LogicalKeyboardKey.arrowUp) {
        final prevIndex =
            currentIndex == -1
                ? 0
                : (currentIndex - 1).clamp(0, orders.length - 1);
        onSelectOrder(orders[prevIndex]);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        onOpenOrderDetails(selectedOrder ?? orders.first);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
