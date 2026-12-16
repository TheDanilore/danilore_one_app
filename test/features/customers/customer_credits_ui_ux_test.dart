import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/network/network_cubit.dart';
import 'package:danilore_one_app/core/network/network_state.dart';
import 'package:danilore_one_app/core/router/app_router.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/features/customers/data/cache/credit_movements_cache.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_list_result_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/customers/domain/repositories/customer_credits_repository.dart';
import 'package:danilore_one_app/features/customers/domain/usecases/customer_credit_usecase.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/credit_movements/customer_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/customer_credit/customer_credit_list_cubit.dart';
import 'package:danilore_one_app/features/customers/presentation/screens/admin/customer_credit_movements_screen.dart';
import 'package:danilore_one_app/features/customers/presentation/screens/admin/customer_credits_screen.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movement_card.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_data_table.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/credit_account_card.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/customer_credits_table.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/tablet/credits_tablet_master_detail.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_active_credits_card.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell_layout.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/sidebar/admin_menu_builder.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit()
    : super(
        const AuthState(
          authStatus: AuthStatus.authenticated,
          viewState: ViewState.success,
          currentUser: AuthUserEntity(
            id: 'u-admin',
            authUserId: 'auth-admin',
            email: 'admin@test.com',
            role: 'admin',
            fullName: 'Admin QA',
            phone: '999999999',
            documentType: 'DNI',
            documentNumber: '12345678',
            isActive: true,
          ),
        ),
      );

  @override
  bool hasPermission(String permissionCode) =>
      state.currentUser?.hasPermission(permissionCode) ?? false;

  @override
  bool hasAnyPermission(Iterable<String> permissionCodes) =>
      state.currentUser?.hasAnyPermission(permissionCodes) ?? false;

  @override
  bool hasRole(String roleName) =>
      state.currentUser?.hasRole(roleName) ?? false;

  @override
  bool get isAdmin => state.currentUser?.isAdmin ?? false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppConfigCubit extends Cubit<AppConfigState>
    implements AppConfigCubit {
  _FakeAppConfigCubit() : super(const AppConfigState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNetworkCubit extends Cubit<NetworkState> implements NetworkCubit {
  _FakeNetworkCubit() : super(const NetworkConnected());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCustomerCreditsRepository implements CustomerCreditsRepository {
  final List<CustomerCreditEntity> accounts;
  final List<CreditMovementEntity> movements;

  _FakeCustomerCreditsRepository({
    required this.accounts,
    required this.movements,
  });

  @override
  ({CustomerCreditListResultEntity data, bool isStale})?
  getCachedCreditAccountsPage({
    required int limit,
    required int offset,
    String? query,
    bool showOnlyWithDebt = false,
  }) => null;

  @override
  ({
    CustomerCreditListResultEntity data,
    String searchQuery,
    bool withDebtOnly,
    int page,
    int pageSize,
    bool isStale,
  })?
  getLatestCachedSnapshot() => null;

  @override
  void invalidateCache() {}

  @override
  Future<Either<Failure, CustomerCreditListResultEntity>> getCreditAccounts({
    required int limit,
    required int offset,
    String? query,
    bool showOnlyWithDebt = false,
    bool forceRefresh = false,
  }) async {
    final filtered =
        accounts.where((a) {
          if (showOnlyWithDebt && a.currentDebt <= 0) return false;
          if (query != null && query.isNotEmpty) {
            return (a.customerName ?? '').toLowerCase().contains(
              query.toLowerCase(),
            );
          }
          return true;
        }).toList();

    final totalDebt = filtered.fold<double>(0.0, (s, a) => s + a.currentDebt);
    return Right(
      CustomerCreditListResultEntity(
        accounts: filtered,
        totalCount: filtered.length,
        totalDebt: totalDebt,
        activeAccounts: filtered.where((a) => a.isActive).length,
        suspendedAccounts: filtered.where((a) => !a.isActive).length,
        maxedOutAccounts: filtered.where((a) => a.isMaxedOut).length,
        debtCount: filtered.where((a) => a.currentDebt > 0).length,
      ),
    );
  }

  @override
  Future<Either<Failure, ({List<CreditMovementEntity> items, int totalCount})>>
  getCreditMovements({
    required String creditId,
    required int limit,
    required int offset,
    String? dateFilter,
    String? movementType,
  }) async {
    final filtered =
        movements.where((m) {
          if (movementType != null &&
              movementType.isNotEmpty &&
              movementType != 'ALL') {
            return m.movementType == movementType;
          }
          return true;
        }).toList();
    return Right((items: filtered, totalCount: filtered.length));
  }

  @override
  Future<
    Either<
      Failure,
      ({
        double totalCharged,
        double totalPaid,
        int chargeCount,
        int paymentCount,
      })
    >
  >
  getCreditMovementsTotals({
    required String creditId,
    String? dateFilter,
  }) async {
    double charged = 0;
    double paid = 0;
    int chargeCount = 0;
    int paymentCount = 0;
    for (final m in movements) {
      if (m.movementType == 'CHARGE') {
        charged += m.amount;
        chargeCount++;
      } else {
        paid += m.amount;
        paymentCount++;
      }
    }
    return Right((
      totalCharged: charged,
      totalPaid: paid,
      chargeCount: chargeCount,
      paymentCount: paymentCount,
    ));
  }

  @override
  Future<Either<Failure, CustomerCreditEntity>> toggleCreditStatus(
    String creditId,
    bool isActive,
  ) async => Right(accounts.first.copyWith(isActive: isActive));

  @override
  Future<Either<Failure, CustomerCreditEntity>> createCreditAccount({
    required String customerId,
    required double creditLimit,
  }) async => Right(accounts.first);

  @override
  Future<Either<Failure, CustomerCreditEntity?>> getCreditAccountById(
    String creditId,
  ) async => Right(accounts.where((a) => a.id == creditId).firstOrNull);

  @override
  Future<Either<Failure, CustomerCreditEntity?>> getCreditAccountByCustomer(
    String customerId,
  ) async => Right(accounts.first);

  @override
  Future<Either<Failure, CustomerCreditReportEntity>> getDetailedCreditReport({
    required String creditId,
    String? customerId,
    String? dateFilter,
  }) async => Right(
    CustomerCreditReportEntity(
      account:
          accounts.where((a) => a.id == creditId).firstOrNull ?? accounts.first,
      movements: movements,
      generatedAt: DateTime(2026, 12, 16),
      dateFilter: dateFilter,
    ),
  );

  @override
  Future<Either<Failure, void>> registerPayment({
    required String customerId,
    required String creditId,
    required double amount,
    String? accountId,
    String? orderId,
    String? notes,
    String? shiftId,
    String? idempotencyKey,
  }) async => const Right(null);

  @override
  Future<Either<Failure, List<CustomerEntity>>> searchCustomersWithoutCredit(
    String query, {
    int limit = 8,
  }) async => const Right([]);

  @override
  Future<Either<Failure, CustomerCreditEntity>> updateCreditLimit({
    required String creditId,
    required double newLimit,
  }) async => Right(accounts.first.copyWith(creditLimit: newLimit));
}

List<CustomerCreditEntity> _sampleAccounts() => const [
  CustomerCreditEntity(
    id: 'cred-1',
    customerRecordId: 'cust-1',
    customerName: 'Danilore Cliente',
    customerDocument: '72112233',
    customerPhone: '987654321',
    creditLimit: 1500.0,
    currentDebt: 150.0,
    isActive: true,
  ),
  CustomerCreditEntity(
    id: 'cred-2',
    customerRecordId: 'cust-2',
    customerName: 'Daniel Gordillo',
    customerDocument: '44556677',
    customerPhone: '912345678',
    creditLimit: 500.0,
    currentDebt: 73.0,
    isActive: true,
  ),
];

List<CreditMovementEntity> _sampleMovements() => [
  CreditMovementEntity(
    id: 'mov-1',
    customerCreditId: 'cred-1',
    orderId: 'ord-1',
    orderNumber: '#8bedc0ac4',
    orderTotalAmount: 90.0,
    movementType: 'CHARGE',
    amount: 90.0,
    paymentMethod: 'CRÉDITO',
    notes: 'Venta de abono foliar',
    createdByName: 'Lorenzo Daniel',
    createdAt: DateTime(2026, 10, 14, 10, 30),
  ),
  CreditMovementEntity(
    id: 'mov-2',
    customerCreditId: 'cred-1',
    orderId: 'ord-2',
    orderNumber: 'c773a302',
    orderTotalAmount: 40.0,
    movementType: 'PAYMENT',
    amount: 40.0,
    orderPaymentMethod: 'EFECTIVO',
    notes: 'Abono en caja principal',
    createdByName: 'Lorenzo Daniel',
    createdAt: DateTime(2026, 10, 13, 15, 20),
  ),
];

Widget _wrapWithShell({
  required Widget child,
  required AuthCubit authCubit,
  required AppConfigCubit appConfigCubit,
  required NetworkCubit networkCubit,
  required ValueNotifier<AdminHeaderConfig> headerNotifier,
  required bool isDesktopShell,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>.value(value: authCubit),
      BlocProvider<AppConfigCubit>.value(value: appConfigCubit),
      BlocProvider<NetworkCubit>.value(value: networkCubit),
    ],
    child: MaterialApp(
      home: AdminShellScope(
        headerNotifier: headerNotifier,
        isDesktop: isDesktopShell,
        updateHeader: (cfg) => headerNotifier.value = cfg,
        child: Scaffold(
          body: child,
          floatingActionButton: ValueListenableBuilder<AdminHeaderConfig>(
            valueListenable: headerNotifier,
            builder:
                (_, cfg, _) =>
                    cfg.floatingActionButton ?? const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    CreditMovementsCache().clear();
    await sl.reset();

    final fakeRepo = _FakeCustomerCreditsRepository(
      accounts: _sampleAccounts(),
      movements: _sampleMovements(),
    );

    sl.registerFactory<CustomerCreditListCubit>(
      () => CustomerCreditListCubit(
        GetCreditAccountsUseCase(fakeRepo),
        ToggleCreditStatusUseCase(fakeRepo),
        CreateCreditAccountUseCase(fakeRepo),
        UpdateCreditLimitUseCase(fakeRepo),
        RegisterCreditPaymentUseCase(fakeRepo),
      ),
    );
    sl.registerFactory<CustomerCreditMovementsCubit>(
      () => CustomerCreditMovementsCubit(fakeRepo),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  group('Routing y Menú Activo para Créditos', () {
    test('AdminMenuBuilder resalta Créditos en ruta de movimientos', () {
      expect(
        AdminMenuBuilder.isRouteActive(
          '/customer-credits',
          '/customer-credit-movements/cred-1',
        ),
        isTrue,
      );
      expect(
        AdminMenuBuilder.isRouteActive(
          '/customer-credits',
          '/customer-credit-movements',
        ),
        isTrue,
      );
      expect(
        AdminMenuBuilder.isRouteActive(
          '/',
          '/customer-credit-movements/cred-1',
        ),
        isFalse,
      );
    });

    test('AppRouter configura optionURLReflectsImperativeAPIs en true', () {
      final authCubit = _FakeAuthCubit();
      addTearDown(authCubit.close);
      AppRouter.createRouter(authCubit);
      expect(GoRouter.optionURLReflectsImperativeAPIs, isTrue);
    });

    testWidgets(
      'AdminShellHelper.resolveCurrentPath detecta ruta pushed mediante ImperativeRouteMatch',
      (tester) async {
        late GoRouter router;
        router = GoRouter(
          initialLocation: '/',
          routes: [
            ShellRoute(
              builder: (context, state, child) => Scaffold(body: child),
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const Text('Dashboard Home'),
                ),
                GoRoute(
                  path: '/customer-credit-movements/:creditId',
                  builder: (_, _) => const Text('Credit Movements'),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(AdminShellHelper.resolveCurrentPath(router), '/');

        router.push('/customer-credit-movements/cred-1');
        await tester.pumpAndSettle();
        expect(
          AdminShellHelper.resolveCurrentPath(router),
          '/customer-credit-movements/cred-1',
        );
        expect(
          AdminMenuBuilder.isRouteActive(
            '/customer-credits',
            AdminShellHelper.resolveCurrentPath(router),
          ),
          isTrue,
        );
        expect(
          AdminMenuBuilder.isRouteActive(
            '/',
            AdminShellHelper.resolveCurrentPath(router),
          ),
          isFalse,
        );
      },
    );
  });

  group('CustomerCreditsScreen UI/UX Camaleónica y Atajos', () {
    testWidgets(
      'Desktop 1440x900 muestra CustomerCreditsTable y silencia atajos dentro de búsqueda',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Cuentas por Cobrar'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapWithShell(
            child: const CustomerCreditsScreen(),
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CustomerCreditsTable), findsOneWidget);
        expect(find.text('Danilore Cliente'), findsOneWidget);
        expect(find.text('Daniel Gordillo'), findsOneWidget);

        // Atajo '/' enfoca el buscador sin lanzar error y 'N' no abre modal si EditableText tiene foco.
        await tester.tap(find.byType(TextField).first);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.pump();
        expect(find.text('Nueva Línea de Crédito'), findsNothing);
      },
    );

    testWidgets(
      'Tablet 820x1024 muestra CreditsTabletMasterDetail y cambia detalle al seleccionar cliente',
      (tester) async {
        tester.view.physicalSize = const Size(820, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Cuentas por Cobrar'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapWithShell(
            child: const CustomerCreditsScreen(),
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CreditsTabletMasterDetail), findsOneWidget);
        await tester.tap(find.text('Daniel Gordillo').first);
        await tester.pumpAndSettle();
        expect(find.text('S/ 73.00'), findsWidgets);
      },
    );

    testWidgets(
      'Móvil 390x844 renderiza CreditAccountCard y FAB glass sin overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Cuentas por Cobrar'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapWithShell(
            child: const CustomerCreditsScreen(),
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CreditAccountCard), findsNWidgets(2));
        expect(find.text('Nueva Línea'), findsWidgets);
      },
    );
  });

  group('CustomerCreditMovementsScreen UI/UX y Navegación', () {
    testWidgets(
      'Desktop 1440x900 renderiza ledger sin sufijos visibles [Alt + A]/[Alt + E]',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Historial de Crédito'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapWithShell(
            child: const CustomerCreditMovementsScreen(
              creditId: 'cred-1',
              customerName: '',
            ),
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MovementsLedgerDataTable), findsOneWidget);
        // Ruta limpia por :creditId carga nombre, deuda y límite automáticamente sin query params.
        expect(find.text('Danilore Cliente'), findsOneWidget);
        expect(find.text('S/ 150.00'), findsOneWidget);
        expect(find.text('Límite: S/ 1500.00'), findsOneWidget);
        // Normaliza '#' sin duplicar ('##8bedc0ac4').
        expect(find.text('#8bedc0ac4'), findsOneWidget);
        expect(find.text('##8bedc0ac4'), findsNothing);
        expect(find.text('Registrar Abono'), findsOneWidget);
        expect(find.text('Exportar Estado de Cuenta'), findsOneWidget);
        expect(find.text('[Alt + A]'), findsNothing);
        expect(find.text('[Alt + E]'), findsNothing);
      },
    );

    testWidgets(
      'Móvil 390x844 renderiza timeline de MovementCard y permite expandir detalle',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authCubit = _FakeAuthCubit();
        final appConfigCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final headerNotifier = ValueNotifier(
          const AdminHeaderConfig(title: 'Historial de Crédito'),
        );
        addTearDown(() async {
          headerNotifier.dispose();
          await authCubit.close();
          await appConfigCubit.close();
          await networkCubit.close();
        });

        await tester.pumpWidget(
          _wrapWithShell(
            child: const CustomerCreditMovementsScreen(
              creditId: 'cred-1',
              customerName: 'Danilore Cliente',
              currentDebt: 150.0,
              creditLimit: 1500.0,
              customerId: 'cust-1',
            ),
            authCubit: authCubit,
            appConfigCubit: appConfigCubit,
            networkCubit: networkCubit,
            headerNotifier: headerNotifier,
            isDesktopShell: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MovementCard), findsNWidgets(2));
        await tester.tap(find.byType(MovementCard).first);
        await tester.pumpAndSettle();
        expect(find.text('Ver pedido'), findsOneWidget);
      },
    );
  });

  group('DashboardActiveCreditsCard navegación con ruta limpia', () {
    testWidgets(
      'Navega a /customer-credit-movements/:creditId con ruta limpia sin query strings',
      (tester) async {
        String? pushedLocation;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder:
                  (context, _) => const Scaffold(
                    body: SingleChildScrollView(
                      child: DashboardActiveCreditsCard(
                        activeCredits: [
                          CustomerCreditAgingEntity(
                            creditId: 'cred-1',
                            customerId: 'cust-1',
                            customerName: 'Danilore Cliente',
                            creditLimit: 1500.0,
                            currentDebt: 150.0,
                            daysWithDebt: 52,
                            averagePaymentDays: 4.0,
                            totalPaymentsCount: 5,
                          ),
                        ],
                      ),
                    ),
                  ),
            ),
            GoRoute(
              path: '/customer-credit-movements/:creditId',
              builder: (context, state) {
                pushedLocation = state.uri.toString();
                return const Scaffold(body: Text('Detalle Movimientos'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        final authCubit = _FakeAuthCubit();
        addTearDown(authCubit.close);

        await tester.pumpWidget(
          BlocProvider<AuthCubit>.value(
            value: authCubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Danilore Cliente'));
        await tester.pumpAndSettle();

        expect(pushedLocation, '/customer-credit-movements/cred-1');
      },
    );
  });
}
