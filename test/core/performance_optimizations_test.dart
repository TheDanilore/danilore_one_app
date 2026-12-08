import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danilore_one_app/core/services/memory_pressure_manager.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';

void main() {
  testWidgets(
    'AppShimmer comparte un único ticker entre múltiples instancias y se detiene al desmontar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppShimmer(width: 100, height: 16),
                AppShimmer(width: 120, height: 16),
                AppShimmer(width: 80, height: 16),
                AppShimmer(width: 60, height: 16),
                AppShimmer(width: 40, height: 40, isCircular: true),
              ],
            ),
          ),
        ),
      );

      expect(AppShimmer.debugActiveSubscribers, 5);
      expect(AppShimmer.debugIsTickerActive, isTrue);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));

      expect(AppShimmer.debugActiveSubscribers, 0);
      expect(AppShimmer.debugIsTickerActive, isFalse);
    },
  );

  testWidgets(
    'AppShimmer no activa ticker cuando disableAnimations es true',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: AppShimmer(width: 100, height: 20),
            ),
          ),
        ),
      );

      expect(AppShimmer.debugActiveSubscribers, 0);
      expect(AppShimmer.debugIsTickerActive, isFalse);
    },
  );

  testWidgets(
    'MemoryPressureManager.trimAll limpia imageCache y cachés L1 de forma segura',
    (WidgetTester tester) async {
      CatalogLruCache.instance.putPage('test_key', const [], 0);
      expect(CatalogLruCache.instance.getPage('test_key'), isNotNull);

      MemoryPressureManager.instance.trimAll();

      expect(CatalogLruCache.instance.getPage('test_key'), isNull);
      expect(PaintingBinding.instance.imageCache.currentSize, 0);
    },
  );
}
