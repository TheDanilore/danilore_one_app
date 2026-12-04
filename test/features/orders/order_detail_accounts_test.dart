import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/domain/repositories/customer_credits_repository.dart';
import 'package:danilore_one_app/features/customers/domain/usecases/customer_credit_usecase.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/check_active_cash_shift_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_financial_accounts_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_details_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_profile_by_id_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/orders_auxiliary_ucs.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/process_return_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/register_credit_payment_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/save_order_changes_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/search_customers_uc.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/order_detail/order_detail_cubit.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/order_detail_components/payment_status_section.dart';

class _FakeOrdersRepo implements OrdersRepository {
  Future<Either<Failure, OrderEntity>> Function(String orderId)? onGetOrderById;
  Future<Either<Failure, List<OrderItemEntity>>> Function(String orderId)?
  onGetOrderItems;
  Future<Either<Failure, List<Map<String, dynamic>>>> Function({
    bool forceRefresh,
  })?
  onGetFinancialAccounts;
  Future<Either<Failure, Map<String, dynamic>?>> Function(String id)?
  onGetProfileById;
  Future<Either<Failure, String?>> Function()? onGetActiveCashShift;

  int getFinancialAccountsCalls = 0;
  int getActiveCashShiftCalls = 0;

  @override
  OrderEntity? getCachedOrder(String orderId) => null;

  @override
  List<OrderItemEntity>? getCachedOrderItems(String orderId) => null;

  @override
  Future<Either<Failure, OrderEntity>> getOrderById(String orderId) async {
    if (onGetOrderById != null) return onGetOrderById!(orderId);
    return Right(_sampleOrder(id: orderId));
  }

  @override
  Future<Either<Failure, List<OrderItemEntity>>> getOrderItems(
    String orderId,
  ) async {
    if (onGetOrderItems != null) return onGetOrderItems!(orderId);
    return Right([_sampleItem(orderId)]);
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getFinancialAccounts({
    bool forceRefresh = false,
  }) async {
    getFinancialAccountsCalls++;
    if (onGetFinancialAccounts != null) {
      return onGetFinancialAccounts!(forceRefresh: forceRefresh);
    }
    return const Right([]);
  }

  @override
  Future<Either<Failure, Map<String, dynamic>?>> getProfileById(
    String id,
  ) async {
    if (onGetProfileById != null) return onGetProfileById!(id);
    return const Right(null);
  }

  @override
  Future<Either<Failure, String?>> checkActiveCashShift() async {
    getActiveCashShiftCalls++;
    if (onGetActiveCashShift != null) return onGetActiveCashShift!();
    return const Right(null);
  }

  @override
  Future<Either<Failure, List<BatchAssignmentModel>>> fetchBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async => const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCustomerCreditsRepo implements CustomerCreditsRepository {
  @override
  Future<Either<Failure, CustomerCreditEntity?>> getCreditAccountByCustomer(
    String customerId,
  ) async => const Right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OrderEntity _sampleOrder({
  String id = 'ord-1',
  String? customerId = 'cust-1',
}) => OrderEntity(
  id: id,
  customerId: customerId,
  customerName: 'Danilore Cliente',
  totalAmount: 90.0,
  amountPaid: 50.0,
  status: 'COMPLETED',
  paymentStatus: 'PARTIAL',
  paymentMethod: 'CRÉDITO',
);

OrderItemEntity _sampleItem(String orderId) => OrderItemEntity(
  id: 'item-1',
  orderId: orderId,
  quantity: 1,
  unitCost: 50.0,
  appliedPrice: 90.0,
  netProfit: 40.0,
  productName: 'Thiodan',
);

void main() {
  late _FakeOrdersRepo repo;
  late _FakeCustomerCreditsRepo creditsRepo;
  late OrderDetailCubit cubit;

  OrderDetailCubit buildCubit() {
    return OrderDetailCubit(
      getOrderDetailsUc: GetOrderDetailsUc(repo),
      saveOrderChangesUc: SaveOrderChangesUc(repo),
      getFinancialAccountsUc: GetFinancialAccountsUc(repo),
      getProfileByIdUc: GetProfileByIdUc(repo),
      searchCustomersUc: SearchCustomersUc(repo),
      checkActiveCashShiftUc: CheckActiveCashShiftUc(repo),
      registerCreditPaymentUc: RegisterCreditPaymentUc(repo),
      processReturnUc: ProcessReturnUc(repo),
      getCreditAccountByCustomerUseCase: GetCreditAccountByCustomerUseCase(
        creditsRepo,
      ),
      getCachedOrderUc: GetCachedOrderUc(repo),
      getCachedOrderItemsUc: GetCachedOrderItemsUc(repo),
      fetchBatchesForVariantUc: FetchBatchesForVariantUc(repo),
    );
  }

  setUp(() {
    repo = _FakeOrdersRepo();
    creditsRepo = _FakeCustomerCreditsRepo();
    cubit = buildCubit();
  });

  tearDown(() async {
    await cubit.close();
  });

  group('OrderDetailCubit financial accounts loading', () {
    test(
      'launches accounts in parallel and does not block order details emission',
      () async {
        final accountsCompleter =
            Completer<Either<Failure, List<Map<String, dynamic>>>>();
        repo.onGetFinancialAccounts =
            ({bool forceRefresh = false}) => accountsCompleter.future;

        final fetchFuture = cubit.fetchData('ord-1');
        // Permitimos que orderDetails, profile y credit completen primero
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(repo.getFinancialAccountsCalls, equals(1));
        expect(cubit.state.isLoading, isFalse);
        expect(cubit.state.order?.id, equals('ord-1'));
        expect(cubit.state.isAccountsLoading, isTrue);

        accountsCompleter.complete(
          const Right([
            {
              'id': 'acc-caja',
              'name': 'Caja Principal',
              'type': 'CAJA',
              'balance': 500.0,
            },
            {
              'id': 'acc-bcp',
              'name': 'BCP',
              'type': 'BANCO',
              'balance': 1200.0,
            },
          ]),
        );
        await fetchFuture;

        expect(repo.getFinancialAccountsCalls, equals(1));
        expect(cubit.state.isAccountsLoading, isFalse);
        expect(cubit.state.accountsError, isNull);
        expect(cubit.state.accounts, hasLength(2));
      },
    );

    test(
      'propagates accountsError when loading fails and clears it on reloadAccounts',
      () async {
        repo.onGetFinancialAccounts =
            ({bool forceRefresh = false}) async => const Left(
              ServerFailure(message: 'Error de red cargando cuentas'),
            );

        await cubit.fetchData('ord-1');

        expect(repo.getFinancialAccountsCalls, equals(1));
        expect(cubit.state.isAccountsLoading, isFalse);
        expect(cubit.state.accounts, isEmpty);
        expect(
          cubit.state.accountsError,
          equals('Error de red cargando cuentas'),
        );

        repo.onGetFinancialAccounts =
            ({bool forceRefresh = false}) async => const Right([
              {
                'id': 'acc-1',
                'name': 'Efectivo',
                'type': 'CAJA',
                'balance': 100.0,
              },
            ]);

        await cubit.reloadAccounts();

        expect(repo.getFinancialAccountsCalls, equals(2));
        expect(cubit.state.isAccountsLoading, isFalse);
        expect(cubit.state.accountsError, isNull);
        expect(cubit.state.accounts.single['id'], equals('acc-1'));
      },
    );
  });

  group('PaymentStatusSection async account & shift hydration', () {
    testWidgets(
      'shows loading, then error retry, then auto-checks cash shift when accounts arrive asynchronously',
      (tester) async {
        repo.onGetActiveCashShift = () async => const Right('shift-abc');
        var retryPressed = 0;

        Widget buildSection({
          required List<Map<String, dynamic>> accounts,
          required bool isLoadingAccounts,
          String? accountsError,
        }) {
          return MaterialApp(
            home: Scaffold(
              body: BlocProvider<OrderDetailCubit>.value(
                value: cubit,
                child: SingleChildScrollView(
                  child: PaymentStatusSection(
                    paymentStatus: 'PARTIAL',
                    totalAmount: 90.0,
                    amountPaid: 50.0,
                    paymentMethod: 'CRÉDITO',
                    creditInfo: const {
                      'credit_limit': 1500.0,
                      'current_debt': 140.0,
                      'is_active': true,
                    },
                    orderId: 'ord-1',
                    accounts: accounts,
                    isLoadingAccounts: isLoadingAccounts,
                    accountsError: accountsError,
                    onRetryAccounts: () => retryPressed++,
                    customerId: 'cust-1',
                    pointsEarned: 0,
                    onPaymentRegistered: () {},
                    isLoyaltyEnabled: false,
                  ),
                ),
              ),
            ),
          );
        }

        // 1. Estado inicial cargando
        await tester.pumpWidget(
          buildSection(accounts: const [], isLoadingAccounts: true),
        );
        expect(find.text('Cargando cuentas disponibles...'), findsOneWidget);

        // 2. Estado de error visible con botón Reintentar
        await tester.pumpWidget(
          buildSection(
            accounts: const [],
            isLoadingAccounts: false,
            accountsError: 'Timeout conectando con cuentas',
          ),
        );
        expect(find.text('Timeout conectando con cuentas'), findsOneWidget);
        await tester.tap(find.text('Reintentar'));
        await tester.pump();
        expect(retryPressed, equals(1));

        // 3. Cuentas llegan después -> didUpdateWidget selecciona primera cuenta CAJA y verifica turno
        await tester.pumpWidget(
          buildSection(
            accounts: const [
              {
                'id': 'acc-caja',
                'name': 'Caja Tienda',
                'type': 'CAJA',
                'balance': 350.0,
              },
            ],
            isLoadingAccounts: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Caja Tienda'), findsOneWidget);
        expect(repo.getActiveCashShiftCalls, greaterThanOrEqualTo(1));
      },
    );
  });
}
