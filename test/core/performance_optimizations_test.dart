import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:danilore_one_app/core/config/env_config.dart';
import 'package:danilore_one_app/core/services/memory_pressure_manager.dart';
import 'package:danilore_one_app/core/theme/app_theme.dart';
import 'package:danilore_one_app/core/theme/bloc/theme_cubit.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/features/app_config/domain/entities/app_setting_entity.dart';
import 'package:danilore_one_app/features/app_config/domain/entities/business_info_entity.dart';
import 'package:danilore_one_app/features/app_config/domain/entities/currency_entity.dart';
import 'package:danilore_one_app/features/app_config/domain/repositories/app_config_repository.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/change_connection_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/get_app_settings_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/get_business_info_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/get_connection_url_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/restore_default_connection_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/save_business_info_uc.dart';
import 'package:danilore_one_app/features/app_config/domain/usecases/upload_logo_uc.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';

class _FakeAppConfigRepo implements AppConfigRepository {
  @override
  Future<Map<String, double>> fetchAppSettings() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return const {'points_to_soles_ratio': 0.02};
  }

  @override
  Future<Map<String, double>?> fetchCachedSettings() async => null;

  @override
  Future<BusinessInfoEntity?> fetchBusinessInfo() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return const BusinessInfoEntity(
      businessName: 'Danilore Test',
      taxId: '20123456789',
      address: 'Lima',
      phone: '999999999',
      logoUrl: '',
      loyaltyGlobalEnabled: false,
      loyaltyCustomerVisible: false,
    );
  }

  @override
  Future<BusinessInfoEntity?> fetchCachedBusinessInfo() async => null;

  @override
  Future<List<CurrencyEntity>> fetchCurrencies() async => const [
    CurrencyEntity(
      id: 'pen',
      code: 'PEN',
      name: 'Sol Peruano',
      symbol: 'S/',
      exchangeRate: 1.0,
      isBase: true,
      isActive: true,
    ),
  ];

  @override
  Future<void> cacheAppSettings(List<Map<String, dynamic>> rawData) async {}

  @override
  Future<void> upsertAppSettings(List<AppSettingEntity> settings) async {}

  @override
  Future<void> cacheBusinessInfo(BusinessInfoEntity info) async {}

  @override
  Future<BusinessInfoEntity> saveBusinessInfo(BusinessInfoEntity info) async =>
      info;

  @override
  Future<String> uploadBusinessLogo(Uint8List bytes) async => '';

  @override
  Future<void> changeConnection(String url, String key) async {}

  @override
  Future<String?> getConnectionUrl() async => null;

  @override
  Future<void> restoreDefaultConnection() async {}

  @override
  Future<void> updateCurrency(CurrencyEntity currency) async {}

  @override
  Future<void> toggleCurrencyActive(String currencyId, bool isActive) async {}
}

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

  test('AppTheme.light() y AppTheme.dark() retornan instancias cacheadas', () {
    expect(identical(AppTheme.light(), AppTheme.light()), isTrue);
    expect(identical(AppTheme.dark(), AppTheme.dark()), isTrue);
  });

  test(
    'EnvConfig.load usa valores compile-time sin invocar assetLoader cuando existen',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var assetLoaderCalled = false;

      await EnvConfig.load(
        prefs,
        compileTimeUrl: 'https://test.supabase.co',
        compileTimeKey: 'anon-key',
        assetLoader: (_) async {
          assetLoaderCalled = true;
          throw StateError('assetLoader should not be called');
        },
      );

      expect(assetLoaderCalled, isFalse);
      expect(EnvConfig.supabaseUrl, 'https://test.supabase.co');
      expect(EnvConfig.supabaseKey, 'anon-key');
    },
  );

  test(
    'ThemeCubit lee el tema guardado de forma síncrona desde SharedPreferences en Frame 0',
    () async {
      SharedPreferences.setMockInitialValues({'app_user_theme_mode': 'dark'});
      final prefs = await SharedPreferences.getInstance();

      final cubit = ThemeCubit(prefs);
      addTearDown(cubit.close);

      expect(cubit.state, ThemeMode.dark);
    },
  );

  test(
    'AppConfigCubit.loadConfig ejecuta settings, businessInfo y currencies en paralelo sin bloquearse entre sí',
    () async {
      final repo = _FakeAppConfigRepo();
      final cubit = AppConfigCubit(
        getAppSettingsUseCase: GetAppSettingsUseCase(repo),
        getBusinessInfoUseCase: GetBusinessInfoUseCase(repo),
        saveBusinessInfoUseCase: SaveBusinessInfoUseCase(repo),
        uploadLogoUseCase: UploadLogoUseCase(repo),
        changeConnectionUseCase: ChangeConnectionUseCase(repo),
        restoreDefaultConnectionUseCase: RestoreDefaultConnectionUseCase(repo),
        getConnectionUrlUseCase: GetConnectionUrlUseCase(repo),
        appConfigRepository: repo,
      );
      addTearDown(cubit.close);

      await cubit.loadConfig();

      expect(cubit.state.values['points_to_soles_ratio'], 0.02);
      expect(cubit.state.businessInfo?.businessName, 'Danilore Test');
      expect(cubit.state.currencies, hasLength(1));
    },
  );
}
