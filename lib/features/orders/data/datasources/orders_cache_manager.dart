import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';

class _OrdersCacheEntry {
  final OrdersPageBundle bundle;
  final DateTime timestamp;

  _OrdersCacheEntry({required this.bundle, required this.timestamp});

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 3);
}

class _FinancialAccountsCacheEntry {
  final List<Map<String, dynamic>> accounts;
  final DateTime timestamp;

  _FinancialAccountsCacheEntry({
    required this.accounts,
    required this.timestamp,
  });

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 15);
}

class _OrderDetailCacheEntry {
  final OrderEntity order;
  final DateTime timestamp;

  _OrderDetailCacheEntry({required this.order, required this.timestamp});

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 5);
}

class _OrderItemsCacheEntry {
  final List<OrderItemEntity> items;
  final DateTime timestamp;

  _OrderItemsCacheEntry({required this.items, required this.timestamp});

  bool get isExpired =>
      DateTime.now().difference(timestamp) > const Duration(minutes: 5);
}

/// Gestor de caché L1 LRU estrictamente acotado en memoria para pedidos.
/// Política Stale-While-Revalidate (SWR) + invalidaciones quirúrgicas in-situ
/// y límites bajos para dispositivos con RAM restringida.
@lazySingleton
class OrdersCacheManager {
  static const int maxOrdersCacheEntries = 15;
  static const int maxOrderByIdEntries = 40;
  static const int maxOrderItemsEntries = 40;

  final Map<String, _OrdersCacheEntry> _ordersCache = {};
  final Map<String, _OrderDetailCacheEntry> _orderByIdCache = {};
  final Map<String, _OrderItemsCacheEntry> _orderItemsCache = {};
  _FinancialAccountsCacheEntry? _accountsCache;

  static String buildFilteredOrdersKey({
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
    final whKey = warehouseIdFilter ?? warehouseFilter ?? '';
    return '${customerIdFilter ?? ""}_${statusFilter}_${paymentStatusFilter}_${whKey}_${startDate?.millisecondsSinceEpoch ?? ""}_${endDate?.millisecondsSinceEpoch ?? ""}_${searchQuery.trim().toLowerCase()}_${limit}_$offset';
  }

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
    final key = buildFilteredOrdersKey(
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
    final cached = _ordersCache.remove(key);
    if (cached == null) return null;
    if (cached.isExpired) return null;

    // Re-insertar al final para mantener orden LRU
    _ordersCache[key] = cached;
    return cached.bundle;
  }

  void cacheFilteredOrders(String key, OrdersPageBundle bundle) {
    _ordersCache.remove(key);
    while (_ordersCache.length >= maxOrdersCacheEntries) {
      _ordersCache.remove(_ordersCache.keys.first);
    }
    _ordersCache[key] = _OrdersCacheEntry(
      bundle: bundle,
      timestamp: DateTime.now(),
    );
  }

  OrderEntity? getCachedOrder(String orderId) {
    final entry = _orderByIdCache.remove(orderId);
    if (entry == null || entry.isExpired) return null;
    _orderByIdCache[orderId] = entry;
    return entry.order;
  }

  void cacheOrder(OrderEntity order) {
    _orderByIdCache.remove(order.id);
    while (_orderByIdCache.length >= maxOrderByIdEntries) {
      _orderByIdCache.remove(_orderByIdCache.keys.first);
    }
    _orderByIdCache[order.id] = _OrderDetailCacheEntry(
      order: order,
      timestamp: DateTime.now(),
    );
  }

  List<OrderItemEntity>? getCachedOrderItems(String orderId) {
    final entry = _orderItemsCache.remove(orderId);
    if (entry == null || entry.isExpired) return null;
    _orderItemsCache[orderId] = entry;
    return entry.items;
  }

  void cacheOrderItems(String orderId, List<OrderItemEntity> items) {
    _orderItemsCache.remove(orderId);
    while (_orderItemsCache.length >= maxOrderItemsEntries) {
      _orderItemsCache.remove(_orderItemsCache.keys.first);
    }
    _orderItemsCache[orderId] = _OrderItemsCacheEntry(
      items: List.unmodifiable(items),
      timestamp: DateTime.now(),
    );
  }

  List<Map<String, dynamic>>? getCachedFinancialAccounts({
    bool forceRefresh = false,
  }) {
    if (!forceRefresh && _accountsCache != null && !_accountsCache!.isExpired) {
      return _accountsCache!.accounts;
    }
    return null;
  }

  void cacheFinancialAccounts(List<Map<String, dynamic>> accounts) {
    if (accounts.isEmpty) return;
    _accountsCache = _FinancialAccountsCacheEntry(
      accounts: List.unmodifiable(accounts),
      timestamp: DateTime.now(),
    );
  }

  /// Actualización quirúrgica in-situ: actualiza los datos de la orden en todas
  /// las páginas cacheadas y en el detalle sin mutar listas inmutables.
  void updateOrderInCache(OrderEntity updatedOrder) {
    cacheOrder(updatedOrder);
    for (final mapEntry in _ordersCache.entries.toList()) {
      final list = mapEntry.value.bundle.orders;
      final index = list.indexWhere((o) => o.id == updatedOrder.id);
      if (index != -1) {
        final nextOrders = List<OrderEntity>.from(list);
        nextOrders[index] = updatedOrder;
        _ordersCache[mapEntry.key] = _OrdersCacheEntry(
          bundle: OrdersPageBundle(
            orders: nextOrders,
            total: mapEntry.value.bundle.total,
            kpis: mapEntry.value.bundle.kpis,
          ),
          timestamp: mapEntry.value.timestamp,
        );
      }
    }
  }

  /// Actualiza únicamente el estado de la orden en caché L1 in-situ.
  void updateOrderStatusInCache(String orderId, String newStatus) {
    final cached = _orderByIdCache[orderId];
    if (cached != null) {
      cacheOrder(cached.order.copyWith(status: newStatus));
    }
    for (final mapEntry in _ordersCache.entries.toList()) {
      final list = mapEntry.value.bundle.orders;
      final index = list.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        final nextOrders = List<OrderEntity>.from(list);
        nextOrders[index] = nextOrders[index].copyWith(status: newStatus);
        _ordersCache[mapEntry.key] = _OrdersCacheEntry(
          bundle: OrdersPageBundle(
            orders: nextOrders,
            total: mapEntry.value.bundle.total,
            kpis: mapEntry.value.bundle.kpis,
          ),
          timestamp: mapEntry.value.timestamp,
        );
      }
    }
  }

  /// Desaloja los ítems cacheados de un pedido.
  void evictOrderItems(String orderId) {
    _orderItemsCache.remove(orderId);
  }

  /// Desaloja un pedido específico de todas las memorias.
  void evictOrder(String orderId) {
    _orderByIdCache.remove(orderId);
    _orderItemsCache.remove(orderId);
    for (final mapEntry in _ordersCache.entries.toList()) {
      final list = mapEntry.value.bundle.orders;
      if (list.any((o) => o.id == orderId)) {
        final nextOrders = list.where((o) => o.id != orderId).toList();
        _ordersCache[mapEntry.key] = _OrdersCacheEntry(
          bundle: OrdersPageBundle(
            orders: nextOrders,
            total: (mapEntry.value.bundle.total - 1).clamp(0, 1 << 30),
            kpis: mapEntry.value.bundle.kpis,
          ),
          timestamp: mapEntry.value.timestamp,
        );
      }
    }
  }

  /// Libera presión de memoria en dispositivos de baja RAM cuando el SO lo solicita.
  void trimToMemoryBudget() {
    while (_ordersCache.length > 3) {
      _ordersCache.remove(_ordersCache.keys.first);
    }
    while (_orderByIdCache.length > 10) {
      _orderByIdCache.remove(_orderByIdCache.keys.first);
    }
    while (_orderItemsCache.length > 10) {
      _orderItemsCache.remove(_orderItemsCache.keys.first);
    }
  }

  /// Invalida toda la caché L1 (logout o recarga forzada total).
  void clearAll() {
    _ordersCache.clear();
    _orderByIdCache.clear();
    _orderItemsCache.clear();
    _accountsCache = null;
  }
}
