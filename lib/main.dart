import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:danilore_one_app/core/config/env_config.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/network/network_cubit.dart';
import 'package:danilore_one_app/core/router/app_router.dart';
import 'package:danilore_one_app/core/theme/app_theme.dart';
import 'package:danilore_one_app/core/theme/bloc/theme_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/core/localization/app_localizations.dart';
import 'package:danilore_one_app/core/theme/widgets/theme_circular_wave.dart';
import 'package:danilore_one_app/core/services/barcode_scanner_hardware_service.dart';
import 'package:danilore_one_app/core/services/memory_pressure_manager.dart';
import 'package:danilore_one_app/core/widgets/fatal_error_app.dart';
import 'dart:developer' as developer;

Future<void> main() async {
  // Asegura que los canales nativos estén listos
  WidgetsFlutterBinding.ensureInitialized();

  // Optimización estricta de memoria de imágenes (evita picos de RAM en Web/gama baja)
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      kIsWeb ? 15 * 1024 * 1024 : 20 * 1024 * 1024;
  PaintingBinding.instance.imageCache.maximumSize = kIsWeb ? 40 : 50;
  MemoryPressureManager.instance.attach();

  // Optimización web/desktop de URLs (refleja push/go en la barra del navegador)
  if (kIsWeb) {
    usePathUrlStrategy();
  }
  GoRouter.optionURLReflectsImperativeAPIs = true;

  try {
    // Paraleliza formatos locales e instancia de persistencia inicial
    final results = await Future.wait<dynamic>([
      initializeDateFormatting('es', null),
      SharedPreferences.getInstance(),
    ]);
    final prefs = results[1] as SharedPreferences;

    // Carga resiliente de credenciales (fromEnvironment -> SharedPreferences/env.json)
    await EnvConfig.load(prefs);

    // Inicialización idempotente y segura de Supabase
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabaseKey,
    );

    // Inicialización del contenedor de dependencias (GetIt)
    initDI(prefs);

    // Inicialización del servicio de escáner sin bloquear el primer frame
    unawaited(BarcodeScannerHardwareService.init());

    // Captura de rutas profundas (Deep Linking) de forma segura
    AppRouter.captureInitialRoute();

    // Inyección limpia: Resolvemos el Cubit central y disparamos la sesión
    final authCubit = sl<AuthCubit>()..checkSession();
    final router = AppRouter.createRouter(authCubit);

    runApp(MyApp(authCubit: authCubit, router: router));
  } catch (error, stackTrace) {
    developer.log(
      'FALLO CRÍTICO EN INICIALIZACIÓN: $error',
      error: error,
      stackTrace: stackTrace,
      name: 'MainEntrypoint',
    );

    // Fallback: Mostrar pantalla de error segura en vez de crashear el framework
    runApp(
      FatalErrorApp(error: error.toString(), stackTrace: stackTrace.toString()),
    );
  }
}

class MyApp extends StatelessWidget {
  final AuthCubit authCubit;
  final GoRouter router;

  const MyApp({required this.authCubit, required this.router, super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      // OPTIMIZACIÓN DE MEMORIA: Aquí SOLO viven los bloques globales transversales.
      providers: [
        BlocProvider.value(value: authCubit),
        BlocProvider(create: (_) => sl<NetworkCubit>()),
        BlocProvider(create: (_) => sl<ThemeCubit>()),
        BlocProvider(
          create:
              (_) =>
                  sl<AppConfigCubit>()
                    ..fetchSettings()
                    ..loadBusinessInfo(),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp.router(
            restorationScopeId: 'app',
            title: 'Danilore One',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            debugShowCheckedModeBanner: false,
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              return ThemeCircularWave(
                key: ThemeCircularWave.waveKey,
                child: child ?? const SizedBox.shrink(),
              );
            },
            routerConfig: router,
          );
        },
      ),
    );
  }
}
