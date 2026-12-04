import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/orders/data/datasources/orders_cache_manager.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_filtered_orders_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_items_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/orders_auxiliary_ucs.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/update_order_status_uc.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_cubit.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_state.dart';

class _FakeOrdersRepo implements OrdersRepository {
  final OrdersCacheManager cache = OrdersCacheManager();
  Future<Either<Failure, OrdersPageBundle>> Function(
    String statusFilter,
    String searchQuery,
    int offset,
  )?
  onGetFiltered;

  @override
  OrdersPageBundle? getCachedFilteredOrders({
    String? customerIdFilter,
    required String statusFilter,
    required String paymentStatusFilter,
    String? warehouseIdFilter,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    required String searchQuery,
    required int limit,
    required int offset,
  }) {
    return cache.getCachedFilteredOrders(
      customerIdFilter: customerIdFilter,
      statusFilter: statusFilter,
      paymentStatusFilter: paymentStatusFilter,
      warehouseIdFilter: warehouseIdFilter,
      warehouseFilter: warehouseFilter,
      startDate: startDate,
      endDate: endDate,
      searchQuery: searchQuery,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<Either<Failure, OrdersPageBundle>> getFilteredOrders({
    String? customerIdFilter,
    required String statusFilter,
    required String paymentStatusFilter,
    String? warehouseIdFilter,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    required String searchQuery,
    required int limit,
    required int offset,
    bool forceRefresh = false,
  }) async {
    if (onGetFiltered != null) {
      return onGetFiltered!(statusFilter, searchQuery, offset);
    }
    return const Right(OrdersPageBundle(orders: [], total: 0));
  }

  @override
  List<OrderItemEntity>? getCachedOrderItems(String orderId) =>
      cache.getCachedOrderItems(orderId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetActiveWarehousesUseCase implements GetActiveWarehousesUseCase {
  final bool shouldThrow;
  _FakeGetActiveWarehousesUseCase({this.shouldThrow = false});

  @override
  Future<List<WarehouseEntity>> call({bool forceRefresh = false}) async {
    if (shouldThrow) throw Exception('Network down');
    return const [
      WarehouseEntity(id: 'wh-1', name: 'Tienda Principal', isActive: true),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OrderEntity _sampleOrder(String id, {double total = 50.0}) => OrderEntity(
  id: id,
  customerName: 'Cliente $id',
  totalAmount: total,
  status: 'COMPLETED',
  paymentStatus: 'PAID',
);

void main() {
  late _FakeOrdersRepo repo;
  late OrdersCubit cubit;

  OrdersCubit buildCubit({bool warehousesThrow = false}) {
    return OrdersCubit(
      getFilteredOrdersUc: GetFilteredOrdersUc(repo),
      updateOrderStatusUc: UpdateOrderStatusUc(repo),
      getOrderItemsUc: GetOrderItemsUc(repo),
      getOrderByIdUc: GetOrderByIdUseCase(repo),
      getCachedOrderItemsUc: GetCachedOrderItemsUc(repo),
      shareOrderTicketPdfUc: ShareOrderTicketPdfUc(repo),
      getActiveWarehouses: _FakeGetActiveWarehousesUseCase(
        shouldThrow: warehousesThrow,
      ),
    );
  }

  setUp(() {
    repo = _FakeOrdersRepo();
    cubit = buildCubit();
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'SWR Frame-0 delivers cached orders and KPIs without loading shimmer',
    () async {
      final key = OrdersCacheManager.buildFilteredOrdersKey(
        statusFilter: 'ALL',
        paymentStatusFilter: 'ALL',
        searchQuery: '',
        limit: 15,
        offset: 0,
      );
      repo.cache.cacheFilteredOrders(
        key,
        OrdersPageBundle(
          orders: [_sampleOrder('o-cached', total: 120)],
          total: 80,
          kpis: const OrdersKpis(
            totalBilled: 9500.50,
            pendingCount: 7,
            pendingDebt: 320.0,
          ),
        ),
      );

      final completer = Completer<Either<Failure, OrdersPageBundle>>();
      repo.onGetFiltered = (_, _, _) => completer.future;

      final emitted = <OrdersState>[];
      final sub = cubit.stream.listen(emitted.add);
      addTearDown(sub.cancel);

      final loadFuture = cubit.loadOrders(reset: true);
      await Future<void>.delayed(Duration.zero);

      expect(emitted.any((s) => s.isLoading), isFalse);
      expect(cubit.state.orders.first.id, 'o-cached');
      expect(cubit.state.totalRecords, 80);
      expect(cubit.state.totalBilled, 9500.50);
      expect(cubit.state.globalPendingCount, 7);
      expect(cubit.state.isBackgroundLoading, isTrue);

      completer.complete(
        Right(
          OrdersPageBundle(
            orders: [_sampleOrder('o-fresh', total: 200)],
            total: 81,
            kpis: const OrdersKpis(
              totalBilled: 9700.50,
              pendingCount: 8,
              pendingDebt: 320.0,
            ),
          ),
        ),
      );
      await loadFuture;

      expect(cubit.state.isBackgroundLoading, isFalse);
      expect(cubit.state.orders.first.id, 'o-fresh');
      expect(cubit.state.totalRecords, 81);
      expect(cubit.state.totalBilled, 9700.50);
    },
  );

  test(
    'race-condition guard discards stale older response when a newer filter fires',
    () async {
      final firstCompleter = Completer<Either<Failure, OrdersPageBundle>>();
      final secondCompleter = Completer<Either<Failure, OrdersPageBundle>>();
      int callNum = 0;

      repo.onGetFiltered = (status, _, _) {
        callNum++;
        return callNum == 1 ? firstCompleter.future : secondCompleter.future;
      };

      final f1 = cubit.loadOrders(reset: true);
      cubit.setStatusFilter('PENDING');
      await Future<void>.delayed(Duration.zero);

      // Complete newer request first
      secondCompleter.complete(
        Right(
          OrdersPageBundle(orders: [_sampleOrder('new-pending')], total: 1),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      // Complete older request afterwards -> must be ignored
      firstCompleter.complete(
        Right(OrdersPageBundle(orders: [_sampleOrder('stale-all')], total: 99)),
      );
      await f1;

      expect(cubit.state.orders.single.id, 'new-pending');
      expect(cubit.state.totalRecords, 1);
    },
  );

  test(
    'init logs warehouse failure gracefully and maps warehouseIdsByName when available',
    () async {
      repo.onGetFiltered =
          (_, _, _) async =>
              const Right(OrdersPageBundle(orders: [], total: 0));
      await cubit.init();

      expect(cubit.state.availableWarehouses, ['Todos', 'Tienda Principal']);
      expect(cubit.state.warehouseIdsByName['Tienda Principal'], 'wh-1');

      final resilientCubit = buildCubit(warehousesThrow: true);
      addTearDown(resilientCubit.close);
      await resilientCubit.init();
      expect(resilientCubit.state.availableWarehouses, ['Todos']);
    },
  );
}
