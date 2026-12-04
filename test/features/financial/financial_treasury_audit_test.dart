import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/core/theme/app_theme.dart';
import 'package:danilore_one_app/core/usecases/usecase.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/domain/usecases/get_current_user_uc.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/financial_accounts_repository.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_account_movement_totals_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_account_movements_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_financial_accounts_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/save_account_movement_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/save_financial_account_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/transfer_funds_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/account_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/accounts_global_balance_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movement_detail_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_dashboard_summary.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/screen/financial_screen_header_actions.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shift_detail_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shifts_tab.dart';

class _FakeFinancialAccountsRepository implements FinancialAccountsRepository {
  int getAccountsCalls = 0;
  bool? lastForce;
  bool shouldThrow = false;
  int invalidateCalls = 0;
  List<FinancialAccountEntity> accountsToReturn = [];

  @override
  Future<List<FinancialAccountEntity>> getAccounts({
    required int page,
    required int pageSize,
    bool force = false,
  }) async {
    getAccountsCalls++;
    lastForce = force;
    if (shouldThrow) {
      throw Exception('Network timeout');
    }
    return accountsToReturn;
  }

  @override
  Future<FinancialAccountEntity?> getAccountById(String accountId) async =>
      accountsToReturn.where((a) => a.id == accountId).firstOrNull;

  @override
  Future<int> getAccountsCount() async => accountsToReturn.length;

  @override
  void invalidateCache() {
    invalidateCalls++;
  }

  @override
  Future<void> saveAccount({
    String? accountId,
    required String name,
    required String type,
    required bool isActive,
    double? initialBalance,
    String currencyCode = 'PEN',
    String? warehouseId,
  }) async {}
}

class _FakeAccountMovementsRepository implements AccountMovementsRepository {
  bool shouldThrowOnSave = false;
  MovementPageResult pageResult = const MovementPageResult(
    items: [],
    totalCount: 0,
  );

  @override
  Future<MovementPageResult> getMovements({
    required MovementFilters filters,
    required int page,
    required int pageSize,
  }) async {
    return pageResult;
  }

  @override
  Future<int> getMovementsCount({required MovementFilters filters}) async =>
      pageResult.totalCount;

  @override
  Future<MovementTotals> getMovementTotals({
    required MovementFilters filters,
  }) async => MovementTotals(
    totalIncome: pageResult.totalIncome,
    totalExpense: pageResult.totalExpense,
  );

  @override
  Future<void> registerManualMovement({
    required String profileId,
    required String accountId,
    required String movementType,
    required double amount,
    required String description,
  }) async {
    if (shouldThrowOnSave) {
      throw Exception('Saldo insuficiente en cuenta');
    }
  }

  @override
  Future<AccountMovementEntity?> getMovementById(String id) async =>
      pageResult.items.where((m) => m.id == id).firstOrNull;

  @override
  Future<void> transferFunds({
    required String profileId,
    required String sourceAccountId,
    required String destAccountId,
    required double amount,
    required String description,
  }) async {
    if (shouldThrowOnSave) {
      throw Exception('Error en transferencia');
    }
  }
}

class _FakeGetCurrentUserUseCase extends Fake implements GetCurrentUserUseCase {
  @override
  Future<Either<Failure, AuthUserEntity>> call(NoParams params) async {
    return right(
      const AuthUserEntity(
        id: 'profile-1',
        authUserId: 'auth-1',
        email: 'admin@test.com',
        role: 'admin',
        fullName: 'Admin Test',
        phone: '999999999',
        documentType: 'DNI',
        documentNumber: '12345678',
        isActive: true,
      ),
    );
  }
}

void main() {
  group('Financial Entities Value Equality', () {
    test(
      'FinancialAccountEntity con mismo id y distinto balance NO es igual',
      () {
        final now = DateTime(2026, 12, 1, 10, 0);
        final a1 = FinancialAccountEntity(
          id: 'acc-1',
          name: 'Caja Principal',
          type: 'CAJA',
          balance: 100.0,
          isActive: true,
          createdAt: now,
        );
        final a2 = a1.copyWith(balance: 250.0);

        expect(a1, isNot(equals(a2)));
        expect(a1.copyWith(), equals(a1));
      },
    );

    test('AccountMovementEntity con mismo id y distinto monto NO es igual', () {
      final now = DateTime(2026, 12, 1, 10, 0);
      final m1 = AccountMovementEntity(
        id: 'mov-1',
        accountId: 'acc-1',
        movementType: 'INCOME',
        amount: 50.0,
        description: 'Venta',
        createdAt: now,
      );
      final m2 = AccountMovementEntity(
        id: 'mov-1',
        accountId: 'acc-1',
        movementType: 'INCOME',
        amount: 75.0,
        description: 'Venta',
        createdAt: now,
      );

      expect(m1, isNot(equals(m2)));
    });
  });

  group('FinancialAccountsCubit Refresh & Error Resilience', () {
    late _FakeFinancialAccountsRepository repo;
    late FinancialAccountsCubit cubit;

    setUp(() {
      repo = _FakeFinancialAccountsRepository();
      cubit = FinancialAccountsCubit(
        getAccounts: GetFinancialAccountsUseCase(repo),
        saveAccount: SaveFinancialAccountUseCase(repo),
      );
    });

    tearDown(() => cubit.close());

    test(
      'fetchAccounts(force: true) actualiza saldos aunque los IDs coincidan',
      () async {
        final now = DateTime(2026, 12, 1);
        repo.accountsToReturn = [
          FinancialAccountEntity(
            id: 'acc-1',
            name: 'Caja',
            type: 'CAJA',
            balance: 100.0,
            isActive: true,
            createdAt: now,
          ),
        ];

        await cubit.fetchAccounts();
        expect(cubit.state, isA<FinancialAccountsLoaded>());
        expect(
          (cubit.state as FinancialAccountsLoaded).accounts.first.balance,
          100.0,
        );

        // Cambia el balance en servidor manteniendo el mismo ID
        repo.accountsToReturn = [
          FinancialAccountEntity(
            id: 'acc-1',
            name: 'Caja',
            type: 'CAJA',
            balance: 380.50,
            isActive: true,
            createdAt: now,
          ),
        ];

        await cubit.fetchAccounts(force: true);
        expect(repo.getAccountsCalls, 2);
        expect(repo.lastForce, isTrue);
        final loaded = cubit.state as FinancialAccountsLoaded;
        expect(loaded.accounts.first.balance, 380.50);
        expect(loaded.isRefreshing, isFalse);
        expect(loaded.refreshError, isNull);
      },
    );

    test(
      'error al refrescar con datos en memoria conserva la lista y reporta refreshError',
      () async {
        final now = DateTime(2026, 12, 1);
        repo.accountsToReturn = [
          FinancialAccountEntity(
            id: 'acc-1',
            name: 'BCP',
            type: 'BANCO',
            balance: 500.0,
            isActive: true,
            createdAt: now,
          ),
        ];

        await cubit.fetchAccounts();
        repo.shouldThrow = true;
        await cubit.fetchAccounts(force: true);

        expect(cubit.state, isA<FinancialAccountsLoaded>());
        final loaded = cubit.state as FinancialAccountsLoaded;
        expect(loaded.accounts.length, 1);
        expect(loaded.accounts.first.balance, 500.0);
        expect(loaded.refreshError, isNotNull);
      },
    );
  });

  group('AccountMovementsCubit Snapshot Preservation', () {
    late _FakeAccountMovementsRepository movRepo;
    late _FakeFinancialAccountsRepository accRepo;
    late AccountMovementsCubit cubit;

    setUp(() {
      movRepo = _FakeAccountMovementsRepository();
      accRepo = _FakeFinancialAccountsRepository();
      cubit = AccountMovementsCubit(
        getMovements: GetAccountMovementsUseCase(movRepo),
        saveMovement: SaveAccountMovementUseCase(movRepo),
        transferFunds: TransferFundsUseCase(movRepo, accRepo),
        getCurrentUser: _FakeGetCurrentUserUseCase(),
        getTotals: GetAccountMovementTotalsUseCase(movRepo),
      );
    });

    tearDown(() => cubit.close());

    test(
      'AccountMovementSaveError preserva previousMovements y totales',
      () async {
        final now = DateTime(2026, 12, 1);
        movRepo.pageResult = MovementPageResult(
          items: [
            AccountMovementEntity(
              id: 'mov-1',
              accountId: 'acc-1',
              movementType: 'INCOME',
              amount: 120.0,
              description: 'Ingreso inicial',
              createdAt: now,
            ),
          ],
          totalCount: 1,
          totalIncome: 120.0,
          totalExpense: 0.0,
        );

        await cubit.fetchMovements();
        movRepo.shouldThrowOnSave = true;

        await cubit.saveMovement(
          accountId: 'acc-1',
          movementType: 'EXPENSE',
          amount: 999.0,
          description: 'Egreso fallido',
        );

        expect(cubit.state, isA<AccountMovementSaveError>());
        final errState = cubit.state as AccountMovementSaveError;
        expect(errState.previousMovements.length, 1);
        expect(errState.totalIncome, 120.0);
      },
    );
  });

  group('FinancialCurrencyUtils', () {
    test('formatea símbolos y normaliza BILLETERA_DIGITAL', () {
      expect(FinancialCurrencyUtils.formatSymbol('PEN'), 'S/');
      expect(FinancialCurrencyUtils.formatSymbol('USD'), r'$');
      expect(FinancialCurrencyUtils.formatSymbol('EUR'), '€');
      expect(
        FinancialCurrencyUtils.normalizeAccountType('BILLETERA_DIGITAL'),
        'DIGITAL',
      );
    });
  });

  group('FinancialHeaderActionsBuilder Hoisted Header Safety', () {
    testWidgets(
      'las acciones construidas dentro del proveedor funcionan al montarse fuera de BlocProvider<FinancialAccountsCubit>',
      (tester) async {
        final completer = Completer<List<FinancialAccountEntity>>();
        final repo = _PendingAccountsRepo(completer);
        final cubit = FinancialAccountsCubit(
          getAccounts: GetFinancialAccountsUseCase(repo),
          saveAccount: SaveFinancialAccountUseCase(repo),
        );
        addTearDown(() async {
          if (!completer.isCompleted) {
            completer.complete(const []);
          }
          await cubit.close();
        });

        List<Widget>? hoistedActions;

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<FinancialAccountsCubit>.value(
              value: cubit,
              child: Builder(
                builder: (providerContext) {
                  hoistedActions = FinancialHeaderActionsBuilder.build(
                    context: providerContext,
                    isMobile: false,
                    canCreateMovements: true,
                    canManageAccounts: true,
                    onRefresh: () {},
                    onNewMovement: () {},
                    onNewAccount: () {},
                  );
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        expect(hoistedActions, isNotNull);

        // Montar las acciones en un subárbol sin BlocProvider<FinancialAccountsCubit>
        // replicando el hoisting de AdminLayout -> AdminShellLayout / AdminDesktopTopBar.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: hoistedActions!),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Emitir FinancialAccountsLoading y verificar actualización reactiva del botón
        unawaited(cubit.fetchAccounts());
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsNothing);

        completer.complete(const []);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'los botones desktop revelan atajos en Tooltip y omiten badges kbd permanentes',
      (tester) async {
        final repo = _FakeFinancialAccountsRepository();
        final cubit = FinancialAccountsCubit(
          getAccounts: GetFinancialAccountsUseCase(repo),
          saveAccount: SaveFinancialAccountUseCase(repo),
        );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<FinancialAccountsCubit>.value(
              value: cubit,
              child: Builder(
                builder: (context) {
                  final actions = FinancialHeaderActionsBuilder.build(
                    context: context,
                    isMobile: false,
                    canCreateMovements: true,
                    canManageAccounts: true,
                    onRefresh: () {},
                    onNewMovement: () {},
                    onNewAccount: () {},
                  );
                  return Scaffold(
                    body: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: actions),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('Nuevo Movimiento'), findsOneWidget);
        expect(find.text('Nueva Cuenta'), findsOneWidget);
        expect(find.byIcon(Icons.keyboard_outlined), findsNothing);
        expect(
          find.byTooltip('Registrar nuevo movimiento (N)'),
          findsOneWidget,
        );
        expect(find.byTooltip('Crear nueva cuenta o caja (C)'), findsOneWidget);
      },
    );
  });

  group('Financial UI Redesign & Dark Mode Components', () {
    setUpAll(() async {
      await initializeDateFormatting('es');
    });

    final now = DateTime(2026, 12, 1, 14, 30);
    final mockAccounts = [
      FinancialAccountEntity(
        id: 'acc-1',
        name: 'Yape',
        type: 'DIGITAL',
        balance: 2961.40,
        isActive: true,
        currencyCode: 'PEN',
        createdAt: now,
      ),
      FinancialAccountEntity(
        id: 'acc-2',
        name: 'BCP Dólares',
        type: 'BANCO',
        balance: 500.0,
        isActive: true,
        currencyCode: 'USD',
        createdAt: now,
      ),
    ];

    final mockMovement = AccountMovementEntity(
      id: 'mov-123',
      accountId: 'acc-1',
      movementType: 'EXPENSE',
      amount: 1200.0,
      description: 'Compra de inventario mayorista',
      createdAt: now,
      currencyCode: 'PEN',
      accountName: 'Caja Principal',
      createdByName: 'Lorenzo',
    );

    testWidgets(
      'AccountsGlobalBalanceCard alterna Consolidado / Ver todas y responde a tap en Light y Dark',
      (tester) async {
        var tapped = 0;

        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SizedBox(
                  width: 360,
                  child: AccountsGlobalBalanceCard(
                    activeAccounts: mockAccounts,
                    isSelected: true,
                    onTap: () => tapped++,
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Consolidado'), findsOneWidget);
          await tester.tap(find.byType(AccountsGlobalBalanceCard));
          await tester.pump();
        }

        expect(tapped, 2);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: SizedBox(
                width: 360,
                child: AccountsGlobalBalanceCard(
                  activeAccounts: mockAccounts,
                  isSelected: false,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('Ver todas'), findsOneWidget);
      },
    );

    testWidgets(
      'AccountCard muestra moneda única, subtítulo limpio y dispara onTap / onEdit en Light y Dark',
      (tester) async {
        var taps = 0;
        var edits = 0;

        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SizedBox(
                  width: 380,
                  child: AccountCard(
                    account: mockAccounts.first,
                    isSelected: true,
                    onTap: () => taps++,
                    onEdit: () => edits++,
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Yape'), findsOneWidget);
          expect(find.text('PEN'), findsOneWidget);
          expect(find.text('Digital · Global'), findsOneWidget);
          expect(find.text('Filtrando'), findsOneWidget);

          await tester.tap(find.text('Yape'));
          await tester.tap(find.byIcon(Icons.edit_outlined));
          await tester.pump();
        }

        expect(taps, 2);
        expect(edits, 2);
      },
    );

    testWidgets(
      'MovementsDashboardSummary y MovementDetailSheet renderizan sin errores en Light y Dark',
      (tester) async {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      const MovementsDashboardSummary(
                        totalIncome: 26145.80,
                        totalExpense: 19194.20,
                        isMixedCurrency: true,
                      ),
                      MovementDetailSheet(
                        movement: mockMovement,
                        onClose: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Ingresos'), findsOneWidget);
          expect(find.text('Egresos'), findsOneWidget);
          expect(find.text('Flujo Neto (Base)'), findsOneWidget);
          expect(
            find.text('Monedas mixtas convertidas a moneda base'),
            findsOneWidget,
          );
          expect(find.text('Compra de inventario mayorista'), findsOneWidget);
          expect(find.text('Caja Principal'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'AccountCard inactiva muestra subtítulo limpio sin sufijo redundante ni overflow',
      (tester) async {
        final inactiveAccount = FinancialAccountEntity(
          id: 'acc-inact',
          name: 'Caja Secundaria',
          type: 'CAJA',
          balance: 999.0,
          isActive: false,
          currencyCode: 'PEN',
          warehouseId: 'wh-1',
          warehouseName: 'Tienda Principal',
          createdAt: now,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: SizedBox(
                width: 340,
                child: AccountCard(
                  account: inactiveAccount,
                  isSelected: false,
                  onTap: () {},
                  onEdit: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Caja · Tienda Principal'), findsOneWidget);
        expect(find.textContaining('Inactiva'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ShiftCard y ShiftDetailSheet formatean montos con miles y renderizan en Light y Dark',
      (tester) async {
        final openShift = CashShiftEntity(
          id: 'sh-open',
          status: CashShiftStatus.open,
          openingAmount: 0.0,
          openedAt: now,
          accountId: 'acc-1',
          accountName: 'Caja Principal',
          openedByName: 'Lorenzo',
        );
        final closedShift = CashShiftEntity(
          id: 'sh-closed',
          status: CashShiftStatus.closed,
          openingAmount: 15.0,
          expectedAmount: 3315.0,
          actualAmount: 3315.0,
          differenceAmount: 0.0,
          openedAt: now.subtract(const Duration(hours: 6)),
          closedAt: now,
          accountId: 'acc-1',
          accountName: 'Caja Principal',
          openedByName: 'Lorenzo',
          closedByName: 'Lorenzo',
          notes: 'Sin novedades',
        );

        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      ShiftCard(
                        shift: openShift,
                        onTap: () {},
                        onClose: () async {},
                      ),
                      ShiftCard(shift: closedShift, onTap: () {}),
                      ShiftDetailSheet(shift: closedShift, onClose: () {}),
                    ],
                  ),
                ),
              ),
            ),
          );

          expect(find.text('Cerrar Turno'), findsOneWidget);
          expect(find.text('S/ 3,315.00'), findsWidgets);
          expect(find.text('Sin novedades'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    test(
      'TreasurySyncService invalida cachés registradas e incrementa version monotónicamente',
      () async {
        final fakeRepo = _FakeFinancialAccountsRepository();
        final hadPrevious = sl.isRegistered<FinancialAccountsRepository>();
        if (hadPrevious) {
          await sl.unregister<FinancialAccountsRepository>();
        }
        sl.registerSingleton<FinancialAccountsRepository>(fakeRepo);
        TreasurySyncService.instance.resetForTest();
        addTearDown(() async {
          TreasurySyncService.instance.resetForTest();
          if (sl.isRegistered<FinancialAccountsRepository>()) {
            await sl.unregister<FinancialAccountsRepository>();
          }
        });

        expect(TreasurySyncService.instance.version.value, 0);
        expect(fakeRepo.invalidateCalls, 0);

        TreasurySyncService.instance.notifyFinancialChange();
        expect(TreasurySyncService.instance.version.value, 1);
        expect(fakeRepo.invalidateCalls, 1);

        TreasurySyncService.instance.notifyFinancialChange();
        expect(TreasurySyncService.instance.version.value, 2);
        expect(fakeRepo.invalidateCalls, 2);
      },
    );
  });
}

class _PendingAccountsRepo extends _FakeFinancialAccountsRepository {
  final Completer<List<FinancialAccountEntity>> _completer;

  _PendingAccountsRepo(this._completer);

  @override
  Future<List<FinancialAccountEntity>> getAccounts({
    required int page,
    required int pageSize,
    bool force = false,
  }) => _completer.future;
}
