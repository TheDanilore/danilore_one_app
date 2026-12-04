import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danilore_one_app/core/widgets/app_date_range_picker_modal.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';

void main() {
  setUp(() {
    DateRangePickerMemory.reset();
  });

  group('DateRangeUtils & DateRangeFormatter', () {
    test(
      'daysBetweenUtc calcula días calendario exactos ante transiciones DST',
      () {
        // Marzo (cambio DST típico en América del Norte) y octubre (cambio en Europa).
        expect(
          DateRangeUtils.daysBetweenUtc(
            DateTime(2026, 3, 7),
            DateTime(2026, 3, 10),
          ),
          4,
        );
        expect(
          DateRangeUtils.daysBetweenUtc(
            DateTime(2026, 10, 24),
            DateTime(2026, 10, 27),
          ),
          4,
        );
        expect(
          DateRangeUtils.daysBetweenUtc(
            DateTime(2026, 5, 10),
            DateTime(2026, 5, 10),
          ),
          1,
        );
      },
    );

    test('DateRangeFormatter funciona sin initializeDateFormatting', () {
      expect(
        DateRangeFormatter.formatMonthYear(DateTime(2026, 11, 1)),
        'Noviembre 2026',
      );
      expect(
        DateRangeFormatter.formatNumericDdMmYyyy(DateTime(2026, 3, 5)),
        '05/03/2026',
      );
      expect(
        DateRangeFormatter.formatCompactPillLabel(
          DateTimeRange(start: DateTime(2026, 4, 2), end: DateTime(2026, 4, 8)),
        ),
        '2 - 8 Abr',
      );
    });

    test(
      'DateRangePresetsBuilder acota Histórico y todos los presets a [firstDate, lastDate]',
      () {
        final minDate = DateTime(2022, 1, 1);
        final maxDate = DateTime(2026, 6, 15);
        final presets = DateRangePresetsBuilder.buildModalPresets(
          firstDate: minDate,
          lastDate: maxDate,
          referenceNow: DateTime(2026, 6, 15),
        );

        final historical = presets.firstWhere((p) => p.label == 'Histórico');
        expect(historical.start, DateTime(2022, 1, 1));
        expect(historical.end, DateTime(2026, 6, 15));

        for (final preset in presets) {
          expect(preset.start.isBefore(minDate), isFalse);
          expect(preset.end.isAfter(maxDate), isFalse);
          expect(preset.start.isAfter(preset.end), isFalse);
        }
      },
    );

    test(
      'DateRangePickerMemory guarda y limpia rango normalizado en sesión',
      () {
        expect(DateRangePickerMemory.lastRange, isNull);
        DateRangePickerMemory.remember(
          DateTimeRange(
            start: DateTime(2026, 5, 1, 15, 30),
            end: DateTime(2026, 5, 7, 23, 59),
          ),
        );

        expect(DateRangePickerMemory.lastRange?.start, DateTime(2026, 5, 1));
        expect(DateRangePickerMemory.lastRange?.end, DateTime(2026, 5, 7));

        DateRangePickerMemory.reset();
        expect(DateRangePickerMemory.lastRange, isNull);
      },
    );
  });

  group('AppDateRangePickerModal Widget Tests', () {
    testWidgets(
      'maneja rangos iniciales invertidos y firstDate con hora sin AssertionError',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        DateTimeRange? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder:
                    (context) => Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          result = await showDialog<DateTimeRange>(
                            context: context,
                            builder:
                                (_) => Dialog(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 780,
                                      maxHeight: 580,
                                    ),
                                    child: AppDateRangePickerModal(
                                      // Invertidos a propósito + firstDate con hora no-cero
                                      initialStartDate: DateTime(2026, 5, 12),
                                      initialEndDate: DateTime(2026, 5, 1),
                                      firstDate: DateTime(2026, 5, 1, 14, 30),
                                      lastDate: DateTime(2026, 5, 31, 22, 0),
                                    ),
                                  ),
                                ),
                          );
                        },
                        child: const Text('Abrir'),
                      ),
                    ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Mayo 2026'), findsOneWidget);

        // El día 1 debe ser seleccionable aunque firstDate tuviera hora 14:30.
        await tester.tap(find.text('1').first);
        await tester.pump();
        await tester.tap(find.text('10').first);
        await tester.pump();

        expect(find.text('Duración: 10 días seleccionados'), findsOneWidget);

        await tester.tap(find.text('Aplicar filtro'));
        await tester.pumpAndSettle();

        expect(
          result,
          DateTimeRange(
            start: DateTime(2026, 5, 1),
            end: DateTime(2026, 5, 10),
          ),
        );
      },
    );

    testWidgets('preset Histórico respeta firstDate: DateTime(2022, 1, 1)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      DateTimeRange? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => ElevatedButton(
                    onPressed: () async {
                      result = await AppDateRangePickerModal.show(
                        context,
                        firstDate: DateTime(2022, 1, 1),
                        lastDate: now.add(const Duration(days: 30)),
                        initialStartDate: now.subtract(const Duration(days: 3)),
                        initialEndDate: now,
                      );
                    },
                    child: const Text('Abrir'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Histórico'));
      await tester.pump();
      await tester.tap(find.text('Aplicar filtro'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.start, DateTime(2022, 1, 1));
    });

    testWidgets('renderiza sin overflows en Mobile (390x844)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => ElevatedButton(
                    onPressed: () {
                      AppDateRangePickerModal.show(
                        context,
                        initialStartDate: DateTime(2026, 5, 5),
                        initialEndDate: DateTime(2026, 5, 8),
                        firstDate: DateTime(2022, 1, 1),
                        lastDate: DateTime(2026, 12, 31),
                      );
                    },
                    child: const Text('Abrir Mobile'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Mobile'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rango de Fechas'), findsOneWidget);
      expect(find.text('Aplicar filtro'), findsOneWidget);
    });
  });

  group('DateFilterCalendar Zero-Shimmer Guard', () {
    testWidgets(
      'suprime onDateRangeSelected cuando el rango aplicado es idéntico al activo',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final selectedRanges = <DateTimeRange>[];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DateFilterCalendar(
                dateRange: DateTimeRange(start: today, end: today),
                onDateRangeSelected: selectedRanges.add,
                onClear: () {},
              ),
            ),
          ),
        );

        expect(find.text('Hoy'), findsOneWidget);

        // Abrir selector y pulsar Aplicar sin modificar el rango ("Hoy")
        await tester.tap(find.text('Hoy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Aplicar filtro'));
        await tester.pumpAndSettle();

        expect(selectedRanges, isEmpty);

        // Abrir selector nuevamente, cambiar a "Ayer" y aplicar -> debe notificar 1 vez
        await tester.tap(find.text('Hoy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ayer'));
        await tester.pump();
        await tester.tap(find.text('Aplicar filtro'));
        await tester.pumpAndSettle();

        final yesterday = today.subtract(const Duration(days: 1));
        expect(selectedRanges, hasLength(1));
        expect(
          DateRangeUtils.isRangeEqual(
            selectedRanges.first,
            DateTimeRange(start: yesterday, end: yesterday),
          ),
          isTrue,
        );
      },
    );
  });
}
