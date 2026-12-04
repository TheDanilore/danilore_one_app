import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/catalog/domain/usecases/get_categories_uc.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_batches_bundle_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_stock_bundle_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory/inventory_state.dart';

@injectable
class InventoryCubit extends Cubit<InventoryState> {
  final GetInventoryStockBundleUseCase _getStockBundle;
  final GetInventoryBatchesBundleUseCase _getBatchesBundle;
  final GetCategoriesUC _getCategories;
  final GetWarehousesUseCase _getWarehouses;

  static const int defaultPageSize = 15;
  static const List<int> allowedPageSizes = [15, 24, 50];

  int _stockRequestId = 0;
  int _batchRequestId = 0;

  static InventoryState _resolveInitialState(
    GetInventoryStockBundleUseCase stockUc,
    GetInventoryBatchesBundleUseCase batchesUc,
  ) {
    final cachedStock = stockUc.getCached(page: 0, pageSize: defaultPageSize);
    final cachedBatches = batchesUc.getCached(
      page: 0,
      pageSize: defaultPageSize,
    );
    final cachedWarehouses = stockUc.getCachedWarehouses();
    final cachedCategories = stockUc.getCachedCategories();

    if (cachedStock != null || cachedBatches != null) {
      return InventoryLoaded(
        stockItems: cachedStock?.items ?? const [],
        batchItems: cachedBatches?.items ?? const [],
        currentStockPage: 0,
        totalStockPages: cachedStock?.totalPages ?? 1,
        stockPageSize: defaultPageSize,
        totalStockCount: cachedStock?.totalCount ?? 0,
        stockSearchText: '',
        stockCategoryFilter: 'Todos',
        stockStatusFilter: 'all',
        categories: cachedCategories ?? const ['Todos'],
        warehouses: cachedWarehouses ?? const [],
        selectedWarehouseId: null,
        selectedWarehouseName: 'Todos los almacenes',
        globalTotalVariants: cachedStock?.metrics.totalVariants ?? 0,
        globalTotalStock: cachedStock?.metrics.totalStock ?? 0,
        globalLowStockCount: cachedStock?.metrics.lowStockCount ?? 0,
        globalOutOfStockCount: cachedStock?.metrics.outOfStockCount ?? 0,
        globalTotalCost: cachedStock?.metrics.totalCost ?? 0.0,
        currentBatchPage: 0,
        totalBatchPages: cachedBatches?.totalPages ?? 1,
        batchPageSize: defaultPageSize,
        totalBatchCount: cachedBatches?.totalCount ?? 0,
        batchSearchText: '',
        batchStatusFilter: 'Todos',
        countVencido: cachedBatches?.metrics.vencido ?? 0,
        countCritico: cachedBatches?.metrics.critico ?? 0,
        countProximo: cachedBatches?.metrics.proximo ?? 0,
        countNormal: cachedBatches?.metrics.normal ?? 0,
        countSinVencimiento: cachedBatches?.metrics.sinVencimiento ?? 0,
        hasLoadedBatches: cachedBatches != null,
      );
    }
    return const InventoryInitial();
  }

  InventoryCubit({
    required GetInventoryStockBundleUseCase getStockBundle,
    required GetInventoryBatchesBundleUseCase getBatchesBundle,
    required GetCategoriesUC getCategories,
    required GetWarehousesUseCase getWarehouses,
  }) : _getStockBundle = getStockBundle,
       _getBatchesBundle = getBatchesBundle,
       _getCategories = getCategories,
       _getWarehouses = getWarehouses,
       super(_resolveInitialState(getStockBundle, getBatchesBundle));

  InventoryLoaded _getLoadedState({
    String? defaultSearchText,
    String? defaultStatusFilter,
    String? defaultWarehouseId,
  }) {
    if (state is InventoryLoaded) {
      return state as InventoryLoaded;
    }
    return InventoryLoaded(
      stockItems: const [],
      batchItems: const [],
      currentStockPage: 0,
      totalStockPages: 1,
      stockPageSize: defaultPageSize,
      totalStockCount: 0,
      stockSearchText: defaultSearchText ?? '',
      stockCategoryFilter: 'Todos',
      stockStatusFilter: defaultStatusFilter ?? 'all',
      categories: _getStockBundle.getCachedCategories() ?? const ['Todos'],
      warehouses: _getStockBundle.getCachedWarehouses() ?? const [],
      selectedWarehouseId: defaultWarehouseId,
      selectedWarehouseName: 'Todos los almacenes',
      globalTotalVariants: 0,
      globalTotalStock: 0,
      globalLowStockCount: 0,
      globalOutOfStockCount: 0,
      globalTotalCost: 0.0,
      currentBatchPage: 0,
      totalBatchPages: 1,
      batchPageSize: defaultPageSize,
      totalBatchCount: 0,
      batchSearchText: '',
      batchStatusFilter: 'Todos',
      countVencido: 0,
      countCritico: 0,
      countProximo: 0,
      countNormal: 0,
      countSinVencimiento: 0,
      hasLoadedBatches: false,
    );
  }

  /// Inicializa Stock General aplicando parámetros de URL o caché LRU.
  Future<void> initStockTab({
    String? initialSearch,
    String? initialStatusFilter,
    String? initialWarehouseId,
    bool forceRefresh = false,
  }) async {
    final requestId = ++_stockRequestId;
    final cleanSearch = initialSearch?.trim();
    final cleanStatus = initialStatusFilter?.trim();
    final cleanWh =
        (initialWarehouseId != null && initialWarehouseId.trim().isNotEmpty)
            ? initialWarehouseId.trim()
            : null;

    var baseState = _getLoadedState(
      defaultSearchText: cleanSearch,
      defaultStatusFilter: cleanStatus,
      defaultWarehouseId: cleanWh,
    );

    if (cleanSearch != null || cleanStatus != null || cleanWh != null) {
      baseState = baseState.copyWith(
        stockSearchText: cleanSearch ?? baseState.stockSearchText,
        stockStatusFilter: cleanStatus ?? baseState.stockStatusFilter,
        selectedWarehouseId: cleanWh ?? baseState.selectedWarehouseId,
        currentStockPage: 0,
      );
    }

    final cachedBundle =
        forceRefresh
            ? null
            : _getStockBundle.getCached(
              page: 0,
              pageSize: baseState.stockPageSize,
              search: baseState.stockSearchText,
              categoryName: baseState.stockCategoryFilter,
              stockStatus: baseState.stockStatusFilter,
              warehouseId: baseState.selectedWarehouseId,
            );
    final cachedWarehouses = _getStockBundle.getCachedWarehouses();
    final cachedCategories = _getStockBundle.getCachedCategories();

    if (cachedBundle != null) {
      final whName = _resolveWarehouseName(
        cachedWarehouses ?? baseState.warehouses,
        baseState.selectedWarehouseId,
        baseState.selectedWarehouseName,
      );
      emit(
        baseState.copyWith(
          stockItems: cachedBundle.items,
          currentStockPage: 0,
          totalStockPages: cachedBundle.totalPages,
          totalStockCount: cachedBundle.totalCount,
          globalTotalVariants: cachedBundle.metrics.totalVariants,
          globalTotalStock: cachedBundle.metrics.totalStock,
          globalLowStockCount: cachedBundle.metrics.lowStockCount,
          globalOutOfStockCount: cachedBundle.metrics.outOfStockCount,
          globalTotalCost: cachedBundle.metrics.totalCost,
          warehouses: cachedWarehouses ?? baseState.warehouses,
          selectedWarehouseName: whName,
          categories: cachedCategories ?? baseState.categories,
          isSearchingStock: false,
          clearActionError: true,
        ),
      );
      if (cachedWarehouses != null && cachedCategories != null) {
        return;
      }
    } else if (state is InventoryLoaded) {
      emit(baseState.copyWith(isSearchingStock: true, clearActionError: true));
    } else {
      emit(const InventoryLoading());
    }

    final warehousesFuture = _loadWarehousesIfNeeded(baseState.warehouses);
    final categoriesFuture = _loadCategoriesIfNeeded(baseState.categories);
    final bundleFuture = _getStockBundle(
      page: 0,
      pageSize: baseState.stockPageSize,
      search: baseState.stockSearchText,
      categoryName: baseState.stockCategoryFilter,
      stockStatus: baseState.stockStatusFilter,
      warehouseId: baseState.selectedWarehouseId,
      forceRefresh: forceRefresh,
    );

    final warehouses = await warehousesFuture;
    final categories = await categoriesFuture;
    final bundleResult = await bundleFuture;

    if (isClosed || requestId != _stockRequestId) return;

    bundleResult.fold(
      (failure) {
        if (state is InventoryLoaded) {
          final latest = state as InventoryLoaded;
          emit(
            latest.copyWith(
              warehouses:
                  warehouses.isNotEmpty ? warehouses : latest.warehouses,
              categories:
                  categories.length > 1 ? categories : latest.categories,
              isSearchingStock: false,
              actionError: failure.message,
              actionErrorSeq: latest.actionErrorSeq + 1,
            ),
          );
        } else {
          emit(InventoryError(failure.message));
        }
      },
      (bundle) {
        final latest =
            state is InventoryLoaded ? state as InventoryLoaded : baseState;
        final whName = _resolveWarehouseName(
          warehouses,
          latest.selectedWarehouseId,
          latest.selectedWarehouseName,
        );
        emit(
          latest.copyWith(
            categories: categories,
            warehouses: warehouses,
            selectedWarehouseName: whName,
            globalTotalVariants: bundle.metrics.totalVariants,
            globalTotalStock: bundle.metrics.totalStock,
            globalLowStockCount: bundle.metrics.lowStockCount,
            globalOutOfStockCount: bundle.metrics.outOfStockCount,
            globalTotalCost: bundle.metrics.totalCost,
            stockItems: bundle.items,
            currentStockPage: 0,
            totalStockPages: bundle.totalPages,
            totalStockCount: bundle.totalCount,
            isSearchingStock: false,
            clearActionError: true,
          ),
        );
      },
    );
  }

  Future<void> fetchStockPage(int page, {bool forceRefresh = false}) async {
    final baseState = _getLoadedState();
    final requestId = ++_stockRequestId;

    if (!forceRefresh) {
      final cached = _getStockBundle.getCached(
        page: page,
        pageSize: baseState.stockPageSize,
        search: baseState.stockSearchText,
        categoryName: baseState.stockCategoryFilter,
        stockStatus: baseState.stockStatusFilter,
        warehouseId: baseState.selectedWarehouseId,
      );
      if (cached != null) {
        emit(
          baseState.copyWith(
            stockItems: cached.items,
            currentStockPage: page,
            totalStockPages: cached.totalPages,
            totalStockCount: cached.totalCount,
            globalTotalVariants: cached.metrics.totalVariants,
            globalTotalStock: cached.metrics.totalStock,
            globalLowStockCount: cached.metrics.lowStockCount,
            globalOutOfStockCount: cached.metrics.outOfStockCount,
            globalTotalCost: cached.metrics.totalCost,
            isSearchingStock: false,
            clearActionError: true,
          ),
        );
        return;
      }
    }

    if (state is InventoryLoaded) {
      emit(baseState.copyWith(isSearchingStock: true, clearActionError: true));
    }

    final result = await _getStockBundle(
      page: page,
      pageSize: baseState.stockPageSize,
      search: baseState.stockSearchText,
      categoryName: baseState.stockCategoryFilter,
      stockStatus: baseState.stockStatusFilter,
      warehouseId: baseState.selectedWarehouseId,
      forceRefresh: forceRefresh,
    );

    if (isClosed || requestId != _stockRequestId) return;

    result.fold(
      (failure) {
        if (state is InventoryLoaded) {
          final latest = state as InventoryLoaded;
          emit(
            latest.copyWith(
              isSearchingStock: false,
              actionError: failure.message,
              actionErrorSeq: latest.actionErrorSeq + 1,
            ),
          );
        } else {
          emit(InventoryError(failure.message));
        }
      },
      (bundle) {
        final latest =
            state is InventoryLoaded ? state as InventoryLoaded : baseState;
        emit(
          latest.copyWith(
            stockItems: bundle.items,
            currentStockPage: page,
            totalStockPages: bundle.totalPages,
            totalStockCount: bundle.totalCount,
            globalTotalVariants: bundle.metrics.totalVariants,
            globalTotalStock: bundle.metrics.totalStock,
            globalLowStockCount: bundle.metrics.lowStockCount,
            globalOutOfStockCount: bundle.metrics.outOfStockCount,
            globalTotalCost: bundle.metrics.totalCost,
            isSearchingStock: false,
            clearActionError: true,
          ),
        );
      },
    );
  }

  void setStockSearch(String query) {
    final currentState = _getLoadedState();
    final clean = query.trim();
    if (clean == currentState.stockSearchText) return;

    emit(currentState.copyWith(stockSearchText: clean, currentStockPage: 0));
    fetchStockPage(0);
  }

  void setStockCategory(String category) {
    final currentState = _getLoadedState();
    if (category == currentState.stockCategoryFilter) return;

    emit(
      currentState.copyWith(stockCategoryFilter: category, currentStockPage: 0),
    );
    fetchStockPage(0);
  }

  void setStockStatusFilter(String status) {
    final currentState = _getLoadedState();
    if (status == currentState.stockStatusFilter) return;

    emit(currentState.copyWith(stockStatusFilter: status, currentStockPage: 0));
    fetchStockPage(0);
  }

  void setStockPage(int page) {
    fetchStockPage(page);
  }

  void setStockPageSize(int pageSize) {
    final normalized =
        allowedPageSizes.contains(pageSize) ? pageSize : defaultPageSize;
    final currentState = _getLoadedState();
    if (normalized == currentState.stockPageSize) return;

    emit(currentState.copyWith(stockPageSize: normalized, currentStockPage: 0));
    fetchStockPage(0);
  }

  /// Inicializa Estado de Lotes en 1 RTT con caché LRU y bandera anti-bucle.
  Future<void> initBatchesTab({bool forceRefresh = false}) async {
    final baseState = _getLoadedState();
    final requestId = ++_batchRequestId;

    if (!forceRefresh) {
      final cached = _getBatchesBundle.getCached(
        page: 0,
        pageSize: baseState.batchPageSize,
        search: baseState.batchSearchText,
        statusFilter: baseState.batchStatusFilter,
        warehouseId: baseState.selectedWarehouseId,
      );
      if (cached != null) {
        emit(
          baseState.copyWith(
            batchItems: cached.items,
            currentBatchPage: 0,
            totalBatchPages: cached.totalPages,
            totalBatchCount: cached.totalCount,
            countVencido: cached.metrics.vencido,
            countCritico: cached.metrics.critico,
            countProximo: cached.metrics.proximo,
            countNormal: cached.metrics.normal,
            countSinVencimiento: cached.metrics.sinVencimiento,
            hasLoadedBatches: true,
            isSearchingBatches: false,
            clearActionError: true,
          ),
        );
        return;
      }
    }

    if (state is InventoryLoaded) {
      emit(
        baseState.copyWith(isSearchingBatches: true, clearActionError: true),
      );
    } else {
      emit(const InventoryLoading());
    }

    final result = await _getBatchesBundle(
      page: 0,
      pageSize: baseState.batchPageSize,
      search: baseState.batchSearchText,
      statusFilter: baseState.batchStatusFilter,
      warehouseId: baseState.selectedWarehouseId,
      forceRefresh: forceRefresh,
    );

    if (isClosed || requestId != _batchRequestId) return;

    result.fold(
      (failure) {
        if (state is InventoryLoaded) {
          final latest = state as InventoryLoaded;
          emit(
            latest.copyWith(
              hasLoadedBatches: true,
              isSearchingBatches: false,
              actionError: failure.message,
              actionErrorSeq: latest.actionErrorSeq + 1,
            ),
          );
        } else {
          emit(InventoryError(failure.message));
        }
      },
      (bundle) {
        final latest =
            state is InventoryLoaded ? state as InventoryLoaded : baseState;
        emit(
          latest.copyWith(
            batchItems: bundle.items,
            currentBatchPage: 0,
            totalBatchPages: bundle.totalPages,
            totalBatchCount: bundle.totalCount,
            countVencido: bundle.metrics.vencido,
            countCritico: bundle.metrics.critico,
            countProximo: bundle.metrics.proximo,
            countNormal: bundle.metrics.normal,
            countSinVencimiento: bundle.metrics.sinVencimiento,
            hasLoadedBatches: true,
            isSearchingBatches: false,
            clearActionError: true,
          ),
        );
      },
    );
  }

  Future<void> fetchBatchPage(int page, {bool forceRefresh = false}) async {
    final baseState = _getLoadedState();
    final requestId = ++_batchRequestId;

    if (!forceRefresh) {
      final cached = _getBatchesBundle.getCached(
        page: page,
        pageSize: baseState.batchPageSize,
        search: baseState.batchSearchText,
        statusFilter: baseState.batchStatusFilter,
        warehouseId: baseState.selectedWarehouseId,
      );
      if (cached != null) {
        emit(
          baseState.copyWith(
            batchItems: cached.items,
            currentBatchPage: page,
            totalBatchPages: cached.totalPages,
            totalBatchCount: cached.totalCount,
            countVencido: cached.metrics.vencido,
            countCritico: cached.metrics.critico,
            countProximo: cached.metrics.proximo,
            countNormal: cached.metrics.normal,
            countSinVencimiento: cached.metrics.sinVencimiento,
            hasLoadedBatches: true,
            isSearchingBatches: false,
            clearActionError: true,
          ),
        );
        return;
      }
    }

    if (state is InventoryLoaded) {
      emit(
        baseState.copyWith(isSearchingBatches: true, clearActionError: true),
      );
    }

    final result = await _getBatchesBundle(
      page: page,
      pageSize: baseState.batchPageSize,
      search: baseState.batchSearchText,
      statusFilter: baseState.batchStatusFilter,
      warehouseId: baseState.selectedWarehouseId,
      forceRefresh: forceRefresh,
    );

    if (isClosed || requestId != _batchRequestId) return;

    result.fold(
      (failure) {
        if (state is InventoryLoaded) {
          final latest = state as InventoryLoaded;
          emit(
            latest.copyWith(
              hasLoadedBatches: true,
              isSearchingBatches: false,
              actionError: failure.message,
              actionErrorSeq: latest.actionErrorSeq + 1,
            ),
          );
        } else {
          emit(InventoryError(failure.message));
        }
      },
      (bundle) {
        final latest =
            state is InventoryLoaded ? state as InventoryLoaded : baseState;
        emit(
          latest.copyWith(
            batchItems: bundle.items,
            currentBatchPage: page,
            totalBatchPages: bundle.totalPages,
            totalBatchCount: bundle.totalCount,
            countVencido: bundle.metrics.vencido,
            countCritico: bundle.metrics.critico,
            countProximo: bundle.metrics.proximo,
            countNormal: bundle.metrics.normal,
            countSinVencimiento: bundle.metrics.sinVencimiento,
            hasLoadedBatches: true,
            isSearchingBatches: false,
            clearActionError: true,
          ),
        );
      },
    );
  }

  Future<void> setBatchSearch(String query) async {
    final currentState = _getLoadedState();
    final clean = query.trim();
    if (clean == currentState.batchSearchText) return;

    emit(currentState.copyWith(batchSearchText: clean, currentBatchPage: 0));
    await fetchBatchPage(0);
  }

  void setBatchStatus(String status) {
    final currentState = _getLoadedState();
    if (status == currentState.batchStatusFilter) return;

    emit(currentState.copyWith(batchStatusFilter: status, currentBatchPage: 0));
    fetchBatchPage(0);
  }

  void setBatchPage(int page) {
    fetchBatchPage(page);
  }

  void setBatchPageSize(int pageSize) {
    final normalized =
        allowedPageSizes.contains(pageSize) ? pageSize : defaultPageSize;
    final currentState = _getLoadedState();
    if (normalized == currentState.batchPageSize) return;

    emit(currentState.copyWith(batchPageSize: normalized, currentBatchPage: 0));
    fetchBatchPage(0);
  }

  Future<void> setWarehouseFilter(
    String? warehouseId,
    String warehouseName,
  ) async {
    final currentState = _getLoadedState();
    if (warehouseId == currentState.selectedWarehouseId) return;

    emit(
      currentState.copyWith(
        selectedWarehouseId: warehouseId,
        selectedWarehouseName: warehouseName,
        clearWarehouseId: warehouseId == null,
        currentStockPage: 0,
        currentBatchPage: 0,
        hasLoadedBatches: false,
      ),
    );

    await Future.wait([fetchStockPage(0), fetchBatchPage(0)]);
  }

  Future<void> refreshAll() async {
    _getStockBundle.invalidateCache();
    final baseState = _getLoadedState();
    final stockReqId = ++_stockRequestId;
    final batchReqId = ++_batchRequestId;

    if (state is InventoryLoaded) {
      emit(
        baseState.copyWith(
          isSearchingStock: true,
          isSearchingBatches: true,
          clearActionError: true,
        ),
      );
    }

    final results = await Future.wait([
      _getStockBundle(
        page: baseState.currentStockPage,
        pageSize: baseState.stockPageSize,
        search: baseState.stockSearchText,
        categoryName: baseState.stockCategoryFilter,
        stockStatus: baseState.stockStatusFilter,
        warehouseId: baseState.selectedWarehouseId,
        forceRefresh: true,
      ),
      _getBatchesBundle(
        page: baseState.currentBatchPage,
        pageSize: baseState.batchPageSize,
        search: baseState.batchSearchText,
        statusFilter: baseState.batchStatusFilter,
        warehouseId: baseState.selectedWarehouseId,
        forceRefresh: true,
      ),
    ]);

    if (isClosed) return;
    final stockRes = results[0] as dynamic;
    final batchRes = results[1] as dynamic;

    var latest =
        state is InventoryLoaded ? state as InventoryLoaded : baseState;
    String? firstError;

    if (stockReqId == _stockRequestId) {
      (stockRes as dynamic).fold(
        (failure) {
          firstError ??= failure.message as String?;
          latest = latest.copyWith(isSearchingStock: false);
        },
        (InventoryStockPageBundle bundle) {
          latest = latest.copyWith(
            globalTotalVariants: bundle.metrics.totalVariants,
            globalTotalStock: bundle.metrics.totalStock,
            globalLowStockCount: bundle.metrics.lowStockCount,
            globalOutOfStockCount: bundle.metrics.outOfStockCount,
            globalTotalCost: bundle.metrics.totalCost,
            stockItems: bundle.items,
            totalStockPages: bundle.totalPages,
            totalStockCount: bundle.totalCount,
            isSearchingStock: false,
          );
        },
      );
    }

    if (batchReqId == _batchRequestId) {
      (batchRes as dynamic).fold(
        (failure) {
          firstError ??= failure.message as String?;
          latest = latest.copyWith(
            hasLoadedBatches: true,
            isSearchingBatches: false,
          );
        },
        (InventoryBatchesPageBundle bundle) {
          latest = latest.copyWith(
            countVencido: bundle.metrics.vencido,
            countCritico: bundle.metrics.critico,
            countProximo: bundle.metrics.proximo,
            countNormal: bundle.metrics.normal,
            countSinVencimiento: bundle.metrics.sinVencimiento,
            batchItems: bundle.items,
            totalBatchPages: bundle.totalPages,
            totalBatchCount: bundle.totalCount,
            hasLoadedBatches: true,
            isSearchingBatches: false,
          );
        },
      );
    }

    if (firstError != null) {
      if (state is InventoryLoaded) {
        emit(
          latest.copyWith(
            actionError: firstError,
            actionErrorSeq: latest.actionErrorSeq + 1,
          ),
        );
      } else {
        emit(InventoryError(firstError!));
      }
    } else {
      emit(latest.copyWith(clearActionError: true));
    }
  }

  void clearActionError() {
    if (state is InventoryLoaded) {
      final latest = state as InventoryLoaded;
      if (latest.actionError != null) {
        emit(latest.copyWith(clearActionError: true));
      }
    }
  }

  void trimMemoryCache() => _getStockBundle.trimCacheForMemoryPressure();

  Future<List<WarehouseEntity>> _loadWarehousesIfNeeded(
    List<WarehouseEntity> existing,
  ) async {
    if (existing.isNotEmpty) return existing;
    try {
      final res = await _getWarehouses(start: 0, end: 100);
      final active = res.data.where((w) => w.isActive).toList();
      if (active.isNotEmpty) {
        _getStockBundle.cacheWarehouses(active);
      }
      return active;
    } catch (e, stack) {
      LoggerService.e(
        'Error cargando almacenes en InventoryCubit',
        error: e,
        stackTrace: stack,
      );
      return existing;
    }
  }

  Future<List<String>> _loadCategoriesIfNeeded(List<String> existing) async {
    if (existing.length > 1) return existing;
    final res = await _getCategories();
    return res.fold((_) => existing, (r) {
      final names = <String>['Todos', ...r.map((c) => c.name)];
      if (names.length > 1) {
        _getStockBundle.cacheCategories(names);
      }
      return names;
    });
  }

  String _resolveWarehouseName(
    List<WarehouseEntity> warehouses,
    String? selectedWarehouseId,
    String fallbackName,
  ) {
    if (selectedWarehouseId == null || selectedWarehouseId.isEmpty) {
      return 'Todos los almacenes';
    }
    final match =
        warehouses.where((w) => w.id == selectedWarehouseId).firstOrNull;
    return match?.name ?? fallbackName;
  }
}
