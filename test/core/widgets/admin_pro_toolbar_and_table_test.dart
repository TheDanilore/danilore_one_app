import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/browser_url_sync.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/export/admin_table_export_service.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/overlay/admin_pro_floating_bulk_bar.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/table/admin_pro_horizontal_scroll.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';

void main() {
  group('AdminProToolbar & DateFilterCalendar layout', () {
    testWidgets(
      'DateFilterCalendar conserva ancho compacto (sin estirarse a 100%) en Wrap de tablet',
      (tester) async {
        final ctrl = TextEditingController();
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 820,
                child: AdminProToolbar(
                  isDesktop: false,
                  isTablet: true,
                  searchController: ctrl,
                  filterGroups: [
                    AdminFilterGroup<String>(
                      title: 'Estado',
                      selected: 'ALL',
                      defaultValue: 'ALL',
                      onSelected: (_) {},
                      options: const [
                        AdminFilterOption(value: 'ALL', label: 'Todos'),
                        AdminFilterOption(value: 'PAID', label: 'Pagados'),
                      ],
                    ),
                    AdminFilterGroup<String>(
                      title: 'Cobros',
                      selected: 'ALL',
                      defaultValue: 'ALL',
                      onSelected: (_) {},
                      options: const [
                        AdminFilterOption(value: 'ALL', label: 'Todos'),
                      ],
                    ),
                    AdminFilterGroup<String>(
                      title: 'Almacén',
                      selected: 'ALL',
                      defaultValue: 'ALL',
                      onSelected: (_) {},
                      options: const [
                        AdminFilterOption(value: 'ALL', label: 'Todos'),
                      ],
                    ),
                  ],
                  mobileExtraFilters: [
                    DateFilterCalendar(
                      height: 40,
                      borderRadius: BorderRadius.circular(10),
                      dateRange: null,
                      onDateRangeSelected: (_) {},
                      onClear: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final calendarSize = tester.getSize(find.byType(DateFilterCalendar));
        expect(calendarSize.width, lessThan(180));
        expect(calendarSize.height, equals(40));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminProToolbar con <= 2 filtros usa layout de 1 fila en panel de 840px',
      (tester) async {
        final ctrl = TextEditingController();
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 840,
                child: AdminProToolbar(
                  searchController: ctrl,
                  filterGroups: [
                    AdminFilterGroup<String>(
                      title: 'Tipo',
                      selected: 'Todos',
                      defaultValue: 'Todos',
                      onSelected: (_) {},
                      options: const [
                        AdminFilterOption(value: 'Todos', label: 'Todos'),
                        AdminFilterOption(value: 'INCOME', label: 'Ingresos'),
                      ],
                    ),
                  ],
                  mobileExtraFilters: [
                    DateFilterCalendar(
                      height: 40,
                      borderRadius: BorderRadius.circular(10),
                      dateRange: null,
                      onDateRangeSelected: (_) {},
                      onClear: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final searchRect = tester.getRect(find.byType(AdminDesktopSearchField));
        final calendarRect = tester.getRect(find.byType(DateFilterCalendar));
        // En una sola fila, buscador y selector de fechas comparten eje vertical
        expect(
          (searchRect.center.dy - calendarRect.center.dy).abs(),
          lessThan(4),
        );
        expect(calendarRect.width, lessThan(180));
      },
    );
  });

  group('AdminProTable & HorizontalScrollableTable shadow', () {
    testWidgets(
      'el fade derecho usa el color de superficie sin Colors.transparent (negro) y reacciona al ancho',
      (tester) async {
        Widget buildTable(double width) {
          return MaterialApp(
            theme: ThemeData.light(),
            home: Scaffold(
              body: SizedBox(
                width: width,
                child: AdminProTable<String>(
                  items: const ['row-1'],
                  itemId: (s) => s,
                  minTableWidth: 600,
                  enableMultiSelect: false,
                  columns: [
                    AdminTableColumn<String>(
                      id: 'col',
                      label: 'Turno',
                      flex: 1,
                      cellBuilder: (_, s) => Text(s),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Ancho menor a minTableWidth -> muestra fade sutil con RGB de superficie (blanco), sin 0x00000000
        await tester.pumpWidget(buildTable(420));
        await tester.pumpAndSettle();

        final scrollWidget = find.byType(HorizontalScrollableTable);
        expect(scrollWidget, findsOneWidget);

        final decoratedBoxes =
            tester
                .widgetList<DecoratedBox>(
                  find.descendant(
                    of: scrollWidget,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .where((d) {
                  final dec = d.decoration;
                  return dec is BoxDecoration && dec.gradient is LinearGradient;
                })
                .toList();

        expect(decoratedBoxes, hasLength(1));
        final gradient =
            (decoratedBoxes.single.decoration as BoxDecoration).gradient!
                as LinearGradient;
        expect(gradient.colors.first.toARGB32(), isNot(equals(0x00000000)));
        expect(
          gradient.colors.first.toARGB32(),
          equals(AppColors.surface.withValues(alpha: 0.0).toARGB32()),
        );

        // Al ensanchar el viewport por encima de minTableWidth, el fade desaparece
        await tester.pumpWidget(buildTable(760));
        await tester.pumpAndSettle();

        final afterResize =
            tester
                .widgetList<DecoratedBox>(
                  find.descendant(
                    of: scrollWidget,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .where((d) {
                  final dec = d.decoration;
                  return dec is BoxDecoration && dec.gradient is LinearGradient;
                })
                .toList();
        expect(afterResize, isEmpty);
      },
    );
  });

  group('BrowserUrlSync', () {
    testWidgets('actualiza la ruta en GoRouter sin fallar cuando no cambia', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/financial-accounts',
        routes: [
          GoRoute(
            path: '/financial-accounts',
            builder:
                (context, state) => Scaffold(
                  body: ElevatedButton(
                    onPressed:
                        () => BrowserUrlSync.replace(
                          context,
                          '/financial-accounts?tab=shifts&shiftId=sh-1',
                        ),
                    child: Text(state.uri.toString()),
                  ),
                ),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.toString(),
        equals('/financial-accounts?tab=shifts&shiftId=sh-1'),
      );
    });
  });

  group('AdminProFloatingBulkBar & universal export', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await initializeDateFormatting('es');
    });

    testWidgets(
      'AdminProTable muestra barra flotante con Excel, PDF, Seleccionar todos y Limpiar en Desktop',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        final items = [
          (id: '1', name: 'Cliente Uno', total: 'S/ 120.00'),
          (id: '2', name: 'Cliente Dos', total: 'S/ 45.50'),
        ];

        Set<Object>? lastSelection;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdminProTable<({String id, String name, String total})>(
                items: items,
                itemId: (it) => it.id,
                enableMultiSelect: true,
                selectedIds: const {'1'},
                onSelectionChanged: (sel) => lastSelection = sel,
                exportConfig: const AdminTableExportConfig(
                  title: 'Clientes Test',
                  fileNamePrefix: 'clientes_test',
                ),
                bulkActions: [
                  AdminBulkAction(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    isDestructive: true,
                    onPressed: (_) {},
                  ),
                ],
                columns: [
                  AdminTableColumn(
                    id: 'name',
                    label: 'Cliente',
                    flex: 2,
                    exportValue: (it) => it.name,
                    cellBuilder: (_, it) => Text(it.name),
                  ),
                  AdminTableColumn(
                    id: 'total',
                    label: 'Total',
                    flex: 1,
                    alignment: Alignment.centerRight,
                    exportValue: (it) => it.total,
                    cellBuilder: (_, it) => Text(it.total),
                  ),
                  AdminTableColumn(
                    id: 'actions',
                    label: 'Acciones',
                    fixedWidth: 80,
                    cellBuilder: (_, _) => const Icon(Icons.edit),
                  ),
                ],
                mobileCardBuilder:
                    (_, it, _, _) => ListTile(title: Text(it.name)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(AdminProFloatingBulkBar),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
        expect(find.text('seleccionado'), findsOneWidget);
        expect(find.text('Seleccionar todos (2)'), findsOneWidget);
        expect(find.text('Eliminar'), findsOneWidget);
        expect(find.text('Excel'), findsOneWidget);
        expect(find.text('PDF'), findsOneWidget);
        expect(find.text('Limpiar'), findsOneWidget);

        await tester.tap(find.text('Seleccionar todos (2)'));
        await tester.pump();
        expect(lastSelection, equals({'1', '2'}));

        await tester.tap(find.text('Limpiar'));
        await tester.pump();
        expect(lastSelection, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminProFloatingBulkBar se adapta sin overflow en viewport movil de 390px',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        final anchorKey = GlobalKey();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  SizedBox(key: anchorKey, width: 390, height: 844),
                  AdminProFloatingBulkBar(
                    visible: true,
                    count: 3,
                    pageCount: 10,
                    anchorKey: anchorKey,
                    actions: [
                      AdminBulkBarActionItem(
                        label: 'Copiar Nombres',
                        icon: Icons.copy_rounded,
                        onTap: () {},
                      ),
                    ],
                    onSelectPage: () {},
                    onExportExcel: () {},
                    onExportPdf: () {},
                    onClear: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3'), findsOneWidget);
        expect(find.text('sel.'), findsOneWidget);
        expect(find.text('Todos (10)'), findsOneWidget);
        expect(find.text('XLS'), findsOneWidget);
        expect(find.text('PDF'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'extractTabularData respeta exportValue, excludeFromExport, acciones y fallback de Text',
      (tester) async {
        final items = [
          (id: '001', name: 'Julio', note: 'VIP'),
          (id: '002', name: 'Mateo', note: 'Nuevo'),
        ];

        final columns = [
          AdminTableColumn<({String id, String name, String note})>(
            id: 'id',
            label: 'Código',
            exportValue: (it) => it.id,
            cellBuilder: (_, it) => Text(it.id),
          ),
          AdminTableColumn<({String id, String name, String note})>(
            id: 'name',
            label: 'Nombre',
            cellBuilder: (_, it) => Text(it.name),
          ),
          AdminTableColumn<({String id, String name, String note})>(
            id: 'internal',
            label: 'Interno',
            excludeFromExport: true,
            exportValue: (it) => it.note,
            cellBuilder: (_, it) => Text(it.note),
          ),
          AdminTableColumn<({String id, String name, String note})>(
            id: 'actions',
            label: 'Acciones',
            cellBuilder: (_, _) => const Text('Editar'),
          ),
        ];

        late ({
          List<String> headers,
          List<List<String>> rows,
          List<bool> numericCols,
        })
        extracted;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                extracted = AdminTableExportService.extractTabularData(
                  context: context,
                  selectedItems: items,
                  tableColumns: columns,
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(extracted.headers, equals(['Código', 'Nombre']));
        expect(
          extracted.rows,
          equals([
            ['001', 'Julio'],
            ['002', 'Mateo'],
          ]),
        );
      },
    );

    test('buildExcelBytes y buildPdfBytes generan archivos validos', () async {
      final headers = ['Código', 'Cliente', 'Saldo'];
      final rows = [
        ['00123456', 'Julio Nicolás', 'S/ 300.00'],
        ['00987654', 'Daniel Gordillo', 'S/ 61.00'],
      ];

      final xlsx = await AdminTableExportService.buildExcelBytes(
        title: 'Créditos de Clientes',
        sheetName: 'Creditos',
        headers: headers,
        rows: rows,
        generatedAt: DateTime(2026, 12, 16, 12, 30),
      );
      expect(xlsx.length, greaterThan(100));
      // Firma ZIP PK para .xlsx
      expect(xlsx.sublist(0, 2), equals([0x50, 0x4B]));

      final pdf = await AdminTableExportService.buildPdfBytes(
        title: 'Créditos de Clientes',
        headers: headers,
        rows: rows,
        numericCols: const [false, false, true],
        businessName: 'Agro Nico',
        businessTaxId: '20123456789',
        generatedAt: DateTime(2026, 12, 16, 12, 30),
      );
      expect(pdf.length, greaterThan(500));
      expect(String.fromCharCodes(pdf.sublist(0, 5)), equals('%PDF-'));
    });
  });
}
