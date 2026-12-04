import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/theme/app_theme.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_state.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form_sheet.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/orders/data/models/order_item_model.dart';
import 'package:danilore_one_app/features/orders/data/models/order_model.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_details_uc.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/sale_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/shift_breakdown_entity.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/cash_shift_repository.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/pos_repository.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/calc_expected_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/check_active_shift_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/close_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/get_cash_shifts_status_count_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/get_cash_shifts_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/load_initial_pos_data_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/open_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_state.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_state.dart';
import 'package:danilore_one_app/features/pos/presentation/screens/all_cash_shifts_screen.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/close_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/header/pos_shift_action_chip.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/open_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/payment_warehouse_account_card.dart';

class _FakePosRepository extends Fake implements PosRepository {
  PosInitData? cachedData;
  int trimMemoryCalls = 0;
  SaleEntity? lastProcessedSale;
  Future<Either<Failure, String>> Function(SaleEntity sale)? onProcessSale;

  @override
  PosInitData? getCachedInitialData() => cachedData;

  @override
  void trimCacheForMemoryPressure() {
    trimMemoryCalls++;
  }

  @override
  Future<Either<Failure, String>> processSale(SaleEntity sale) async {
    lastProcessedSale = sale;
    if (onProcessSale != null) {
      return onProcessSale!(sale);
    }
    return const Right('order-uuid-1');
  }

  @override
  Future<Either<Failure, List<OrderModel>>> fetchRecentOrders({
    int limit = 20,
    int offset = 0,
    String? searchQuery,
  }) async => const Right(<OrderModel>[]);

  @override
  Future<Either<Failure, ({double totalAmount, int totalCount})>>
  fetchDailySalesSummary() async =>
      const Right((totalAmount: 0.0, totalCount: 0));

  @override
  Future<Either<Failure, List<BatchAssignmentModel>>> fetchBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async => const Right(<BatchAssignmentModel>[]);

  @override
  Future<Either<Failure, ({OrderModel order, List<OrderItemModel> items})>>
  fetchOrderForReceipt(String orderId) => throw UnimplementedError();
}

class _FakeCashShiftRepository extends Fake implements CashShiftRepository {
  Completer<Either<Failure, Unit>>? closeCompleter;
  Either<Failure, Unit> closeResult = const Right(unit);
  Either<Failure, CashShiftsSummaryBundle> bundleResult = const Right((
    shifts: <CashShiftEntity>[],
    totalCount: 0,
    openCount: 0,
    closedCount: 0,
    openAccountIds: <String>{},
  ));
  int closeCalls = 0;

  @override
  Future<Either<Failure, CashShiftEntity?>> checkActiveShift(
    String accountId,
  ) async => const Right(null);

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>>
  getStaffProfiles() async => const Right(<Map<String, dynamic>>[]);

  @override
  Future<Either<Failure, CashShiftsSummaryBundle>> getShiftsSummaryBundle({
    required int limit,
    required int offset,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  }) async => bundleResult;

  @override
  Future<Either<Failure, Unit>> closeShift({
    required String shiftId,
    required double closingBalance,
    String? notes,
    bool reconcileBalance = true,
    double withdrawAmount = 0.0,
    String? withdrawToAccountId,
  }) async {
    closeCalls++;
    if (closeCompleter != null) {
      return closeCompleter!.future;
    }
    return closeResult;
  }

  @override
  void clearCachedProfile() {}
}

class _FakeOrdersRepository extends Fake implements OrdersRepository {}

class _StubFinancialAccountsCubit extends Cubit<FinancialAccountsState>
    implements FinancialAccountsCubit {
  _StubFinancialAccountsCubit(List<FinancialAccountEntity> accounts)
    : super(
        FinancialAccountsLoaded(
          accounts: accounts,
          currentPage: 0,
          totalPages: 1,
        ),
      );

  @override
  Future<void> fetchAccounts({int page = 0, bool force = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubAccountMovementsCubit extends Cubit<AccountMovementsState>
    implements AccountMovementsCubit {
  _StubAccountMovementsCubit() : super(const AccountMovementsInitial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _StubAuthCubit(AuthUserEntity user)
    : super(AuthState(authStatus: AuthStatus.authenticated, currentUser: user));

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

class _StubCashShiftsCubit extends Cubit<CashShiftsState>
    implements CashShiftsCubit {
  String? lastOpenAccountId;
  double? lastOpenAmount;
  String? lastOpenNotes;
  bool? lastOpenReconcile;
  int openShiftCalls = 0;

  double? lastCloseAmount;
  String? lastCloseNotes;
  int closeShiftCalls = 0;

  _StubCashShiftsCubit({Set<String> openAccountIds = const {}})
    : super(
        CashShiftsState(
          openAccountIds: openAccountIds,
          isLoadingProfiles: false,
        ),
      );

  @override
  Future<void> openShift(
    String accountId,
    double openingBalance, {
    String? notes,
    bool reconcileBalance = false,
  }) async {
    openShiftCalls++;
    lastOpenAccountId = accountId;
    lastOpenAmount = openingBalance;
    lastOpenNotes = notes;
    lastOpenReconcile = reconcileBalance;
    emit(state.copyWith(isLoading: true, errorMessage: ''));
    emit(state.copyWith(isLoading: false, errorMessage: ''));
  }

  @override
  Future<void> closeShift(
    String shiftId,
    double closingBalance, {
    String? notes,
    bool reconcileBalance = true,
    double withdrawAmount = 0.0,
    String? withdrawToAccountId,
  }) async {
    closeShiftCalls++;
    lastCloseAmount = closingBalance;
    lastCloseNotes = notes;
    emit(state.copyWith(isLoading: true, errorMessage: ''));
    emit(state.copyWith(isLoading: false, errorMessage: ''));
  }

  @override
  Future<void> fetchShifts({
    int page = 0,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileFilter,
    bool forceRefresh = false,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PosCubit audit fixes', () {
    late _FakePosRepository posRepo;
    late _FakeCashShiftRepository shiftRepo;
    late _FakeOrdersRepository ordersRepo;

    setUp(() {
      posRepo = _FakePosRepository();
      shiftRepo = _FakeCashShiftRepository();
      ordersRepo = _FakeOrdersRepository();
      posRepo.cachedData = PosInitData(
        warehouses: const [
          WarehouseModel(id: 'wh-1', name: 'Tienda Principal'),
        ],
        accounts: const [
          {
            'id': 'acc-caja',
            'name': 'Caja Principal',
            'type': 'CAJA',
            'balance': 35.5,
            'currency_code': 'PEN',
            'warehouse_id': 'wh-1',
          },
          {
            'id': 'acc-yape',
            'name': 'Yape',
            'type': 'DIGITAL',
            'balance': 2961.0,
            'currency_code': 'PEN',
            'warehouse_id': null,
          },
        ],
      );
    });

    PosCubit createCubit() => PosCubit(
      loadInitialPosData: LoadInitialPosDataUseCase(posRepo),
      getOrderDetails: GetOrderDetailsUc(ordersRepo),
      posRepository: posRepo,
      checkActiveShiftUc: CheckActiveShiftUc(shiftRepo),
    );

    test(
      'setSelectedAccountId resolves CAJA to EFECTIVO and DIGITAL to account name',
      () async {
        final cubit = createCubit();
        await Future<void>.delayed(Duration.zero);

        cubit.setSelectedAccountId('acc-yape');
        expect(cubit.state.paymentMethod, 'Yape');
        expect(cubit.state.selectedAccountId, 'acc-yape');

        cubit.setSelectedAccountId('acc-caja');
        expect(cubit.state.paymentMethod, 'EFECTIVO');
        expect(cubit.state.selectedAccountId, 'acc-caja');

        await cubit.close();
      },
    );

    test(
      'updateAccountBalanceLocal updates balance and ignores zero delta',
      () async {
        final cubit = createCubit();
        await Future<void>.delayed(Duration.zero);

        final emissions = <double>[];
        final sub = cubit.stream.listen((s) {
          final acc = s.accounts.firstWhere((a) => a['id'] == 'acc-yape');
          emissions.add((acc['balance'] as num).toDouble());
        });

        cubit.updateAccountBalanceLocal(accountId: 'acc-yape', deltaAmount: 0);
        await Future<void>.delayed(Duration.zero);
        expect(emissions, isEmpty);

        cubit.updateAccountBalanceLocal(
          accountId: 'acc-yape',
          deltaAmount: 120.5,
        );
        await Future<void>.delayed(Duration.zero);
        expect(emissions, [3081.5]);

        await sub.cancel();
        await cubit.close();
      },
    );

    test('trimMemoryCache delegates to PosRepository', () async {
      final cubit = createCubit();
      expect(posRepo.trimMemoryCalls, 0);

      cubit.trimMemoryCache();
      expect(posRepo.trimMemoryCalls, 1);

      await cubit.close();
    });

    test(
      'processSale generates RFC-4122 UUID v4 idempotencyKey and guards closed cubit',
      () async {
        final completer = Completer<Either<Failure, String>>();
        posRepo.onProcessSale = (_) => completer.future;

        final cubit = createCubit();
        const cartState = CartState(
          items: {
            'item-1': CartItemEntity(
              cartKey: 'item-1',
              productId: 'prod-1',
              variantId: 'var-1',
              productName: 'Fertilizante',
              unitPrice: 25.0,
              unitCost: 15.0,
              quantity: 2,
              availableStock: 10,
              usesBatches: false,
            ),
          },
        );

        final future = cubit.processSale(
          cartState: cartState,
          pointsToSolesRatio: 0.01,
          earningRate: 0.03,
          customClientName: null,
          accountId: 'acc-caja',
          activeShift: null,
          isDraft: true,
        );

        await Future<void>.delayed(Duration.zero);
        expect(posRepo.lastProcessedSale, isNotNull);
        final key = posRepo.lastProcessedSale!.idempotencyKey;
        expect(
          key,
          matches(
            RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
            ),
          ),
        );

        // Close cubit before async repository returns -> must not throw StateError
        await cubit.close();
        completer.complete(const Right('order-123'));
        await expectLater(future, completes);
      },
    );
  });

  group('POS UI/UX widgets audit fixes', () {
    testWidgets(
      'MovementFormSheet hides Transfer option when allowTransfer is false',
      (tester) async {
        final accounts = [
          FinancialAccountEntity(
            id: 'acc-caja',
            name: 'Caja Principal',
            type: 'CAJA',
            balance: 100.0,
            isActive: true,
            createdAt: DateTime(2026, 1, 1),
          ),
          FinancialAccountEntity(
            id: 'acc-bcp',
            name: 'BCP',
            type: 'BANCO',
            balance: 500.0,
            isActive: true,
            createdAt: DateTime(2026, 1, 1),
          ),
        ];

        Widget buildUnderTest({required bool allowTransfer, String? initial}) {
          return MaterialApp(
            home: Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<FinancialAccountsCubit>.value(
                    value: _StubFinancialAccountsCubit(accounts),
                  ),
                  BlocProvider<AccountMovementsCubit>.value(
                    value: _StubAccountMovementsCubit(),
                  ),
                  BlocProvider<CashShiftsCubit>.value(
                    value: _StubCashShiftsCubit(openAccountIds: {'acc-caja'}),
                  ),
                ],
                child: MovementFormSheet(
                  allowTransfer: allowTransfer,
                  initialType: initial,
                  preselectedAccountId: 'acc-caja',
                ),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildUnderTest(allowTransfer: false, initial: 'TRANSFER'),
        );
        await tester.pump();
        expect(find.text('Ingreso'), findsOneWidget);
        expect(find.text('Egreso'), findsOneWidget);
        expect(find.text('Transfer.'), findsNothing);

        await tester.pumpWidget(buildUnderTest(allowTransfer: true));
        await tester.pump();
        expect(find.text('Transfer.'), findsOneWidget);
      },
    );

    testWidgets(
      'PaymentWarehouseAccountCard shows clean 2-decimal balance without Caja name truncation',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                child: PaymentWarehouseAccountCard(
                  paymentMethod: 'EFECTIVO',
                  warehouseList: const [
                    WarehouseModel(id: 'wh-1', name: 'Tienda Principal'),
                  ],
                  selectedWarehouseId: 'wh-1',
                  accountsList: const [
                    {
                      'id': 'acc-caja',
                      'name': 'Caja Principal',
                      'type': 'CAJA',
                      'balance': 35.5,
                      'currency_code': 'PEN',
                      'warehouse_id': 'wh-1',
                    },
                    {
                      'id': 'acc-yape',
                      'name': 'Yape',
                      'type': 'DIGITAL',
                      'balance': 2961,
                      'currency_code': 'PEN',
                    },
                  ],
                  selectedAccountId: 'acc-caja',
                  activeShift: null,
                  isCredito: false,
                  onWarehouseChanged: (_) {},
                  onAccountChanged: (_) {},
                  onCreditoToggle: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Caja Principal'), findsOneWidget);
        expect(find.text('S/ 35.50'), findsOneWidget);
        expect(find.text('S/ 2,961.00'), findsOneWidget);
        expect(find.textContaining('Efectivo · Caja Pri'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Tooltip &&
                w.message == 'Efectivo · Caja Principal • S/ 35.50',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'PaymentWarehouseAccountCard oculta saldos bancarios cuando showBalances es false (rol Cajero)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 360,
                child: PaymentWarehouseAccountCard(
                  paymentMethod: 'EFECTIVO',
                  warehouseList: const [
                    WarehouseModel(id: 'wh-1', name: 'Tienda Principal'),
                  ],
                  selectedWarehouseId: 'wh-1',
                  accountsList: const [
                    {
                      'id': 'acc-caja',
                      'name': 'Caja Principal',
                      'type': 'CAJA',
                      'balance': 3195.20,
                      'currency_code': 'PEN',
                      'warehouse_id': 'wh-1',
                    },
                    {
                      'id': 'acc-yape',
                      'name': 'Yape',
                      'type': 'DIGITAL',
                      'balance': 2961.40,
                      'currency_code': 'PEN',
                    },
                  ],
                  selectedAccountId: 'acc-caja',
                  activeShift: null,
                  isCredito: false,
                  showBalances: false,
                  onWarehouseChanged: (_) {},
                  onAccountChanged: (_) {},
                  onCreditoToggle: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Caja Principal'), findsOneWidget);
        expect(find.text('Caja'), findsOneWidget);
        expect(find.text('Billetera'), findsOneWidget);
        expect(find.text('S/ 3,195.20'), findsNothing);
        expect(find.text('S/ 2,961.40'), findsNothing);
      },
    );

    testWidgets(
      'CloseShiftSheet muestra cuadre real sin falso sobrante, botón fijo y vista previa de retiro',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-1',
          status: CashShiftStatus.open,
          openingAmount: 0.0,
          openedAt: DateTime(2026, 12, 1, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedByName: 'Lorenzo',
        );
        const breakdown = ShiftBreakdownEntity(
          shiftId: 'sh-1',
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          accountBalance: 3195.20,
          currencyCode: 'PEN',
          openingAmount: 0.0,
          totalIncomes: 0.0,
          totalExpenses: 330.0,
          expectedClosing: -330.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: -330.0,
                            breakdown: breakdown,
                            destinationAccounts: const [
                              {
                                'id': 'acc-bcp',
                                'name': 'BCP',
                                'type': 'BANCO',
                                'balance': 500.0,
                                'currency_code': 'PEN',
                              },
                            ],
                          );
                        },
                        child: const Text('OpenCloseSheet'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('OpenCloseSheet'));
        await tester.pumpAndSettle();

        expect(find.text('Cerrar turno de caja'), findsOneWidget);
        expect(find.text('Saldo previo en caja'), findsOneWidget);
        expect(find.text('S/ 3,525.20'), findsOneWidget);
        expect(find.text('Apertura registrada: S/ 0.00'), findsOneWidget);
        expect(find.text('+ S/ 0.00'), findsOneWidget);
        expect(find.text('- S/ 330.00'), findsOneWidget);
        expect(find.text('Efectivo esperado en caja'), findsOneWidget);
        expect(find.text('S/ 3,195.20'), findsOneWidget);
        // Botón siempre visible en footer fijo
        expect(find.text('Cerrar turno'), findsOneWidget);

        // Usar atajo esperado -> cuadre exacto (sin falso sobrante de +3,525.20)
        await tester.tap(find.text('Usar esperado (S/ 3,195.20)'));
        await tester.pump();
        expect(find.text('Cuadre exacto (S/ 0.00)'), findsOneWidget);
        expect(find.textContaining('(Sobrante)'), findsNothing);

        // Activar retiro al cierre
        await tester.tap(find.text('Retirar / Depositar al cierre'));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        expect(textFields, findsNWidgets(3));
        await tester.enterText(textFields.at(1), '3000.00');
        await tester.pump();

        expect(
          find.text(
            'Quedará en Caja Principal para el próximo turno: S/ 195.20',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CloseShiftSheet en modo Cajero oculta saldos globales, atajo y retiro al cierre',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-2',
          status: CashShiftStatus.open,
          openingAmount: 100.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedByName: 'Cajero prueba',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: 100.0,
                            canViewTreasury: false,
                            canWithdraw: false,
                            destinationAccounts: const [
                              {
                                'id': 'acc-bcp',
                                'name': 'BCP',
                                'type': 'BANCO',
                                'balance': 500.0,
                                'currency_code': 'PEN',
                              },
                            ],
                          );
                        },
                        child: const Text('OpenCashierCloseSheet'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('OpenCashierCloseSheet'));
        await tester.pumpAndSettle();

        expect(find.text('Cerrar turno de caja'), findsOneWidget);
        expect(find.text('Monto inicial'), findsOneWidget);
        expect(find.text('S/ 100.00'), findsOneWidget);
        expect(find.text('Retirar / Depositar al cierre'), findsNothing);
        expect(find.textContaining('Usar esperado'), findsNothing);
        expect(find.text('Cerrar turno'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'OpenShiftSheet prellena saldo actual y muestra switch de ajuste si el conteo difiere',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          OpenShiftSheet.show(
                            ctx,
                            accounts: const [
                              {
                                'id': 'acc-caja',
                                'name': 'Caja Principal',
                                'type': 'CAJA',
                                'balance': 3195.20,
                                'currency_code': 'PEN',
                              },
                            ],
                          );
                        },
                        child: const Text('LaunchOpenSheet'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchOpenSheet'));
        await tester.pumpAndSettle();

        expect(find.text('Último cierre en caja'), findsOneWidget);
        // Monto aparece exactamente una vez (sin tarjeta duplicada)
        expect(find.text('S/ 3,195.20'), findsOneWidget);
        expect(find.text('Coincide con el último cierre'), findsOneWidget);
        expect(find.byType(Switch), findsNothing);
        expect(
          find.text('Ajustar saldo contable de la caja a este conteo físico'),
          findsNothing,
        );

        await tester.enterText(find.byType(TextFormField).first, '3195');
        await tester.pump();

        expect(find.text('Faltante en apertura (-S/ 0.20)'), findsOneWidget);
        expect(
          find.textContaining(
            'iniciarán en S/ 3,195.00 con un ajuste auditado',
          ),
          findsOneWidget,
        );
        expect(find.text('Motivo de la diferencia *'), findsOneWidget);
        expect(find.text('Abrir turno y ajustar'), findsOneWidget);

        // Intentar abrir sin motivo -> bloquea también al Admin
        await tester.tap(find.text('Abrir turno y ajustar'));
        await tester.pump();
        expect(
          find.text('Indica el motivo de la diferencia al abrir caja'),
          findsOneWidget,
        );
        expect(shiftsCubit.openShiftCalls, 0);

        // Con motivo -> envía el monto digitado y reconcileBalance: true
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Faltaban 20 centimos',
        );
        await tester.pump();
        await tester.tap(find.text('Abrir turno y ajustar'));
        await tester.pumpAndSettle();

        expect(shiftsCubit.openShiftCalls, 1);
        expect(shiftsCubit.lastOpenAmount, 3195.0);
        expect(shiftsCubit.lastOpenReconcile, isTrue);
        expect(shiftsCubit.lastOpenNotes, 'Faltaban 20 centimos');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'OpenShiftSheet en modo Cajero inicia vacío, permite Confirmar y exige motivo + auto-ajusta si difiere',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          OpenShiftSheet.show(
                            ctx,
                            canAdjustBalance: false,
                            showAccountBalance: true,
                            accounts: const [
                              {
                                'id': 'acc-caja',
                                'name': 'Caja Principal',
                                'type': 'CAJA',
                                'balance': 3195.20,
                                'currency_code': 'PEN',
                              },
                            ],
                          );
                        },
                        child: const Text('LaunchCashierOpenSheet'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchCashierOpenSheet'));
        await tester.pumpAndSettle();

        expect(find.text('Último cierre en caja'), findsOneWidget);
        expect(find.text('S/ 3,195.20'), findsOneWidget);
        expect(find.text('Confirmar (S/ 3,195.20)'), findsOneWidget);
        expect(find.byType(Switch), findsNothing);

        // Tocar Confirmar llena el monto exacto dejado en caja sin alertas
        await tester.tap(find.text('Confirmar (S/ 3,195.20)'));
        await tester.pump();
        expect(find.text('3195.20'), findsOneWidget);
        expect(find.text('Coincide con el último cierre'), findsOneWidget);

        // Si el cajero ingresa un monto distinto, exige motivo y reconcilia automáticamente
        await tester.enterText(find.byType(TextFormField).first, '200.00');
        await tester.pump();

        expect(
          find.text('Faltante en apertura (-S/ 2,995.20)'),
          findsOneWidget,
        );
        expect(find.text('Motivo de la diferencia *'), findsOneWidget);

        await tester.tap(find.text('Abrir turno y ajustar'));
        await tester.pump();
        expect(
          find.text('Indica el motivo de la diferencia al abrir caja'),
          findsOneWidget,
        );
        expect(shiftsCubit.openShiftCalls, 0);

        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Solo quedaron 200 de sencillo',
        );
        await tester.pump();
        await tester.tap(find.text('Abrir turno y ajustar'));
        await tester.pumpAndSettle();

        expect(shiftsCubit.openShiftCalls, 1);
        expect(shiftsCubit.lastOpenAmount, 200.0);
        expect(shiftsCubit.lastOpenReconcile, isTrue);
        expect(shiftsCubit.lastOpenNotes, 'Solo quedaron 200 de sencillo');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CloseShiftSheet muestra confirmación preventiva si el cajero intenta cerrar en S/ 0.00 con fondo inicial',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-zero',
          status: CashShiftStatus.open,
          openingAmount: 200.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedByName: 'Cajero prueba',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: 200.0,
                            canViewTreasury: false,
                            canWithdraw: false,
                          );
                        },
                        child: const Text('LaunchZeroGuard'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchZeroGuard'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, '0.00');
        await tester.tap(find.text('Cerrar turno'));
        await tester.pumpAndSettle();

        expect(find.text('Cerrar caja en S/ 0.00'), findsOneWidget);
        expect(find.text('Sí, cerrar en S/ 0.00'), findsOneWidget);
        expect(find.text('Revisar monto'), findsOneWidget);

        await tester.tap(find.text('Revisar monto'));
        await tester.pumpAndSettle();
        expect(find.text('Cerrar turno de caja'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CloseShiftSheet (Admin) exige motivo obligatorio cuando hay faltante o sobrante y permite cerrar al justificar',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-admin-diff',
          status: CashShiftStatus.open,
          openingAmount: 3195.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedByName: 'Lorenzo Daniel',
        );
        const breakdown = ShiftBreakdownEntity(
          shiftId: 'sh-admin-diff',
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          accountBalance: 3195.0,
          currencyCode: 'PEN',
          openingAmount: 3195.0,
          totalIncomes: 0.0,
          totalExpenses: 0.0,
          expectedClosing: 3195.0,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: 3195.0,
                            breakdown: breakdown,
                            canViewTreasury: true,
                            canWithdraw: true,
                          );
                        },
                        child: const Text('LaunchAdminDiffClose'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchAdminDiffClose'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, '3194');
        await tester.pump();

        expect(find.text('- S/ 1.00 (Faltante)'), findsOneWidget);
        expect(find.text('Motivo de la diferencia *'), findsOneWidget);
        expect(find.text('Cerrar turno y ajustar'), findsOneWidget);

        await tester.tap(find.text('Cerrar turno y ajustar'));
        await tester.pump();
        expect(
          find.text('Indica el motivo del faltante o sobrante al cerrar caja'),
          findsOneWidget,
        );
        expect(shiftsCubit.closeShiftCalls, 0);

        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Pago de pasaje',
        );
        await tester.pump();
        await tester.tap(find.text('Cerrar turno y ajustar'));
        await tester.pumpAndSettle();

        expect(shiftsCubit.closeShiftCalls, 1);
        expect(shiftsCubit.lastCloseAmount, 3194.0);
        expect(shiftsCubit.lastCloseNotes, 'Pago de pasaje');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CloseShiftSheet (Cajero) en arqueo ciego permite cerrar sin exigir motivo aunque el monto difiera',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-cashier-blind',
          status: CashShiftStatus.open,
          openingAmount: 100.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedByName: 'Cajero prueba',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: 100.0,
                            canViewTreasury: false,
                            canWithdraw: false,
                          );
                        },
                        child: const Text('LaunchCashierBlindClose'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchCashierBlindClose'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, '95.00');
        await tester.pump();

        expect(find.text('Motivo de la diferencia *'), findsNothing);
        expect(find.text('Observaciones (opcional)'), findsOneWidget);
        expect(find.textContaining('(Faltante)'), findsNothing);

        await tester.tap(find.text('Cerrar turno'));
        await tester.pumpAndSettle();

        expect(shiftsCubit.closeShiftCalls, 1);
        expect(shiftsCubit.lastCloseAmount, 95.0);
        expect(shiftsCubit.lastCloseNotes, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PosShiftActionChip permite a Cajero de la misma sucursal cerrar turno abierto por otro usuario y bloquea otra sucursal',
      (tester) async {
        final shift = CashShiftEntity(
          id: 'sh-10',
          status: CashShiftStatus.open,
          openingAmount: 0.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          accountWarehouseId: 'wh-1',
          openedById: 'user-lorenzo',
          openedByName: 'Lorenzo Daniel',
        );
        final posState = PosState(
          activeShift: shift,
          selectedWarehouseId: 'wh-1',
          accounts: const [
            {
              'id': 'acc-caja',
              'name': 'Caja Principal',
              'type': 'CAJA',
              'balance': 3195.20,
              'currency_code': 'PEN',
              'warehouse_id': 'wh-1',
            },
          ],
        );

        const sameWarehouseCashier = AuthUserEntity(
          id: 'user-cajero',
          authUserId: 'auth-cajero',
          email: 'cajero@test.com',
          role: 'cashier',
          fullName: 'Cajero prueba',
          phone: '',
          documentType: 'DNI',
          documentNumber: '',
          isActive: true,
          warehouseId: 'wh-1',
          permissions: {
            AppPermissions.posView,
            AppPermissions.posSale,
            AppPermissions.posCashShiftOpen,
            AppPermissions.posCashShiftClose,
          },
        );

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final sameWhAuth = _StubAuthCubit(sameWarehouseCashier);
        addTearDown(sameWhAuth.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthCubit>.value(value: sameWhAuth),
                BlocProvider<CashShiftsCubit>.value(value: shiftsCubit),
              ],
              child: Scaffold(
                body: PosShiftActionChip(posState: posState, isShiftOpen: true),
              ),
            ),
          ),
        );

        expect(find.text('Turno Abierto (Lorenzo)'), findsOneWidget);
        final sameWhInkWell = tester.widget<InkWell>(find.byType(InkWell));
        expect(sameWhInkWell.onTap, isNotNull);
        final sameWhTooltip = tester.widget<Tooltip>(find.byType(Tooltip));
        expect(sameWhTooltip.message, contains('Abierto por: Lorenzo Daniel'));

        // Cajero de otra sucursal (wh-2) con posState de wh-2 -> bloqueado
        final otherBranchCashier = sameWarehouseCashier.copyWith(
          warehouseId: 'wh-2',
        );
        final otherWhAuth = _StubAuthCubit(otherBranchCashier);
        addTearDown(otherWhAuth.close);
        final otherBranchPosState = posState.copyWith(
          selectedWarehouseId: 'wh-2',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AuthCubit>.value(value: otherWhAuth),
                BlocProvider<CashShiftsCubit>.value(value: shiftsCubit),
              ],
              child: Scaffold(
                body: PosShiftActionChip(
                  posState: otherBranchPosState,
                  isShiftOpen: true,
                ),
              ),
            ),
          ),
        );

        final otherWhInkWell = tester.widget<InkWell>(find.byType(InkWell));
        expect(otherWhInkWell.onTap, isNull);
      },
    );

    testWidgets(
      'CloseShiftSheet muestra quien abrió el turno cuando cierra otro cajero',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final shiftsCubit = _StubCashShiftsCubit();
        addTearDown(shiftsCubit.close);

        final shift = CashShiftEntity(
          id: 'sh-3',
          status: CashShiftStatus.open,
          openingAmount: 100.0,
          openedAt: DateTime(2026, 12, 2, 9, 0),
          accountId: 'acc-caja',
          accountName: 'Caja Principal',
          openedById: 'user-lorenzo',
          openedByName: 'Lorenzo Daniel',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<CashShiftsCubit>.value(
              value: shiftsCubit,
              child: Scaffold(
                body: Builder(
                  builder:
                      (ctx) => ElevatedButton(
                        onPressed: () {
                          CloseShiftSheet.show(
                            ctx,
                            shift: shift,
                            expectedAmount: 100.0,
                            canViewTreasury: false,
                            canWithdraw: false,
                          );
                        },
                        child: const Text('LaunchHandoverClose'),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('LaunchHandoverClose'));
        await tester.pumpAndSettle();

        expect(find.text('Abierto por'), findsOneWidget);
        expect(find.text('Lorenzo Daniel'), findsOneWidget);
        expect(find.text('Cerrar turno'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MovementFormSheet en modo Cajero fija Caja Principal y oculta Yape, BCP y saldos',
      (tester) async {
        final accounts = [
          FinancialAccountEntity(
            id: 'acc-caja',
            name: 'Caja Principal',
            type: 'CAJA',
            balance: 3195.20,
            isActive: true,
            createdAt: DateTime(2026, 1, 1),
          ),
          FinancialAccountEntity(
            id: 'acc-yape',
            name: 'Yape',
            type: 'DIGITAL',
            balance: 2961.40,
            isActive: true,
            createdAt: DateTime(2026, 1, 1),
          ),
          FinancialAccountEntity(
            id: 'acc-bcp',
            name: 'BCP',
            type: 'BANCO',
            balance: 500.0,
            isActive: true,
            createdAt: DateTime(2026, 1, 1),
          ),
        ];

        Widget buildForm({
          required bool showBalances,
          required bool onlyCashAccounts,
          String? lockedAccountId,
        }) {
          return MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<FinancialAccountsCubit>.value(
                    value: _StubFinancialAccountsCubit(accounts),
                  ),
                  BlocProvider<AccountMovementsCubit>.value(
                    value: _StubAccountMovementsCubit(),
                  ),
                  BlocProvider<CashShiftsCubit>.value(
                    value: _StubCashShiftsCubit(openAccountIds: {'acc-caja'}),
                  ),
                ],
                child: MovementFormSheet(
                  allowTransfer: false,
                  preselectedAccountId: 'acc-caja',
                  showBalances: showBalances,
                  onlyCashAccounts: onlyCashAccounts,
                  lockedAccountId: lockedAccountId,
                  refreshMovementsAfterSave: false,
                ),
              ),
            ),
          );
        }

        // Modo cajero: caja bloqueada, sin cuentas digitales/banco y sin saldos
        await tester.pumpWidget(
          buildForm(
            showBalances: false,
            onlyCashAccounts: true,
            lockedAccountId: 'acc-caja',
          ),
        );
        await tester.pump();

        expect(find.text('Caja Física *'), findsOneWidget);
        expect(find.text('Caja Principal'), findsOneWidget);
        expect(find.text('Caja POS'), findsOneWidget);
        expect(find.text('Yape'), findsNothing);
        expect(find.text('BCP'), findsNothing);
        expect(find.textContaining('3,195.20'), findsNothing);
        expect(find.textContaining('2,961.40'), findsNothing);

        // Modo admin: selector desplegable con todas las cuentas y saldos
        await tester.pumpWidget(
          buildForm(
            showBalances: true,
            onlyCashAccounts: false,
            lockedAccountId: null,
          ),
        );
        await tester.pump();

        expect(find.text('Cuenta Financiera *'), findsOneWidget);
        expect(find.textContaining('3,195.20'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('CashShiftsCubit singleton lifecycle & closeShift resilience', () {
    CashShiftsCubit createRealCashShiftsCubit(_FakeCashShiftRepository repo) {
      return CashShiftsCubit(
        getCashShifts: GetCashShiftsUseCase(repo),
        getCounts: GetCashShiftsStatusCountUseCase(repo),
        openShift: OpenCashShiftUseCase(repo),
        closeShift: CloseCashShiftUseCase(repo),
        calcExpected: CalcExpectedCashShiftUseCase(repo),
        repository: repo,
      );
    }

    test(
      'closeShift emits isLoading=false cleanly even if fetchShifts fails afterwards and guards closed cubit',
      () async {
        final repo =
            _FakeCashShiftRepository()
              ..closeResult = const Right(unit)
              ..bundleResult = left(
                const ServerFailure(message: 'Error temporal de refresco'),
              );
        final cubit = createRealCashShiftsCubit(repo);

        final loadingTransitions = <({bool isLoading, String error})>[];
        final sub = cubit.stream.listen((s) {
          loadingTransitions.add((
            isLoading: s.isLoading,
            error: s.errorMessage,
          ));
        });

        await cubit.closeShift('sh-1', 3195.20);
        await Future<void>.delayed(Duration.zero);

        expect(repo.closeCalls, 1);
        // Primero completa el cierre con isLoading: false y sin error,
        // antes del fallo posterior del fetchShifts() en segundo plano.
        expect(loadingTransitions.take(2).toList(), [
          (isLoading: true, error: ''),
          (isLoading: false, error: ''),
        ]);

        await sub.cancel();

        // Si el cubit se cierra antes que responda closeShift, no lanza StateError
        final slowRepo =
            _FakeCashShiftRepository()
              ..closeCompleter = Completer<Either<Failure, Unit>>();
        final slowCubit = createRealCashShiftsCubit(slowRepo);
        final pending = slowCubit.closeShift('sh-2', 100.0);
        await slowCubit.close();
        slowRepo.closeCompleter!.complete(const Right(unit));
        await expectLater(pending, completes);
        await cubit.close();
      },
    );

    testWidgets(
      'AllCashShiftsScreen no cierra el singleton CashShiftsCubit al desmontarse',
      (tester) async {
        final repo = _FakeCashShiftRepository();
        final singletonCubit = createRealCashShiftsCubit(repo);
        if (sl.isRegistered<CashShiftsCubit>()) {
          await sl.unregister<CashShiftsCubit>();
        }
        sl.registerSingleton<CashShiftsCubit>(singletonCubit);
        addTearDown(() async {
          if (sl.isRegistered<CashShiftsCubit>()) {
            await sl.unregister<CashShiftsCubit>();
          }
          if (!singletonCubit.isClosed) {
            await singletonCubit.close();
          }
        });

        final authCubit = _StubAuthCubit(
          const AuthUserEntity(
            id: 'user-cajero',
            authUserId: 'auth-cajero',
            email: 'cajero@test.com',
            role: 'cashier',
            fullName: 'Cajero prueba',
            phone: '',
            documentType: 'DNI',
            documentNumber: '',
            isActive: true,
            permissions: {
              AppPermissions.posView,
              AppPermissions.posCashShiftClose,
            },
          ),
        );
        addTearDown(authCubit.close);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: BlocProvider<AuthCubit>.value(
              value: authCubit,
              child: const AllCashShiftsScreen(isEmbedded: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Desmontar la pantalla (simula logout o salir de la vista)
        await tester.pumpWidget(const MaterialApp(home: Scaffold()));
        await tester.pumpAndSettle();

        expect(singletonCubit.isClosed, isFalse);

        // Debe seguir permitiendo emitir estados (cerrar turno) sin Bad state
        await singletonCubit.closeShift('sh-1', 500.0);
        expect(repo.closeCalls, 1);
      },
    );
  });
}
