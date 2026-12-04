import 'dart:collection';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_exit_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_exit_items_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_exit_by_id_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_exits_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exits/inventory_exits_state.dart';

@lazySingleton
class InventoryExitsCubit extends Cubit<InventoryExitsState> {
  static const String _tag = 'InventoryExitsCubit';
  static const int _maxItemsCacheEntries = 20;

  final GetInventoryExitsUseCase getExitsUseCase;
  final GetExitItemsUseCase getItemsUseCase;
  final GetInventoryExitByIdUseCase getExitByIdUseCase;
  final GetActiveWarehousesUseCase getActiveWarehouses;
  final InventoryExitDraftService draftService;

  // Caché L1 acotado (LRU máx. 20 salidas) para minimizar consumo RAM en gama baja.
  final LinkedHashMap<String, List<InventoryExitItemModel>> _exitItemsCache =
      LinkedHashMap();
  int _requestId = 0;
  bool _isDirty = false;

  InventoryExitsCubit({
    required this.getExitsUseCase,
    required this.getItemsUseCase,
    GetInventoryExitByIdUseCase? getExitByIdUseCase,
    GetActiveWarehousesUseCase? getActiveWarehouses,
    InventoryExitDraftService? draftService,
  }) : getExitByIdUseCase =
           getExitByIdUseCase ?? sl<GetInventoryExitByIdUseCase>(),
       getActiveWarehouses =
           getActiveWarehouses ?? sl<GetActiveWarehousesUseCase>(),
       draftService = draftService ?? sl<InventoryExitDraftService>(),
       super(const InventoryExitsState());

  /// Invalida la caché del listado en memoria y recarga en caliente.
  static void invalidateCache() {
    if (sl.isRegistered<InventoryExitsCubit>()) {
      sl<InventoryExitsCubit>().markDirtyAndReload();
    }
  }

  void markDirty() {
    _isDirty = true;
    _exitItemsCache.clear();
  }

  Future<void> markDirtyAndReload() async {
    _isDirty = true;
    _exitItemsCache.clear();
    await loadExits(isRefresh: true, isSilent: false);
  }

  Future<bool> hasDraft() => draftService.hasDraft();

  /// Carga inicial con garantía Zero-Shimmer (Stale-While-Revalidate).
  Future<void> initLoad({bool forceRefresh = false}) async {
    final hasCachedData = state.exits.isNotEmpty;

    if (state.availableWarehouses.length <= 1) {
      try {
        final whList = await getActiveWarehouses.call();
        if (!isClosed) {
          emit(
            state.copyWith(
              availableWarehouses: ['Todos', ...whList.map((w) => w.name)],
            ),
          );
        }
      } catch (e, st) {
        LoggerService.e(
          'Error al cargar almacenes activos en historial de salidas',
          error: e,
          stackTrace: st,
          tag: _tag,
        );
      }
    }

    if (isClosed) return;

    if (hasCachedData && !forceRefresh) {
      final refreshFromStart = _isDirty;
      _isDirty = false;
      await loadExits(isRefresh: refreshFromStart, isSilent: !refreshFromStart);
    } else {
      _isDirty = false;
      await loadExits(isRefresh: true, isSilent: false);
    }
  }

  Future<void> loadExits({
    bool isRefresh = false,
    bool isSilent = false,
  }) async {
    final targetPage = isRefresh ? 0 : state.currentPage;

    if (isRefresh && state.currentPage != 0) {
      emit(state.copyWith(currentPage: 0));
    }

    if (!isSilent) {
      emit(state.copyWith(isLoading: true, clearErrorMessage: true));
    } else {
      emit(state.copyWith(clearErrorMessage: true));
    }

    final reqId = ++_requestId;
    final start = targetPage * state.pageSize;
    final end = start + state.pageSize - 1;

    final warehouseFilter =
        (state.warehouseFilter == 'Todos' || state.warehouseFilter == 'TODOS')
            ? null
            : state.warehouseFilter;

    final result = await getExitsUseCase.call(
      start: start,
      end: end,
      searchQuery: state.searchQuery,
      warehouseFilter: warehouseFilter,
      startDate: state.startDate,
      endDate: state.endDate,
      sortBy: state.sortBy,
      sortAscending: state.sortAscending,
    );

    if (isClosed || reqId != _requestId) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Fallo cargando salidas: ${failure.message}',
          tag: _tag,
        );
        emit(state.copyWith(errorMessage: failure.message, isLoading: false));
      },
      (page) {
        _isDirty = false;
        emit(
          state.copyWith(
            exits: List<InventoryExitEntity>.unmodifiable(page.items),
            totalRecords: page.totalCount,
            totalCost: page.totalCost,
            totalUnits: page.totalUnits,
            currentPage: targetPage,
            isLoading: false,
            clearErrorMessage: true,
          ),
        );
      },
    );
  }

  void setSort(String column, [bool? ascending]) {
    final nextAsc =
        ascending ?? (state.sortBy == column ? !state.sortAscending : false);
    if (state.sortBy == column && state.sortAscending == nextAsc) return;
    emit(state.copyWith(sortBy: column, sortAscending: nextAsc));
    loadExits(isRefresh: true);
  }

  void nextPage() {
    if (state.currentPage < state.totalPages - 1) {
      emit(state.copyWith(currentPage: state.currentPage + 1));
      loadExits();
    }
  }

  void previousPage() {
    if (state.currentPage > 0) {
      emit(state.copyWith(currentPage: state.currentPage - 1));
      loadExits();
    }
  }

  void changePage(int page) {
    if (page >= 0 && page < state.totalPages && page != state.currentPage) {
      emit(state.copyWith(currentPage: page));
      loadExits();
    }
  }

  void updateSearch(String query) {
    if (state.searchQuery == query) return;
    emit(state.copyWith(searchQuery: query));
    loadExits(isRefresh: true);
  }

  void updateDateRange(DateTime? startDate, DateTime? endDate) {
    emit(
      state.copyWith(
        startDate: startDate,
        endDate: endDate,
        clearDateRange: startDate == null && endDate == null,
      ),
    );
    loadExits(isRefresh: true);
  }

  void updateWarehouse(String warehouse) {
    if (state.warehouseFilter == warehouse) return;
    emit(state.copyWith(warehouseFilter: warehouse));
    loadExits(isRefresh: true);
  }

  void clearFilters() {
    emit(
      state.copyWith(
        searchQuery: '',
        warehouseFilter: 'Todos',
        clearDateRange: true,
      ),
    );
    loadExits(isRefresh: true);
  }

  Future<Either<Failure, InventoryExitEntity?>> fetchExitById(String exitId) {
    return getExitByIdUseCase.call(exitId);
  }

  /// Carga los ítems de una salida con caché LRU L1 (máx. 20) y retorno Either tipado.
  Future<Either<Failure, List<InventoryExitItemModel>>> loadExitItems(
    String exitId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _exitItemsCache.containsKey(exitId)) {
      final cached = _exitItemsCache.remove(exitId)!;
      _exitItemsCache[exitId] = cached;
      return Right(cached);
    }

    final result = await getItemsUseCase.call(exitId);
    return result.map((items) {
      final unmodifiable = List<InventoryExitItemModel>.unmodifiable(items);
      _exitItemsCache.remove(exitId);
      if (_exitItemsCache.length >= _maxItemsCacheEntries) {
        _exitItemsCache.remove(_exitItemsCache.keys.first);
      }
      _exitItemsCache[exitId] = unmodifiable;
      return unmodifiable;
    });
  }
}
