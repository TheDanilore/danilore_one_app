import 'dart:collection';

import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';

/// Caché LRU acotada en memoria RAM para el Dashboard Ejecutivo.
///
/// Reemplaza los múltiples `Map` sin límite previos y evita retener memoria
/// obsoleta entre cambios de filtros o tras el cierre de sesión.
class DashboardLruCache {
  DashboardLruCache({
    this.maxEntries = 8,
    this.ttl = const Duration(minutes: 5),
  });

  static final DashboardLruCache instance = DashboardLruCache();

  final int maxEntries;
  final Duration ttl;

  final LinkedHashMap<String, _LruEntry<DashboardBundleEntity>> _bundles =
      LinkedHashMap();
  final LinkedHashMap<String, _LruEntry<DashboardSalesBundleEntity>>
  _salesBundles = LinkedHashMap();
  final LinkedHashMap<String, _LruEntry<InventoryMetricsEntity>> _inventory =
      LinkedHashMap();
  final LinkedHashMap<String, _LruEntry<List<CustomerEntity>>> _topCustomers =
      LinkedHashMap();

  DashboardBundleEntity? getBundle(String key) => _get(_bundles, key);
  void putBundle(String key, DashboardBundleEntity value) =>
      _put<DashboardBundleEntity>(_bundles, key, value);

  DashboardSalesBundleEntity? getSalesBundle(String key) =>
      _get(_salesBundles, key);
  void putSalesBundle(String key, DashboardSalesBundleEntity value) =>
      _put<DashboardSalesBundleEntity>(_salesBundles, key, value);

  InventoryMetricsEntity? getInventory(String key) => _get(_inventory, key);
  void putInventory(String key, InventoryMetricsEntity value) =>
      _put<InventoryMetricsEntity>(_inventory, key, value);

  List<CustomerEntity>? getTopCustomers(String key) => _get(_topCustomers, key);
  void putTopCustomers(String key, List<CustomerEntity> value) =>
      _put<List<CustomerEntity>>(
        _topCustomers,
        key,
        List<CustomerEntity>.unmodifiable(value),
      );

  int get bundleCount => _bundles.length;
  int get salesBundleCount => _salesBundles.length;

  /// Limpia toda la caché del Dashboard (logout, cambio de cuenta o refresh total).
  void clear() {
    _bundles.clear();
    _salesBundles.clear();
    _inventory.clear();
    _topCustomers.clear();
  }

  T? _get<T>(LinkedHashMap<String, _LruEntry<T>> map, String key) {
    final entry = map[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.cachedAt) > ttl) {
      map.remove(key);
      return null;
    }
    map
      ..remove(key)
      ..[key] = entry;
    return entry.value;
  }

  void _put<T>(LinkedHashMap<String, _LruEntry<T>> map, String key, T value) {
    map.remove(key);
    while (map.length >= maxEntries && map.isNotEmpty) {
      map.remove(map.keys.first);
    }
    map[key] = _LruEntry<T>(value: value, cachedAt: DateTime.now());
  }
}

class _LruEntry<T> {
  final T value;
  final DateTime cachedAt;

  const _LruEntry({required this.value, required this.cachedAt});
}
