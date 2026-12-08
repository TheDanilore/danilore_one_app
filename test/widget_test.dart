import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/network/network_cubit.dart';
import 'package:danilore_one_app/core/network/network_state.dart';
import 'package:danilore_one_app/core/theme/bloc/theme_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/main.dart';

/// Implementación manual simulada de AuthCubit para pruebas nativas rápidas.
class FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  // Instanciamos el estado real usando sus valores por defecto (AuthStatus.initial).
  FakeAuthCubit() : super(const AuthState());

  @override
  Future<void> checkSession({bool force = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeNetworkCubit extends Cubit<NetworkState> implements NetworkCubit {
  FakeNetworkCubit() : super(const NetworkConnected());

  @override
  bool get isOnline => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeThemeCubit extends Cubit<ThemeMode> implements ThemeCubit {
  FakeThemeCubit() : super(ThemeMode.light);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAppConfigCubit extends Cubit<AppConfigState>
    implements AppConfigCubit {
  FakeAppConfigCubit() : super(const AppConfigState());

  @override
  Future<void> loadConfig({bool force = false}) async {}

  @override
  Future<void> fetchSettings({bool force = false}) async {}

  @override
  Future<void> loadBusinessInfo({bool force = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    await sl.reset();
    sl.registerFactory<NetworkCubit>(() => FakeNetworkCubit());
    sl.registerFactory<ThemeCubit>(() => FakeThemeCubit());
    sl.registerFactory<AppConfigCubit>(() => FakeAppConfigCubit());
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('Prueba inicial de inicialización de la aplicacion', (
    WidgetTester tester,
  ) async {
    final fakeAuthCubit = FakeAuthCubit();

    // Creamos una configuración de enrutamiento básica para el árbol de prueba.
    final testRouter = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: SizedBox.shrink()),
        ),
      ],
    );

    // Inicializamos la UI inyectando los parámetros requeridos por el constructor de MyApp.
    await tester.pumpWidget(
      MyApp(authCubit: fakeAuthCubit, router: testRouter),
    );

    // Confirmación atómica de compilación y montaje exitoso en el árbol de widgets.
    expect(find.byType(MyApp), findsOneWidget);
  });
}
