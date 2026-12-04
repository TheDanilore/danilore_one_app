import 'package:flutter_test/flutter_test.dart';
import 'package:danilore_one_app/features/orders/data/datasources/orders_cache_manager.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';

OrderEntity _order(String id, {String status = 'PENDING', double total = 100}) {
  return OrderEntity(
    id: id,
    status: status,
    totalAmount: total,
    customerName: 'Cliente $id',
  );
}

void main() {
  group('OrdersCacheManager LRU & Memory Bounds', () {
    late OrdersCacheManager cache;

    setUp(() {
      cache = OrdersCacheManager();
    });

    test(
      'evicts oldest page when exceeding maxOrdersCacheEntries (15) with true LRU',
      () {
        for (int i = 0; i < OrdersCacheManager.maxOrdersCacheEntries; i++) {
          final key = OrdersCacheManager.buildFilteredOrdersKey(
            statusFilter: 'ALL',
            paymentStatusFilter: 'ALL',
            searchQuery: 'q$i',
            limit: 15,
            offset: 0,
          );
          cache.cacheFilteredOrders(
            key,
            OrdersPageBundle(orders: [_order('o-$i')], total: 1),
          );
        }

        // Touch q0 so it becomes most-recently-used; q1 becomes oldest
        final hit0 = cache.getCachedFilteredOrders(
          statusFilter: 'ALL',
          paymentStatusFilter: 'ALL',
          searchQuery: 'q0',
          limit: 15,
          offset: 0,
        );
        expect(hit0, isNotNull);

        // Insert 16th entry -> q1 must be evicted, q0 preserved
        final extraKey = OrdersCacheManager.buildFilteredOrdersKey(
          statusFilter: 'ALL',
          paymentStatusFilter: 'ALL',
          searchQuery: 'q-extra',
          limit: 15,
          offset: 0,
        );
        cache.cacheFilteredOrders(
          extraKey,
          OrdersPageBundle(orders: [_order('o-extra')], total: 1),
        );

        expect(
          cache.getCachedFilteredOrders(
            statusFilter: 'ALL',
            paymentStatusFilter: 'ALL',
            searchQuery: 'q0',
            limit: 15,
            offset: 0,
          ),
          isNotNull,
        );
        expect(
          cache.getCachedFilteredOrders(
            statusFilter: 'ALL',
            paymentStatusFilter: 'ALL',
            searchQuery: 'q1',
            limit: 15,
            offset: 0,
          ),
          isNull,
        );
      },
    );

    test('bounds orderById and orderItems caches to 40 entries', () {
      for (int i = 0; i < 50; i++) {
        cache.cacheOrder(_order('ord-$i'));
        cache.cacheOrderItems('ord-$i', [
          OrderItemEntity(
            id: 'item-$i',
            orderId: 'ord-$i',
            quantity: 1,
            unitCost: 5,
            appliedPrice: 10,
            netProfit: 5,
          ),
        ]);
      }

      // First 10 evicted, last 40 kept
      expect(cache.getCachedOrder('ord-0'), isNull);
      expect(cache.getCachedOrder('ord-49'), isNotNull);
      expect(cache.getCachedOrderItems('ord-0'), isNull);
      expect(cache.getCachedOrderItems('ord-49'), isNotNull);
    });

    test(
      'updateOrderInCache updates pages immutably and trimToMemoryBudget shrinks caches',
      () {
        final key = OrdersCacheManager.buildFilteredOrdersKey(
          statusFilter: 'ALL',
          paymentStatusFilter: 'ALL',
          searchQuery: '',
          limit: 15,
          offset: 0,
        );
        cache.cacheFilteredOrders(
          key,
          OrdersPageBundle(
            orders: [_order('o1', status: 'PENDING')],
            total: 1,
            kpis: const OrdersKpis(totalBilled: 100, pendingCount: 1),
          ),
        );

        cache.updateOrderStatusInCache('o1', 'COMPLETED');
        final updated = cache.getCachedFilteredOrders(
          statusFilter: 'ALL',
          paymentStatusFilter: 'ALL',
          searchQuery: '',
          limit: 15,
          offset: 0,
        );
        expect(updated?.orders.first.status, 'COMPLETED');

        for (int i = 0; i < 20; i++) {
          cache.cacheOrder(_order('mem-$i'));
        }
        cache.trimToMemoryBudget();
        expect(cache.getCachedOrder('mem-0'), isNull);
        expect(cache.getCachedOrder('mem-19'), isNotNull);
      },
    );
  });
}
