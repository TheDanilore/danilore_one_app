import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/utils/shortcut_utils.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/features/catalog/presentation/widgets/admin/admin_catalog_screen/catalog_keyboard_handler.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_keyboard_handler.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exits_keyboard_handler.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_keyboard_handler.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_hardware_keyboard_listener.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_keyboard_handler.dart';

void main() {
  group('Keyboard shortcuts Ctrl/Meta guard (Copy/Paste protection)', () {
    test('AppShortcutLabels nunca genera prefijos Ctrl ni Cmd', () {
      expect(AppShortcutLabels.mod, 'Alt');
      expect(AppShortcutLabels.modPlus, 'Alt+');
      expect(AppShortcutLabels.search, 'Alt K');
      expect(AppShortcutLabels.searchPlus, 'Alt+K');
      expect(AppShortcutLabels.newRecord, 'Alt+N');
      expect(AppShortcutLabels.toggleView, 'Alt+V');
      expect(AppShortcutLabels.tab(1), 'Alt+1');
    });

    testWidgets(
      'AdminProToolbar ignora Ctrl+C, Ctrl+V, Ctrl+R, Ctrl+N y Ctrl+K incluso fuera de TextField',
      (tester) async {
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() {
          searchCtrl.dispose();
          searchFocus.dispose();
        });

        var toggleCount = 0;
        var refreshCount = 0;
        var primaryCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  AdminProToolbar(
                    isDesktop: true,
                    isTablet: false,
                    searchController: searchCtrl,
                    searchFocusNode: searchFocus,
                    onRefresh: () => refreshCount++,
                    primaryAction: AdminProToolbarAction(
                      label: 'Nuevo',
                      icon: Icons.add,
                      onPressed: () => primaryCount++,
                    ),
                    viewToggleConfig: AdminProViewToggleConfig(
                      isTableView: true,
                      onToggleTableView: (_) => toggleCount++,
                    ),
                  ),
                  const SelectableText('Texto seleccionable'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Mantener Ctrl presionado: NINGÚN atajo debe dispararse
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        try {
          expect(FocusUtils.hasSystemModifier, isTrue);

          for (final key in [
            LogicalKeyboardKey.keyC,
            LogicalKeyboardKey.keyV,
            LogicalKeyboardKey.keyX,
            LogicalKeyboardKey.keyA,
            LogicalKeyboardKey.keyR,
            LogicalKeyboardKey.keyN,
            LogicalKeyboardKey.keyK,
            LogicalKeyboardKey.keyF,
          ]) {
            await tester.sendKeyEvent(key);
            await tester.pump();
          }

          expect(toggleCount, 0);
          expect(refreshCount, 0);
          expect(primaryCount, 0);
          expect(searchFocus.hasFocus, isFalse);
        } finally {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await tester.pump();
        }

        // Sin Ctrl y fuera de TextField, 'V' sí alterna vista
        await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
        await tester.pump();
        expect(toggleCount, 1);
      },
    );

    testWidgets(
      'PosHardwareKeyHandler no intercepta Ctrl+C, Ctrl+V ni Ctrl+1..4 (ni dentro ni fuera de inputs)',
      (tester) async {
        final textFocus = FocusNode();
        final textCtrl = TextEditingController(text: '12345');
        addTearDown(() {
          textFocus.dispose();
          textCtrl.dispose();
        });

        var handledCalls = 0;
        final handler = PosHardwareKeyHandler(
          getSelectedTab: () => 0,
          onBarcodeScanned: (_) => handledCalls++,
          onTabSelected: (_) => handledCalls++,
          onFocusSearch: () => handledCalls++,
          onTriggerDraft: () => handledCalls++,
          onOpenClientSearch: () => handledCalls++,
          onQuickCreateCustomer: () => handledCalls++,
          onToggleIngredientSearch: () => handledCalls++,
          onRefreshTab: () => handledCalls++,
          onTriggerCheckout: () => handledCalls++,
          onCameraScanner: () => handledCalls++,
          onUnfocusSearch: () => handledCalls++,
        );
        handler.attach();
        addTearDown(handler.detach);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TextField(controller: textCtrl, focusNode: textFocus),
            ),
          ),
        );

        // Caso 1: foco dentro del TextField con Ctrl presionado (ej. Ctrl+C / Ctrl+V)
        textFocus.requestFocus();
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        try {
          for (final key in [
            LogicalKeyboardKey.keyC,
            LogicalKeyboardKey.keyV,
            LogicalKeyboardKey.keyX,
            LogicalKeyboardKey.keyA,
            LogicalKeyboardKey.keyK,
            LogicalKeyboardKey.keyI,
            LogicalKeyboardKey.keyR,
            LogicalKeyboardKey.digit1,
            LogicalKeyboardKey.digit2,
            LogicalKeyboardKey.digit3,
            LogicalKeyboardKey.digit4,
          ]) {
            await tester.sendKeyEvent(key);
            await tester.pump();
          }

          // Caso 2: foco fuera del TextField también debe dejar pasar Ctrl+*
          textFocus.unfocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
          await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
          await tester.pump();

          expect(handledCalls, 0);
        } finally {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await tester.pump();
        }
      },
    );

    testWidgets(
      'Handlers de Catálogo, Pedidos, Compras, Entradas y Salidas ignoran eventos con Ctrl',
      (tester) async {
        final searchFocus = FocusNode();
        final screenFocus = FocusNode();
        final searchCtrl = TextEditingController();
        addTearDown(() {
          searchFocus.dispose();
          screenFocus.dispose();
          searchCtrl.dispose();
        });

        var actionsTriggered = 0;

        final catalogHandler = CatalogKeyboardHandler(
          searchFocusNode: searchFocus,
          searchController: searchCtrl,
          onFocusSearch: () => actionsTriggered++,
          onBarcodeScanned: (_) => actionsTriggered++,
          onDismissInspector: () => false,
          onNavigatePos: () => actionsTriggered++,
          onNewProduct: () => actionsTriggered++,
          onForceRefresh: () => actionsTriggered++,
          onToggleViewMode: () => actionsTriggered++,
          onToggleIngredientSearch: () => actionsTriggered++,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Focus(
                focusNode: screenFocus,
                autofocus: true,
                onKeyEvent: (node, event) {
                  final r1 = catalogHandler.handleKeyEvent(node, event);
                  final r2 = OrdersKeyboardHandler.handle(
                    event: event,
                    searchFocusNode: searchFocus,
                    screenFocusNode: screenFocus,
                    searchCtrl: searchCtrl,
                    selectedOrder: null,
                    orders: const [],
                    onClearSelection: () => actionsTriggered++,
                    onClearSearch: () => actionsTriggered++,
                    onPrintTicket: (_) => actionsTriggered++,
                    onRefresh: () => actionsTriggered++,
                    onToggleView: () => actionsTriggered++,
                    onSetStatusFilter: (_) => actionsTriggered++,
                    onSelectOrder: (_) => actionsTriggered++,
                    onOpenOrderDetails: (_) => actionsTriggered++,
                  );
                  final r3 = PurchaseOrdersKeyboardHandler.handle(
                    event: event,
                    searchFocusNode: searchFocus,
                    screenFocusNode: screenFocus,
                    searchController: searchCtrl,
                    orders: const [],
                    selectedOrder: null,
                    onNewOrder: () => actionsTriggered++,
                    onRefresh: () => actionsTriggered++,
                    onToggleView: () => actionsTriggered++,
                    onClearSelection: () => actionsTriggered++,
                    onSearchClear: (_) => actionsTriggered++,
                    onStatusFilter: (_) => actionsTriggered++,
                    onSelectOrder: (_) => actionsTriggered++,
                    onOpenOrder: (_) => actionsTriggered++,
                  );
                  final r4 = InventoryEntriesKeyboardHandler.handle(
                    event: event,
                    searchFocusNode: searchFocus,
                    screenFocusNode: screenFocus,
                    searchController: searchCtrl,
                    entries: const [],
                    selectedEntry: null,
                    onNewEntry: () => actionsTriggered++,
                    onRefresh: () => actionsTriggered++,
                    onToggleView: () => actionsTriggered++,
                    onClearSelection: () => actionsTriggered++,
                    onSelectEntry: (_) => actionsTriggered++,
                    onOpenEntry: (_) => actionsTriggered++,
                  );
                  final r5 = InventoryExitsKeyboardHandler.handle(
                    event: event,
                    searchFocusNode: searchFocus,
                    screenFocusNode: screenFocus,
                    searchController: searchCtrl,
                    exits: const [],
                    selectedExit: null,
                    onNewExit: () => actionsTriggered++,
                    onRefresh: () => actionsTriggered++,
                    onToggleView: () => actionsTriggered++,
                    onClearSelection: () => actionsTriggered++,
                    onSelectExit: (_) => actionsTriggered++,
                    onOpenExit: (_) => actionsTriggered++,
                  );

                  expect(r1, KeyEventResult.ignored);
                  expect(r2, KeyEventResult.ignored);
                  expect(r3, KeyEventResult.ignored);
                  expect(r4, KeyEventResult.ignored);
                  expect(r5, KeyEventResult.ignored);
                  return KeyEventResult.ignored;
                },
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        try {
          for (final key in [
            LogicalKeyboardKey.keyC,
            LogicalKeyboardKey.keyV,
            LogicalKeyboardKey.keyK,
            LogicalKeyboardKey.keyN,
            LogicalKeyboardKey.keyR,
            LogicalKeyboardKey.keyP,
            LogicalKeyboardKey.keyT,
          ]) {
            await tester.sendKeyEvent(key);
            await tester.pump();
          }
          expect(actionsTriggered, 0);
        } finally {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await tester.pump();
        }
      },
    );
  });
}
