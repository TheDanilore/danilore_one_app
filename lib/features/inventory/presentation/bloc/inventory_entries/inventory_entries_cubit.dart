import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/data/cache/entry_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_entry_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_entry_items_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_entries_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_inventory_entry_by_id_usecase.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_state.dart';

@lazySingleton
class InventoryEntriesCubit extends Cubit<InventoryEntriesState> {
  static const String _tag = 'InventoryEntriesCubit';
  static const int pageSize = 15;

  final GetInventoryEntriesUseCase getInventoryEntries;
  final GetActiveWarehousesUseCase getActiveWarehouses;
  final GetInventoryEntryByIdUseCase getInventoryEntryById;
  final GetEntryItemsUseCase getEntryItems;
  final InventoryEntryDraftService draftService;

  InventoryEntriesLoaded? _lastLoaded;
  int _requestId = 0;
  bool _isDirty = false;

  InventoryEntriesCubit({
    required this.getInventoryEntries,
    required this.getActiveWarehouses,
    GetInventoryEntryByIdUseCase? getInventoryEntryById,
    GetEntryItemsUseCase? getEntryItems,
    InventoryEntryDraftService? draftService,
  }) : getInventoryEntryById =
           getInventoryEntryById ?? sl<GetInventoryEntryByIdUseCase>(),
       getEntryItems = getEntryItems ?? sl<GetEntryItemsUseCase>(),
       draftService = draftService ?? sl<InventoryEntryDraftService>(),
       super(InventoryEntriesInitial());

  Future<void> init() async {
    // Zero-Shimmer Policy: Si ya existen entradas en memoria/caché,
    // revalidar en background sin vaciar el estado ni emitir InventoryEntriesLoading.
    if (state is InventoryEntriesLoaded) {
      final current = state as InventoryEntriesLoaded;
      if (current.entries.isNotEmpty) {
        if (_isDirty) {
          _isDirty = false;
          await loadEntries(page: 0, silent: true);
        } else {
          await loadEntries(silent: true);
        }
        return;
      }
    } else if (_lastLoaded != null && _lastLoaded!.entries.isNotEmpty) {
      emit(_lastLoaded!);
      final targetPage = _isDirty ? 0 : _lastLoaded!.currentPage;
      _isDirty = false;
      await loadEntries(page: targetPage, silent: true);
      return;
    }

    final warehouses = <String>['Todos'];
    try {
      final whList = await getActiveWarehouses.call();
      warehouses.addAll(whList.map((w) => w.name));
    } catch (e, st) {
      LoggerService.e(
        'Error cargando almacenes activos en historial de entradas',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }

    if (isClosed) return;

    final initialLoaded = InventoryEntriesLoaded(
      entries: const [],
      searchQuery: '',
      warehouseFilter: 'Todos',
      dateRange: null,
      availableWarehouses: warehouses,
      currentPage: 0,
      totalCount: 0,
      totalPages: 1,
      totalInvestment: 0.0,
      sortBy: 'date',
      sortAscending: false,
    );
    _lastLoaded = initialLoaded;
    emit(initialLoaded);

    _isDirty = false;
    await loadEntries(page: 0);
  }

  Future<void> loadEntries({
    String? searchQuery,
    String? warehouseFilter,
    DateTimeRange? dateRange,
    int? page,
    String? sortBy,
    bool? sortAscending,
    bool clearDateRange = false,
    bool silent = false,
  }) async {
    final currentState =
        state is InventoryEntriesLoaded
            ? state as InventoryEntriesLoaded
            : _lastLoaded;
    if (currentState == null) {
      await init();
      return;
    }
    _lastLoaded = currentState;

    final currentQuery = searchQuery ?? currentState.searchQuery;
    final currentWarehouse = warehouseFilter ?? currentState.warehouseFilter;
    final currentDateRange =
        clearDateRange ? null : (dateRange ?? currentState.dateRange);
    final currentPage = page ?? currentState.currentPage;
    final currentSortBy = sortBy ?? currentState.sortBy ?? 'date';
    final currentSortAsc = sortAscending ?? currentState.sortAscending;

    final hasData = currentState.entries.isNotEmpty;
    if (!silent && !hasData) {
      emit(InventoryEntriesLoading());
    } else if (hasData) {
      emit(
        currentState.copyWith(
          isBackgroundLoading: true,
          clearBackgroundError: true,
        ),
      );
    }

    final reqId = ++_requestId;
    final start = currentPage * pageSize;
    final end = start + pageSize - 1;

    final result = await getInventoryEntries.call(
      start: start,
      end: end,
      searchQuery: currentQuery,
      warehouseFilter: currentWarehouse == 'Todos' ? null : currentWarehouse,
      startDate: currentDateRange?.start,
      endDate: currentDateRange?.end,
      sortBy: currentSortBy,
      sortAscending: currentSortAsc,
    );

    if (isClosed || reqId != _requestId) return;

    result.fold(
      (failure) {
        LoggerService.e(
          'Error cargando entradas: ${failure.message}',
          error: failure,
          tag: _tag,
        );

        if (hasData) {
          emit(
            currentState.copyWith(
              isBackgroundLoading: false,
              backgroundErrorMessage: failure.message,
            ),
          );
          return;
        }
        emit(InventoryEntriesError(failure.message));
      },
      (pageResult) {
        final totalPages = (pageResult.totalCount / pageSize).ceil();
        final updatedState = currentState.copyWith(
          entries: pageResult.items,
          searchQuery: currentQuery,
          warehouseFilter: currentWarehouse,
          dateRange: currentDateRange,
          clearDateRange: clearDateRange,
          currentPage: currentPage,
          totalCount: pageResult.totalCount,
          totalPages: totalPages == 0 ? 1 : totalPages,
          totalInvestment: pageResult.totalInvestment,
          sortBy: currentSortBy,
          sortAscending: currentSortAsc,
          isBackgroundLoading: false,
          clearBackgroundError: true,
        );
        _lastLoaded = updatedState;
        _isDirty = false;
        emit(updatedState);
      },
    );
  }

  /// Marca la lista como desactualizada tras crear una entrada y recarga si hay datos.
  Future<void> markDirtyAndReload() async {
    _isDirty = true;
    final hasLoaded = state is InventoryEntriesLoaded || _lastLoaded != null;
    if (hasLoaded) {
      await loadEntries(page: 0, silent: true);
    }
  }

  void setSearchQuery(String query) {
    if (state is InventoryEntriesLoaded &&
        (state as InventoryEntriesLoaded).searchQuery == query) {
      return;
    }
    loadEntries(searchQuery: query, page: 0);
  }

  void setWarehouseFilter(String warehouse) {
    if (state is InventoryEntriesLoaded &&
        (state as InventoryEntriesLoaded).warehouseFilter == warehouse) {
      return;
    }
    loadEntries(warehouseFilter: warehouse, page: 0);
  }

  void setDateRange(DateTimeRange? range) {
    loadEntries(dateRange: range, page: 0, clearDateRange: range == null);
  }

  void setSort(String columnId, bool ascending) {
    loadEntries(sortBy: columnId, sortAscending: ascending, page: 0);
  }

  void clearFilters() {
    loadEntries(
      searchQuery: '',
      warehouseFilter: 'Todos',
      clearDateRange: true,
      page: 0,
    );
  }

  void goToPage(int page) {
    final currentState =
        state is InventoryEntriesLoaded
            ? state as InventoryEntriesLoaded
            : _lastLoaded;
    if (currentState != null) {
      if (page < 0 ||
          page >= currentState.totalPages ||
          page == currentState.currentPage) {
        return;
      }
      loadEntries(page: page);
    }
  }

  Future<Either<Failure, InventoryEntryEntity?>> fetchEntryById(
    String entryId,
  ) {
    return getInventoryEntryById.call(entryId);
  }

  Future<Either<Failure, List<InventoryEntryItemEntity>>> fetchEntryItems(
    String entryId,
  ) async {
    final cached = EntryProductCache.instance.getEntryItems(entryId);
    if (cached != null) {
      return Right(cached);
    }
    final result = await getEntryItems.call(entryId);
    result.fold(
      (_) {},
      (items) => EntryProductCache.instance.putEntryItems(entryId, items),
    );
    return result;
  }

  Future<bool> hasDraft() => draftService.hasDraft();
}
