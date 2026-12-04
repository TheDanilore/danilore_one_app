import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/browser_url_sync.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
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
}
