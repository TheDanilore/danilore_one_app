import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/data/services/purchase_order_draft_service.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_orders_page_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_order_items_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_orders_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/register_order_payment_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_order_payment_method_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_purchase_order_status_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/po_detail_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePurchaseOrdersRepo implements PurchaseOrdersRepository {
  Future<Either<Failure, PurchaseOrdersPageEntity>> Function({
    required int page,
    required int pageSize,
    String searchText,
    String statusFilter,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy,
    bool sortAscending,
    bool forceRefresh,
  })?
  onFetchOrders;

  Either<Failure, void> nextUpdateStatusResult = const Right(null);

  @override
  Future<Either<Failure, PurchaseOrdersPageEntity>> fetchOrders({
    required int page,
    required int pageSize,
    String searchText = '',
    String statusFilter = 'Todos',
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
    bool sortAscending = false,
    bool forceRefresh = false,
  }) {
    if (onFetchOrders != null) {
      return onFetchOrders!(
        page: page,
        pageSize: pageSize,
        searchText: searchText,
        statusFilter: statusFilter,
        warehouseFilter: warehouseFilter,
        startDate: startDate,
        endDate: endDate,
        sortBy: sortBy,
        sortAscending: sortAscending,
        forceRefresh: forceRefresh,
      );
    }
    return Future.value(
      const Right(
        PurchaseOrdersPageEntity(
          orders: [],
          totalCount: 0,
          totalAmount: 0,
          pendingCount: 0,
          totalDebt: 0,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, void>> updateOrderStatus(String poId, String status) =>
      Future.value(nextUpdateStatusResult);

  Either<Failure, void> nextRegisterPaymentResult = const Right(null);
  Either<Failure, void> nextUpdatePaymentMethodResult = const Right(null);

  @override
  Future<Either<Failure, void>> registerOrderPayment({
    required String orderId,
    required String supplierId,
    required double amount,
    required String accountId,
    required String? shiftId,
  }) => Future.value(nextRegisterPaymentResult);

  @override
  Future<Either<Failure, void>> updateOrderPaymentMethod({
    required String orderId,
    required String supplierId,
    required String newMethod,
    required String oldMethod,
    required double orderAmount,
  }) => Future.value(nextUpdatePaymentMethodResult);

  @override
  Future<Either<Failure, List<PurchaseOrderItemEntity>>> fetchOrderItems(
    String poId, {
    bool forceRefresh = false,
  }) => Future.value(const Right([]));

  @override
  List<PurchaseOrderItemEntity>? getCachedOrderItems(String poId) => null;

  @override
  Future<Either<Failure, Map<String, dynamic>?>> getPurchaseOrderById(
    String poId,
  ) => Future.value(const Right(null));

  @override
  void invalidateCaches() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWarehousesUC implements GetActiveWarehousesUseCase {
  @override
  Future<List<WarehouseEntity>> call({bool forceRefresh = false}) async =>
      const [
        WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseOrderModel _samplePo(String id) => PurchaseOrderModel(
  id: id,
  createdAt: DateTime(2026, 12, 1, 9, 30),
  supplierId: 'sup-1',
  supplierName: 'AgroSur S.A.C.',
  warehouseId: 'wh-1',
  warehouseName: 'Tienda Principal',
  status: 'PENDING',
  totalAmount: 450.0,
  paymentMethod: 'CRÉDITO',
  paymentStatus: 'PENDING',
  amountPaid: 0.0,
  discountAmount: 0.0,
  taxAmount: 0.0,
  documentType: 'FACTURA',
  documentNumber: 'F001-10',
  itemCount: 3,
);

void main() {
  late _FakePurchaseOrdersRepo repo;
  late PurchaseOrdersCubit cubit;

  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _FakePurchaseOrdersRepo();
    cubit = PurchaseOrdersCubit(
      fetchPurchaseOrdersUseCase: FetchPurchaseOrdersUseCase(repo),
      updatePurchaseOrderStatusUseCase: UpdatePurchaseOrderStatusUseCase(repo),
      registerOrderPaymentUseCase: RegisterOrderPaymentUseCase(repo),
      updateOrderPaymentMethodUseCase: UpdateOrderPaymentMethodUseCase(repo),
      getActiveWarehouses: _FakeWarehousesUC(),
      getPurchaseOrderById: GetPurchaseOrderByIdUseCase(repo),
      fetchPurchaseOrderItems: FetchPurchaseOrderItemsUseCase(repo),
      draftService: PurchaseOrderDraftService(),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'preserva warehouseFilter, availableWarehouses, pageSize y KPIs globales tras updateOrderStatus y clearError',
    () async {
      repo.onFetchOrders = ({
        required int page,
        required int pageSize,
        String searchText = '',
        String statusFilter = 'Todos',
        String? warehouseFilter,
        DateTime? startDate,
        DateTime? endDate,
        String sortBy = 'created_at',
        bool sortAscending = false,
        bool forceRefresh = false,
      }) async {
        return Right(
          PurchaseOrdersPageEntity(
            orders: [_samplePo('po-1')],
            totalCount: 25,
            totalAmount: 12500.0,
            pendingCount: 7,
            totalDebt: 3200.0,
          ),
        );
      };

      await cubit.init();
      await cubit.loadOrders(warehouseFilter: 'Tienda Principal', pageSize: 20);

      // Falla actualización de estado -> debe preservar todos los filtros y KPIs
      repo.nextUpdateStatusResult = const Left(NetworkFailure());
      final failed = await cubit.updateOrderStatus('po-1', 'SENT');
      expect(failed, isFalse);
      expect(cubit.state, isA<PurchaseOrdersError>());
      final errState = cubit.state as PurchaseOrdersError;
      expect(errState.warehouseFilter, equals('Tienda Principal'));
      expect(errState.availableWarehouses, contains('Tienda Principal'));
      expect(errState.pageSize, equals(20));
      expect(errState.totalAmount, equals(12500.0));
      expect(errState.pendingCount, equals(7));
      expect(errState.totalDebt, equals(3200.0));

      // clearError -> restaura Loaded preservando filtros y KPIs
      cubit.clearError();
      expect(cubit.state, isA<PurchaseOrdersLoaded>());
      final restored = cubit.state as PurchaseOrdersLoaded;
      expect(restored.warehouseFilter, equals('Tienda Principal'));
      expect(restored.availableWarehouses, contains('Tienda Principal'));
      expect(restored.pageSize, equals(20));
      expect(restored.totalAmount, equals(12500.0));
      expect(restored.totalDebt, equals(3200.0));

      // Éxito al actualizar estado -> también preserva filtros y KPIs
      repo.nextUpdateStatusResult = const Right(null);
      final ok = await cubit.updateOrderStatus('po-1', 'SENT');
      expect(ok, isTrue);
      final afterOk = cubit.state as PurchaseOrdersLoaded;
      expect(
        (afterOk.orders.first as PurchaseOrderModel).status,
        equals('SENT'),
      );
      expect(afterOk.warehouseFilter, equals('Tienda Principal'));
      expect(afterOk.pageSize, equals(20));
      expect(afterOk.totalAmount, equals(12500.0));
    },
  );

  test('setSort envía ordenamiento al servidor', () async {
    String? capturedSortBy;
    bool? capturedSortAsc;

    repo.onFetchOrders = ({
      required int page,
      required int pageSize,
      String searchText = '',
      String statusFilter = 'Todos',
      String? warehouseFilter,
      DateTime? startDate,
      DateTime? endDate,
      String sortBy = 'created_at',
      bool sortAscending = false,
      bool forceRefresh = false,
    }) async {
      capturedSortBy = sortBy;
      capturedSortAsc = sortAscending;
      return const Right(
        PurchaseOrdersPageEntity(
          orders: [],
          totalCount: 0,
          totalAmount: 0,
          pendingCount: 0,
          totalDebt: 0,
        ),
      );
    };

    cubit.setSort('supplier', true);
    await Future<void>.delayed(Duration.zero);

    expect(capturedSortBy, equals('supplier'));
    expect(capturedSortAsc, isTrue);
    expect(cubit.state, isA<PurchaseOrdersLoaded>());
    final loaded = cubit.state as PurchaseOrdersLoaded;
    expect(loaded.sortBy, equals('supplier'));
    expect(loaded.sortAscending, isTrue);
  });

  testWidgets(
    'OrderPaymentDialog permite cambiar cuenta BANCO a DIGITAL de forma segura',
    (tester) async {
      PaymentDialogResult? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => ElevatedButton(
                    onPressed: () async {
                      submitted = await OrderPaymentDialog.show(
                        context,
                        supplierName: 'Agrevo',
                        pending: 1980.0,
                        accounts: const [
                          SupplierFinancialAccountOption(
                            id: 'acc-bcp',
                            name: 'BCP Empresas',
                            type: 'BANCO',
                            balance: 5000.0,
                          ),
                          SupplierFinancialAccountOption(
                            id: 'acc-yape',
                            name: 'Yape Negocio',
                            type: 'DIGITAL',
                            balance: 3000.0,
                          ),
                        ],
                      );
                    },
                    child: const Text('Abrir pago'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir pago'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('BCP Empresas'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Yape Negocio').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirmar Pago'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.accountId, equals('acc-yape'));
      expect(submitted!.amount, equals(1980.0));
    },
  );

  test(
    'registerOrderPayment emite PurchaseOrderActionSuccess incluso desde PurchaseOrdersInitial',
    () async {
      final emitted = <PurchaseOrdersState>[];
      final sub = cubit.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      expect(cubit.state, isA<PurchaseOrdersInitial>());

      await cubit.registerOrderPayment(
        RegisterOrderPaymentParams(
          orderId: '9a4cdfe3-0000-0000-0000-000000000000',
          supplierId: 'sup-1',
          amount: 247.50,
          accountId: 'acc-1',
          shiftId: 'shift-1',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(emitted.any((s) => s is PurchaseOrderActionLoading), isTrue);
      final success =
          emitted.whereType<PurchaseOrderActionSuccess>().singleOrNull;
      expect(success, isNotNull);
      expect(success!.orderId, equals('9a4cdfe3-0000-0000-0000-000000000000'));
      expect(success.newAmountPaid, equals(247.50));
      expect(cubit.state, isA<PurchaseOrdersInitial>());
    },
  );

  testWidgets(
    'PODetailSheet actualiza Pagado/Deuda y ejecuta onPaymentSuccess desde PurchaseOrdersInitial',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final po = PurchaseOrderModel(
        id: '9a4cdfe3-0000-0000-0000-000000000000',
        createdAt: DateTime(2026, 9, 7, 12, 18),
        supplierId: 'sup-1',
        supplierName: 'Agrevo',
        warehouseId: 'wh-1',
        warehouseName: 'Tienda Principal',
        status: 'SENT',
        totalAmount: 1980.0,
        paymentMethod: 'CRÉDITO',
        paymentStatus: 'PARTIAL',
        amountPaid: 990.0,
        discountAmount: 0.0,
        taxAmount: 0.0,
        documentType: 'NINGUNO',
        itemCount: 2,
      );

      var paymentSuccessCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<PurchaseOrdersCubit>.value(
              value: cubit,
              child: PODetailSheet(
                po: po,
                initialItems: const [],
                isDialog: true,
                loadItems: () async => const [],
                onReceive: () {},
                onUpdateStatus: (_) async => true,
                onPaymentSuccess: () => paymentSuccessCount++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('S/ 990.00'), findsNWidgets(2));

      await cubit.registerOrderPayment(
        RegisterOrderPaymentParams(
          orderId: po.id,
          supplierId: 'sup-1',
          amount: 247.50,
          accountId: 'acc-1',
          shiftId: 'shift-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(paymentSuccessCount, equals(1));
      expect(find.text('S/ 1237.50'), findsOneWidget);
      expect(find.text('S/ 742.50'), findsOneWidget);
      expect(
        find.textContaining('Registrar Pago / Abono (S/ 742.50)'),
        findsOneWidget,
      );
    },
  );
}
