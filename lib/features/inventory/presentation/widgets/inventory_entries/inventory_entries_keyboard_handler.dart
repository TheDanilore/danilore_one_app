import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';

/// Manejador aislado de atajos de teclado y focus shield para el historial de entradas.
class InventoryEntriesKeyboardHandler {
  const InventoryEntriesKeyboardHandler._();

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
    required List<InventoryEntryEntity> entries,
    required InventoryEntryEntity? selectedEntry,
    required VoidCallback onNewEntry,
    required VoidCallback onRefresh,
    required VoidCallback onToggleView,
    required VoidCallback onClearSelection,
    required ValueChanged<InventoryEntryEntity> onSelectEntry,
    required ValueChanged<InventoryEntryEntity> onOpenEntry,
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

    if (HardwareKeyboard.instance.isAltPressed) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.slash) {
      searchFocusNode.requestFocus();
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyN) {
      onNewEntry();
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

    if (key == LogicalKeyboardKey.escape) {
      if (selectedEntry != null) {
        onClearSelection();
        return KeyEventResult.handled;
      }
      if (searchFocusNode.hasFocus) {
        searchFocusNode.unfocus();
        screenFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
    }

    if (entries.isNotEmpty) {
      final currentIndex =
          selectedEntry != null
              ? entries.indexWhere((e) => e.id == selectedEntry.id)
              : -1;

      if (key == LogicalKeyboardKey.arrowDown) {
        final nextIndex =
            currentIndex == -1
                ? 0
                : (currentIndex + 1).clamp(0, entries.length - 1);
        onSelectEntry(entries[nextIndex]);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.arrowUp) {
        final prevIndex =
            currentIndex == -1
                ? 0
                : (currentIndex - 1).clamp(0, entries.length - 1);
        onSelectEntry(entries[prevIndex]);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        onOpenEntry(selectedEntry ?? entries.first);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
