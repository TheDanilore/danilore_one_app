import 'dart:collection';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';

class InventoryStockPageCache {
  final List<InventoryStockItem> stockItems;
  final int totalCount;
  final int totalPages;
  final DateTime cachedAt;

  const InventoryStockPageCache({
    required this.stockItems,
    required this.totalCount,
    required this.totalPages,
    required this.cachedAt,
  });
}

class InventoryBatchPageCache {
  final List<InventoryBatchItem> batchItems;
  final int totalCount;
  final int totalPages;
  final DateTime cachedAt;

  const InventoryBatchPageCache({
    required this.batchItems,
    required this.totalCount,
    required this.totalPages,
    required this.cachedAt,
  });
}

class _TypedStockMetricsCache {
  final InventoryStockMetrics metrics;
  final DateTime cachedAt;

  const _TypedStockMetricsCache({
    required this.metrics,
    required this.cachedAt,
  });
}

class _TypedBatchMetricsCache {
  final InventoryBatchMetrics metrics;
  final DateTime cachedAt;

  const _TypedBatchMetricsCache({
    required this.metrics,
    required this.cachedAt,
  });
}

class InventoryLruCache {
  InventoryLruCache._();
  static final InventoryLruCache instance = InventoryLruCache._();

  static const int defaultPageSize = 15;
  static const int maxPages = 12;
  static const Duration pageTtl = Duration(minutes: 3);
  static const Duration metricsTtl = Duration(minutes: 3);

  final LinkedHashMap<String, InventoryStockPageCache> _stockPages =
      LinkedHashMap();
  final LinkedHashMap<String, InventoryBatchPageCache> _batchPages =
      LinkedHashMap();
  final LinkedHashMap<String, _TypedStockMetricsCache> _stockMetrics =
      LinkedHashMap();
  final LinkedHashMap<String, _TypedBatchMetricsCache> _batchMetrics =
      LinkedHashMap();

  List<WarehouseEntity>? _warehouses;
  DateTime? _warehousesCachedAt;

  List<String>? _categories;
  DateTime? _categoriesCachedAt;

  static String buildStockKey({
    String search = '',
    String categoryName = 'Todos',
    String stockStatus = 'all',
    String? warehouseId,
    int page = 0,
    int pageSize = defaultPageSize,
  }) {
    return [
      search.trim().toLowerCase(),
      categoryName.trim(),
      stockStatus.trim().toLowerCase(),
      warehouseId ?? 'all',
      page.toString(),
      pageSize.toString(),
    ].join('|');
  }

  static String buildBatchKey({
    String search = '',
    String statusFilter = 'Todos',
    String? warehouseId,
    int page = 0,
    int pageSize = defaultPageSize,
  }) {
    return [
      search.trim().toLowerCase(),
      statusFilter.trim().toLowerCase(),
      warehouseId ?? 'all',
      page.toString(),
      pageSize.toString(),
    ].join('|');
  }

  static String buildBatchMetricsKey({
    String search = '',
    String? warehouseId,
  }) {
    return '${warehouseId ?? 'all'}|${search.trim().toLowerCase()}';
  }

  InventoryStockPageCache? getStockPage(String key) {
    final entry = _stockPages[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.cachedAt) > pageTtl) {
      _stockPages.remove(key);
      return null;
    }
    _stockPages
      ..remove(key)
      ..[key] = entry;
    return entry;
  }

  void putStockPage(
    String key, {
    required List<InventoryStockItem> stockItems,
    required int totalCount,
    required int totalPages,
  }) {
    _stockPages.remove(key);
    while (_stockPages.length >= maxPages) {
      _stockPages.remove(_stockPages.keys.first);
    }
    _stockPages[key] = InventoryStockPageCache(
      stockItems: List.unmodifiable(stockItems),
      totalCount: totalCount,
      totalPages: totalPages,
      cachedAt: DateTime.now(),
    );
  }

  InventoryStockMetrics? getStockMetrics(String? warehouseId) {
    final key = warehouseId ?? 'all';
    final entry = _stockMetrics[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.cachedAt) > metricsTtl) {
      _stockMetrics.remove(key);
      return null;
    }
    _stockMetrics
      ..remove(key)
      ..[key] = entry;
    return entry.metrics;
  }

  void putStockMetrics(String? warehouseId, InventoryStockMetrics metrics) {
    final key = warehouseId ?? 'all';
    _stockMetrics.remove(key);
    while (_stockMetrics.length >= maxPages) {
      _stockMetrics.remove(_stockMetrics.keys.first);
    }
    _stockMetrics[key] = _TypedStockMetricsCache(
      metrics: metrics,
      cachedAt: DateTime.now(),
    );
  }

  InventoryBatchPageCache? getBatchPage(String key) {
    final entry = _batchPages[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.cachedAt) > pageTtl) {
      _batchPages.remove(key);
      return null;
    }
    _batchPages
      ..remove(key)
      ..[key] = entry;
    return entry;
  }

  void putBatchPage(
    String key, {
    required List<InventoryBatchItem> batchItems,
    required int totalCount,
    required int totalPages,
  }) {
    _batchPages.remove(key);
    while (_batchPages.length >= maxPages) {
      _batchPages.remove(_batchPages.keys.first);
    }
    _batchPages[key] = InventoryBatchPageCache(
      batchItems: List.unmodifiable(batchItems),
      totalCount: totalCount,
      totalPages: totalPages,
      cachedAt: DateTime.now(),
    );
  }

  InventoryBatchMetrics? getBatchMetrics({
    String search = '',
    String? warehouseId,
  }) {
    final key = buildBatchMetricsKey(search: search, warehouseId: warehouseId);
    final entry = _batchMetrics[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.cachedAt) > metricsTtl) {
      _batchMetrics.remove(key);
      return null;
    }
    _batchMetrics
      ..remove(key)
      ..[key] = entry;
    return entry.metrics;
  }

  void putBatchMetrics(
    InventoryBatchMetrics metrics, {
    String search = '',
    String? warehouseId,
  }) {
    final key = buildBatchMetricsKey(search: search, warehouseId: warehouseId);
    _batchMetrics.remove(key);
    while (_batchMetrics.length >= maxPages) {
      _batchMetrics.remove(_batchMetrics.keys.first);
    }
    _batchMetrics[key] = _TypedBatchMetricsCache(
      metrics: metrics,
      cachedAt: DateTime.now(),
    );
  }

  List<WarehouseEntity>? getWarehouses() {
    if (_warehouses == null || _warehousesCachedAt == null) return null;
    if (DateTime.now().difference(_warehousesCachedAt!) > pageTtl) {
      _warehouses = null;
      return null;
    }
    return _warehouses;
  }

  void putWarehouses(List<WarehouseEntity> warehouses) {
    _warehouses = List.unmodifiable(warehouses);
    _warehousesCachedAt = DateTime.now();
  }

  List<String>? getCategories() {
    if (_categories == null || _categoriesCachedAt == null) return null;
    if (DateTime.now().difference(_categoriesCachedAt!) > pageTtl) {
      _categories = null;
      return null;
    }
    return _categories;
  }

  void putCategories(List<String> categories) {
    _categories = List.unmodifiable(categories);
    _categoriesCachedAt = DateTime.now();
  }

  bool get hasAnyStock => _stockPages.isNotEmpty;
  bool get hasAnyBatches => _batchPages.isNotEmpty;
  int get stockPageCount => _stockPages.length;
  int get batchPageCount => _batchPages.length;

  /// Libera páginas antiguas ante presión de memoria reteniendo como máximo
  /// las 2 páginas más recientes de cada pestaña y catálogos ligeros.
  void trimForMemoryPressure() {
    while (_stockPages.length > 2) {
      _stockPages.remove(_stockPages.keys.first);
    }
    while (_batchPages.length > 2) {
      _batchPages.remove(_batchPages.keys.first);
    }
    while (_stockMetrics.length > 2) {
      _stockMetrics.remove(_stockMetrics.keys.first);
    }
    while (_batchMetrics.length > 2) {
      _batchMetrics.remove(_batchMetrics.keys.first);
    }
  }

  void invalidateStock() {
    _stockPages.clear();
    _batchPages.clear();
    _stockMetrics.clear();
    _batchMetrics.clear();
  }

  void invalidateAll() {
    _stockPages.clear();
    _batchPages.clear();
    _stockMetrics.clear();
    _batchMetrics.clear();
    _warehouses = null;
    _warehousesCachedAt = null;
    _categories = null;
    _categoriesCachedAt = null;
  }
}
