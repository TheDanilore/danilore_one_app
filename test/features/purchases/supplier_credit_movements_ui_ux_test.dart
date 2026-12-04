import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/enums/view_state.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/network/network_cubit.dart';
import 'package:danilore_one_app/core/network/network_state.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_supplier_credits_card.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/bloc/notifications/notifications_cubit.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/bloc/notifications/notifications_state.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/bloc/sidebar_badge/sidebar_badge_cubit.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/bloc/sidebar_badge/sidebar_badge_state.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_shell_layout.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/sidebar/admin_menu_builder.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_supplier_credit_movements_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/generate_supplier_credit_movements_pdf_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/supplier_credit_movements_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSupplierCreditMovementsRepository
    implements SupplierCreditMovementsRepository {
  SupplierCreditEntity? accountToReturn;
  List<SupplierCreditMovementEntity> movementsToReturn = const [];
  int totalCountToReturn = 0;

  @override
  Future<Either<Failure, SupplierCreditEntity?>> fetchCreditAccountById(
    String creditId,
  ) async {
    return Right(accountToReturn);
  }

  @override
  Future<Either<Failure, SupplierMovementsPageData>> fetchMovementsPaginated({
    required String creditId,
    required int page,
    required int pageSize,
    required MovementDateFilter dateFilter,
    String? movementType,
  }) async {
    return Right((
      movements: movementsToReturn,
      totalCount: totalCountToReturn,
      totalCharged: 2480.0,
      totalPaid: 0.0,
      chargeCount: movementsToReturn.where((m) => m.isCharge).length,
      paymentCount: movementsToReturn.where((m) => !m.isCharge).length,
    ));
  }

  @override
  Future<Either<Failure, Uint8List>> generateMovementsPdf({
    required String supplierName,
    required List<SupplierCreditMovementEntity> allMovementsForPdf,
  }) async {
    return Right(Uint8List(0));
  }
}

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

class _FakeSidebarBadgeCubit extends Cubit<SidebarBadgeState>
    implements SidebarBadgeCubit {
  _FakeSidebarBadgeCubit() : super(const SidebarBadgeLoaded(0));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationsCubit extends Cubit<NotificationsState>
    implements NotificationsCubit {
  _FakeNotificationsCubit() : super(const NotificationsState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SupplierCreditMovements & Routing Regression', () {
    test('AdminMenuBuilder activa /supplier-credits en movimientos', () {
      expect(
        AdminMenuBuilder.isRouteActive(
          '/supplier-credits',
          '/supplier-credit-movements/d200fde8-1d6a-412d-9e66-276240c88123',
        ),
        isTrue,
      );
      expect(
        AdminMenuBuilder.isRouteActive(
          '/',
          '/supplier-credit-movements/d200fde8-1d6a-412d-9e66-276240c88123',
        ),
        isFalse,
      );
    });

    test(
      'SupplierCreditMovementsCubit hidrata cuenta en deep-link y calcula totalPages con pageSize consistente',
      () async {
        final repo =
            _FakeSupplierCreditMovementsRepository()
              ..accountToReturn = const SupplierCreditEntity(
                creditId: 'cred-sup-1',
                supplierId: 'sup-1',
                supplierName: 'Agrevo',
                supplierTaxId: '20123456789',
                creditLimit: 0.0,
                currentDebt: 2480.0,
                isActive: true,
              )
              ..totalCountToReturn = 31
              ..movementsToReturn = [
                SupplierCreditMovementEntity(
                  id: 'mov-1',
                  creditId: 'cred-sup-1',
                  purchaseOrderId: 'po-123',
                  movementType: 'CHARGE',
                  amount: 2480.0,
                  createdAt: DateTime(2026, 10, 14),
                  createdByName: 'Lorenzo',
                ),
              ];

        final cubit = SupplierCreditMovementsCubit(
          fetchMovementsUseCase: FetchSupplierCreditMovementsUseCase(repo),
          generatePdfUseCase: GenerateSupplierCreditMovementsPdfUseCase(repo),
          creditId: 'cred-sup-1',
          supplierName: '',
        );

        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(cubit.state.supplierName, 'Agrevo');
        expect(cubit.state.supplierId, 'sup-1');
        expect(cubit.state.currentDebt, 2480.0);
        expect(cubit.state.pageSize, 15);
        expect(cubit.state.totalPages, 3);

        cubit.setPageSize(25);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(cubit.state.pageSize, 25);
        expect(cubit.state.totalPages, 2);

        await cubit.close();
      },
    );

    testWidgets(
      'SupplierCreditMovementsScreen dentro de AdminShellLayout Desktop no lanza ProviderNotFoundException en TopBar',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo =
            _FakeSupplierCreditMovementsRepository()
              ..accountToReturn = const SupplierCreditEntity(
                creditId: 'cred-sup-1',
                supplierId: 'sup-1',
                supplierName: 'Agrevo',
                supplierTaxId: '20100100100',
                creditLimit: 5000.0,
                currentDebt: 2480.0,
                isActive: true,
              )
              ..totalCountToReturn = 1
              ..movementsToReturn = [
                SupplierCreditMovementEntity(
                  id: 'mov-1',
                  creditId: 'cred-sup-1',
                  purchaseOrderId: 'po-short',
                  movementType: 'CHARGE',
                  amount: 2480.0,
                  createdAt: DateTime(2026, 10, 14),
                  createdByName: 'Lorenzo',
                  orderTotalAmount: 2480.0,
                ),
              ];

        final cubit = SupplierCreditMovementsCubit(
          fetchMovementsUseCase: FetchSupplierCreditMovementsUseCase(repo),
          generatePdfUseCase: GenerateSupplierCreditMovementsPdfUseCase(repo),
          creditId: 'cred-sup-1',
          supplierName: 'Agrevo',
        );

        final authCubit = _FakeAuthCubit();
        final configCubit = _FakeAppConfigCubit();
        final networkCubit = _FakeNetworkCubit();
        final badgeCubit = _FakeSidebarBadgeCubit();
        final notifCubit = _FakeNotificationsCubit();
        addTearDown(() async {
          await cubit.close();
          await authCubit.close();
          await configCubit.close();
          await networkCubit.close();
          await badgeCubit.close();
          await notifCubit.close();
        });

        final router = GoRouter(
          initialLocation: '/supplier-credit-movements/cred-sup-1',
          routes: [
            ShellRoute(
              builder:
                  (context, state, child) => MultiBlocProvider(
                    providers: [
                      BlocProvider<AuthCubit>.value(value: authCubit),
                      BlocProvider<AppConfigCubit>.value(value: configCubit),
                      BlocProvider<NetworkCubit>.value(value: networkCubit),
                      BlocProvider<SidebarBadgeCubit>.value(value: badgeCubit),
                      BlocProvider<NotificationsCubit>.value(value: notifCubit),
                    ],
                    child: AdminShellLayout(child: child),
                  ),
              routes: [
                GoRoute(
                  path: '/supplier-credit-movements/:creditId',
                  builder:
                      (context, state) => BlocProvider.value(
                        value: cubit,
                        child: const SupplierCreditMovementsScreen(
                          creditId: 'cred-sup-1',
                          supplierName: 'Agrevo',
                          currentDebt: 2480.0,
                          creditLimit: 5000.0,
                        ),
                      ),
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Agrevo'), findsWidgets);
        expect(find.text('ACCIONES RÁPIDAS'), findsOneWidget);
        expect(find.text('ORDEN DE COMPRA'), findsOneWidget);
        expect(find.text('#PO-SHORT'), findsOneWidget);
      },
    );

    testWidgets(
      'DashboardSupplierCreditsCard renderiza en Desktop y navega con push a URL limpia',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        String? pushedLocation;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder:
                  (context, state) => Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: DashboardSupplierCreditsCard(
                        supplierCredits: const [
                          SupplierCreditPayableEntity(
                            creditId: 'cred-agrevo-1',
                            supplierId: 'sup-agrevo',
                            supplierName: 'Agrevo',
                            supplierRuc: '20123456789',
                            currentDebt: 2480.0,
                            creditLimit: 0.0,
                            daysWithDebt: 86,
                          ),
                        ],
                        totalPayablesGlobal: 3851.48,
                        totalSuppliersCount: 1,
                        pendingPurchaseOrdersAmount: 1371.48,
                        pendingPurchaseOrdersCount: 1,
                      ),
                    ),
                  ),
            ),
            GoRoute(
              path: '/supplier-credit-movements/:creditId',
              builder: (context, state) {
                pushedLocation = state.uri.toString();
                return const Scaffold(body: Text('Movimientos OK'));
              },
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        final err = tester.takeException();
        expect(err, isNull, reason: err?.toString());
        expect(find.text('PROVEEDOR'), findsOneWidget);
        expect(find.text('Agrevo'), findsOneWidget);

        await tester.tap(find.text('Agrevo'));
        await tester.pumpAndSettle();

        expect(pushedLocation, '/supplier-credit-movements/cred-agrevo-1');
        expect(find.text('Movimientos OK'), findsOneWidget);
      },
    );
  });
}
