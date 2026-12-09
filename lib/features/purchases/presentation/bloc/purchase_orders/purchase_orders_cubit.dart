import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/data/services/purchase_order_draft_service.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_order_items_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_orders_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/register_order_payment_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_order_payment_method_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_purchase_order_status_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_state.dart';

@lazySingleton
class PurchaseOrdersCubit extends Cubit<PurchaseOrdersState> {
  static const String _tag = 'PurchaseOrdersCubit';
  static const int pageSize = PurchaseOrdersState.pageSize;

  final FetchPurchaseOrdersUseCase fetchPurchaseOrdersUseCase;
  final UpdatePurchaseOrderStatusUseCase updatePurchaseOrderStatusUseCase;
  final RegisterOrderPaymentUseCase registerOrderPaymentUseCase;
  final UpdateOrderPaymentMethodUseCase updateOrderPaymentMethodUseCase;
  final GetActiveWarehousesUseCase _getActiveWarehouses;
  final GetPurchaseOrderByIdUseCase _getPurchaseOrderById;
  final FetchPurchaseOrderItemsUseCase _fetchPurchaseOrderItems;
  final PurchaseOrderDraftService _draftService;

  int _requestId = 0;
  bool _isDirty = false;
  bool _isInitializing = false;
  bool _isProcessingAction = false;

  PurchaseOrdersCubit({
    required this.fetchPurchaseOrdersUseCase,
    required this.updatePurchaseOrderStatusUseCase,
    required this.registerOrderPaymentUseCase,
    required this.updateOrderPaymentMethodUseCase,
    GetActiveWarehousesUseCase? getActiveWarehouses,
    GetPurchaseOrderByIdUseCase? getPurchaseOrderById,
    FetchPurchaseOrderItemsUseCase? fetchPurchaseOrderItems,
    PurchaseOrderDraftService? draftService,
  }) : _getActiveWarehouses =
           getActiveWarehouses ?? sl<GetActiveWarehousesUseCase>(),
       _getPurchaseOrderById =
           getPurchaseOrderById ?? sl<GetPurchaseOrderByIdUseCase>(),
       _fetchPurchaseOrderItems =
           fetchPurchaseOrderItems ?? sl<FetchPurchaseOrderItemsUseCase>(),
       _draftService = draftService ?? sl<PurchaseOrderDraftService>(),
       super(PurchaseOrdersInitial());

  Future<List<String>> _safeFetchWarehouses() async {
    try {
      final whList = await _getActiveWarehouses.call().timeout(
        const Duration(seconds: 8),
      );
      return ['Todos', ...whList.map((w) => w.name)];
    } catch (e, st) {
      LoggerService.e(
        'Error al cargar almacenes activos en órdenes de compra',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return const ['Todos'];
    }
  }

  Future<void> init() async {
    if (_isInitializing) return;
    _isInitializing = true;
    try {
      final existingLoaded =
          state is PurchaseOrdersLoaded ? state as PurchaseOrdersLoaded : null;
      if (existingLoaded != null && existingLoaded.orders.isNotEmpty) {
        final refreshFromStart = _isDirty;
        _isDirty = false;
        await loadOrders(
          refresh: refreshFromStart,
          background: !refreshFromStart,
          forceRefresh: refreshFromStart,
        );
        return;
      }

      _isDirty = false;
      final warehousesFuture = _safeFetchWarehouses();
      await loadOrders();
      final warehouses = await warehousesFuture;
      if (isClosed || warehouses.length <= 1) return;

      final currentState = state;
      if (currentState is PurchaseOrdersLoaded) {
        emit(currentState.copyWith(availableWarehouses: warehouses));
      } else if (currentState is PurchaseOrdersError) {
        emit(
          PurchaseOrdersError(
            message: currentState.message,
            currentOrders: currentState.currentOrders,
            searchText: currentState.searchText,
            statusFilter: currentState.statusFilter,
            warehouseFilter: currentState.warehouseFilter,
            availableWarehouses: warehouses,
            startDate: currentState.startDate,
            endDate: currentState.endDate,
            currentPage: currentState.currentPage,
            totalCount: currentState.totalCount,
            pageSize: currentState.pageSize,
            totalAmount: currentState.totalAmount,
            pendingCount: currentState.pendingCount,
            totalDebt: currentState.totalDebt,
            sortBy: currentState.sortBy,
            sortAscending: currentState.sortAscending,
          ),
        );
      }
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> markDirtyAndReload() async {
    _isDirty = true;
    await loadOrders(refresh: true, forceRefresh: true);
  }

  Future<void> refresh() => loadOrders(refresh: true, forceRefresh: true);

  Future<bool> hasDraft() => _draftService.hasDraft();

  List<PurchaseOrderItemEntity>? getCachedOrderItems(String poId) =>
      _fetchPurchaseOrderItems.getCached(poId);

  Future<Either<Failure, List<PurchaseOrderItemEntity>>> fetchOrderItems(
    String poId, {
    bool forceRefresh = false,
  }) {
    return _fetchPurchaseOrderItems.call(poId, forceRefresh: forceRefresh);
  }

  Future<Either<Failure, PurchaseOrderModel?>> fetchOrderById(
    String poId,
  ) async {
    final res = await _getPurchaseOrderById.call(poId);
    return res.map((map) {
      if (map == null) return null;
      return PurchaseOrderModel.fromMap(map);
    });
  }

  Future<void> loadOrders({
    String? searchText,
    String? statusFilter,
    String? warehouseFilter,
    List<String>? availableWarehouses,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDateRange = false,
    int? page,
    int? pageSize,
    String? sortBy,
    bool? sortAscending,
    bool refresh = false,
    bool background = false,
    bool forceRefresh = false,
  }) async {
    final reqId = ++_requestId;
    final snap = _snapshotFromState(
      searchText: searchText,
      statusFilter: statusFilter,
      warehouseFilter: warehouseFilter,
      availableWarehouses: availableWarehouses,
      startDate: startDate,
      endDate: endDate,
      clearDateRange: clearDateRange,
      page: page,
      pageSize: pageSize,
      sortBy: sortBy,
      sortAscending: sortAscending,
      refresh: refresh,
      background: background,
    );

    if (!background) {
      emit(
        PurchaseOrdersLoading(
          currentOrders: snap.orders,
          searchText: snap.searchText,
          statusFilter: snap.statusFilter,
          warehouseFilter: snap.warehouseFilter,
          availableWarehouses: snap.availableWarehouses,
          startDate: snap.startDate,
          endDate: snap.endDate,
          currentPage: snap.currentPage,
          totalCount: snap.totalCount,
          pageSize: snap.pageSize,
          totalAmount: snap.totalAmount,
          pendingCount: snap.pendingCount,
          totalDebt: snap.totalDebt,
          sortBy: snap.sortBy,
          sortAscending: snap.sortAscending,
        ),
      );
    }

    final whParam =
        (snap.warehouseFilter == 'Todos' || snap.warehouseFilter == 'TODOS')
            ? null
            : snap.warehouseFilter;

    final result = await fetchPurchaseOrdersUseCase(
      page: snap.currentPage,
      pageSize: snap.pageSize,
      searchText: snap.searchText,
      statusFilter: snap.statusFilter,
      warehouseFilter: whParam,
      startDate: snap.startDate,
      endDate: snap.endDate,
      sortBy: snap.sortBy,
      sortAscending: snap.sortAscending,
      forceRefresh: forceRefresh,
    );

    if (isClosed || reqId != _requestId) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'Fallo al cargar órdenes de compra: ${failure.message}',
          tag: _tag,
        );
        emit(
          PurchaseOrdersError(
            message: failure.message,
            currentOrders: snap.orders,
            searchText: snap.searchText,
            statusFilter: snap.statusFilter,
            warehouseFilter: snap.warehouseFilter,
            availableWarehouses: snap.availableWarehouses,
            startDate: snap.startDate,
            endDate: snap.endDate,
            currentPage: snap.currentPage,
            totalCount: snap.totalCount,
            pageSize: snap.pageSize,
            totalAmount: snap.totalAmount,
            pendingCount: snap.pendingCount,
            totalDebt: snap.totalDebt,
            sortBy: snap.sortBy,
            sortAscending: snap.sortAscending,
          ),
        );
      },
      (pageEntity) {
        _isDirty = false;
        emit(
          PurchaseOrdersLoaded(
            orders: List<dynamic>.unmodifiable(pageEntity.orders),
            searchText: snap.searchText,
            statusFilter: snap.statusFilter,
            warehouseFilter: snap.warehouseFilter,
            availableWarehouses: snap.availableWarehouses,
            startDate: snap.startDate,
            endDate: snap.endDate,
            currentPage: snap.currentPage,
            totalCount: pageEntity.totalCount,
            pageSize: snap.pageSize,
            totalAmount: pageEntity.totalAmount,
            pendingCount: pageEntity.pendingCount,
            totalDebt: pageEntity.totalDebt,
            sortBy: snap.sortBy,
            sortAscending: snap.sortAscending,
          ),
        );
      },
    );
  }

  void setPageSize(int newSize) {
    loadOrders(page: 0, pageSize: newSize, refresh: true, forceRefresh: true);
  }

  void setSearchText(String text) {
    loadOrders(searchText: text, page: 0, refresh: true);
  }

  void setStatusFilter(String status) {
    loadOrders(statusFilter: status, page: 0, refresh: true);
  }

  void setWarehouseFilter(String warehouse) {
    loadOrders(warehouseFilter: warehouse, page: 0, refresh: true);
  }

  void setSort(String column, [bool? ascending]) {
    final snap = _snapshotFromState();
    final nextAsc =
        ascending ?? (snap.sortBy == column ? !snap.sortAscending : false);
    if (snap.sortBy == column && snap.sortAscending == nextAsc) return;
    loadOrders(sortBy: column, sortAscending: nextAsc, page: 0, refresh: true);
  }

  void setDateRange(DateTime? start, DateTime? end) {
    loadOrders(
      page: 0,
      refresh: true,
      startDate: start,
      endDate: end,
      clearDateRange: start == null && end == null,
    );
  }

  void clearDateRange() => setDateRange(null, null);

  void clearFilters() {
    loadOrders(
      searchText: '',
      statusFilter: 'Todos',
      warehouseFilter: 'Todos',
      clearDateRange: true,
      page: 0,
      refresh: true,
    );
  }

  void setPage(int page) {
    loadOrders(page: page);
  }

  Future<bool> updateOrderStatus(String poId, String newStatus) async {
    if (_isProcessingAction) return false;
    _isProcessingAction = true;
    final currentState = state;

    final result = await updatePurchaseOrderStatusUseCase(poId, newStatus);
    _isProcessingAction = false;
    if (isClosed) return false;

    return result.fold(
      (failure) {
        if (currentState is PurchaseOrdersLoaded) {
          emit(
            PurchaseOrdersError(
              message: failure.message,
              currentOrders: currentState.orders,
              searchText: currentState.searchText,
              statusFilter: currentState.statusFilter,
              warehouseFilter: currentState.warehouseFilter,
              availableWarehouses: currentState.availableWarehouses,
              startDate: currentState.startDate,
              endDate: currentState.endDate,
              currentPage: currentState.currentPage,
              totalCount: currentState.totalCount,
              pageSize: currentState.pageSize,
              totalAmount: currentState.totalAmount,
              pendingCount: currentState.pendingCount,
              totalDebt: currentState.totalDebt,
              sortBy: currentState.sortBy,
              sortAscending: currentState.sortAscending,
            ),
          );
        } else {
          emit(PurchaseOrderActionError(message: failure.message));
          emit(currentState);
        }
        return false;
      },
      (_) {
        if (currentState is PurchaseOrdersLoaded) {
          final updatedOrders =
              currentState.orders.map((o) {
                if (o is PurchaseOrderModel && o.id == poId) {
                  return o.copyWith(status: newStatus);
                }
                return o;
              }).toList();

          emit(currentState.copyWith(orders: updatedOrders));
        }
        return true;
      },
    );
  }

  void clearError() {
    final currentState = state;
    if (currentState is PurchaseOrdersError) {
      emit(
        PurchaseOrdersLoaded(
          orders: currentState.currentOrders,
          searchText: currentState.searchText,
          statusFilter: currentState.statusFilter,
          warehouseFilter: currentState.warehouseFilter,
          availableWarehouses: currentState.availableWarehouses,
          startDate: currentState.startDate,
          endDate: currentState.endDate,
          currentPage: currentState.currentPage,
          totalCount: currentState.totalCount,
          pageSize: currentState.pageSize,
          totalAmount: currentState.totalAmount,
          pendingCount: currentState.pendingCount,
          totalDebt: currentState.totalDebt,
          sortBy: currentState.sortBy,
          sortAscending: currentState.sortAscending,
        ),
      );
    }
  }

  Future<void> registerOrderPayment(RegisterOrderPaymentParams params) async {
    if (_isProcessingAction) return;
    _isProcessingAction = true;
    final previousState = state;
    emit(PurchaseOrderActionLoading());

    final result = await registerOrderPaymentUseCase(params);
    _isProcessingAction = false;
    if (isClosed) return;

    result.fold(
      (failure) {
        emit(PurchaseOrderActionError(message: failure.message));
        emit(previousState);
      },
      (_) {
        emit(
          PurchaseOrderActionSuccess(
            message:
                'Pago de S/ ${params.amount.toStringAsFixed(2)} registrado correctamente.',
            orderId: params.orderId,
            newAmountPaid: params.amount,
          ),
        );

        if (previousState is PurchaseOrdersLoaded) {
          final updatedOrders =
              previousState.orders.map((o) {
                if (o is PurchaseOrderModel && o.id == params.orderId) {
                  final newPaid = (o.amountPaid + params.amount).clamp(
                    0.0,
                    o.totalAmount,
                  );
                  final newStatus =
                      newPaid >= o.totalAmount ? 'PAID' : 'PARTIAL';
                  return o.copyWith(
                    amountPaid: newPaid,
                    paymentStatus: newStatus,
                    status: o.status == 'PENDING' ? 'SENT' : o.status,
                  );
                }
                return o;
              }).toList();

          final newTotalDebt = (previousState.totalDebt - params.amount).clamp(
            0.0,
            double.infinity,
          );
          emit(
            previousState.copyWith(
              orders: updatedOrders,
              totalDebt: newTotalDebt,
            ),
          );
        } else {
          emit(previousState);
        }
      },
    );
  }

  Future<void> updateOrderPaymentMethod(
    UpdateOrderPaymentMethodParams params,
  ) async {
    if (_isProcessingAction) return;
    _isProcessingAction = true;
    final previousState = state;
    emit(PurchaseOrderActionLoading());

    final result = await updateOrderPaymentMethodUseCase(params);
    _isProcessingAction = false;
    if (isClosed) return;

    result.fold(
      (failure) {
        emit(PurchaseOrderActionError(message: failure.message));
        emit(previousState);
      },
      (_) {
        emit(
          PurchaseOrderActionSuccess(
            message: 'Método de pago actualizado a ${params.newMethod}.',
            orderId: params.orderId,
            newPaymentMethod: params.newMethod,
          ),
        );

        if (previousState is PurchaseOrdersLoaded) {
          final updatedOrders =
              previousState.orders.map((o) {
                if (o is PurchaseOrderModel && o.id == params.orderId) {
                  return o.copyWith(paymentMethod: params.newMethod);
                }
                return o;
              }).toList();

          emit(previousState.copyWith(orders: updatedOrders));
        } else {
          emit(previousState);
        }
      },
    );
  }

  _PurchaseOrdersSnapshot _snapshotFromState({
    String? searchText,
    String? statusFilter,
    String? warehouseFilter,
    List<String>? availableWarehouses,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDateRange = false,
    int? page,
    int? pageSize,
    String? sortBy,
    bool? sortAscending,
    bool refresh = false,
    bool background = false,
  }) {
    final s = state;
    if (s is PurchaseOrdersLoaded) {
      return _PurchaseOrdersSnapshot(
        orders:
            (refresh && !background && s.orders.isEmpty) ? const [] : s.orders,
        searchText: searchText ?? s.searchText,
        statusFilter: statusFilter ?? s.statusFilter,
        warehouseFilter: warehouseFilter ?? s.warehouseFilter,
        availableWarehouses: availableWarehouses ?? s.availableWarehouses,
        startDate: clearDateRange ? null : (startDate ?? s.startDate),
        endDate: clearDateRange ? null : (endDate ?? s.endDate),
        currentPage: page ?? ((refresh && !background) ? 0 : s.currentPage),
        totalCount: s.totalCount,
        pageSize: pageSize ?? s.pageSize,
        totalAmount: s.totalAmount,
        pendingCount: s.pendingCount,
        totalDebt: s.totalDebt,
        sortBy: sortBy ?? s.sortBy,
        sortAscending: sortAscending ?? s.sortAscending,
      );
    }
    if (s is PurchaseOrdersLoading) {
      return _PurchaseOrdersSnapshot(
        orders:
            (refresh && !background && s.currentOrders.isEmpty)
                ? const []
                : s.currentOrders,
        searchText: searchText ?? s.searchText,
        statusFilter: statusFilter ?? s.statusFilter,
        warehouseFilter: warehouseFilter ?? s.warehouseFilter,
        availableWarehouses: availableWarehouses ?? s.availableWarehouses,
        startDate: clearDateRange ? null : (startDate ?? s.startDate),
        endDate: clearDateRange ? null : (endDate ?? s.endDate),
        currentPage: page ?? ((refresh && !background) ? 0 : s.currentPage),
        totalCount: s.totalCount,
        pageSize: pageSize ?? s.pageSize,
        totalAmount: s.totalAmount,
        pendingCount: s.pendingCount,
        totalDebt: s.totalDebt,
        sortBy: sortBy ?? s.sortBy,
        sortAscending: sortAscending ?? s.sortAscending,
      );
    }
    if (s is PurchaseOrdersError) {
      return _PurchaseOrdersSnapshot(
        orders: s.currentOrders,
        searchText: searchText ?? s.searchText,
        statusFilter: statusFilter ?? s.statusFilter,
        warehouseFilter: warehouseFilter ?? s.warehouseFilter,
        availableWarehouses: availableWarehouses ?? s.availableWarehouses,
        startDate: clearDateRange ? null : (startDate ?? s.startDate),
        endDate: clearDateRange ? null : (endDate ?? s.endDate),
        currentPage: page ?? (refresh ? 0 : s.currentPage),
        totalCount: s.totalCount,
        pageSize: pageSize ?? s.pageSize,
        totalAmount: s.totalAmount,
        pendingCount: s.pendingCount,
        totalDebt: s.totalDebt,
        sortBy: sortBy ?? s.sortBy,
        sortAscending: sortAscending ?? s.sortAscending,
      );
    }
    return _PurchaseOrdersSnapshot(
      orders: const [],
      searchText: searchText ?? '',
      statusFilter: statusFilter ?? 'Todos',
      warehouseFilter: warehouseFilter ?? 'Todos',
      availableWarehouses: availableWarehouses ?? const ['Todos'],
      startDate: clearDateRange ? null : startDate,
      endDate: clearDateRange ? null : endDate,
      currentPage: page ?? 0,
      totalCount: 0,
      pageSize: pageSize ?? PurchaseOrdersState.pageSize,
      totalAmount: 0.0,
      pendingCount: 0,
      totalDebt: 0.0,
      sortBy: sortBy ?? 'created_at',
      sortAscending: sortAscending ?? false,
    );
  }
}

class _PurchaseOrdersSnapshot {
  final List<dynamic> orders;
  final String searchText;
  final String statusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final DateTime? startDate;
  final DateTime? endDate;
  final int currentPage;
  final int totalCount;
  final int pageSize;
  final double totalAmount;
  final int pendingCount;
  final double totalDebt;
  final String sortBy;
  final bool sortAscending;

  const _PurchaseOrdersSnapshot({
    required this.orders,
    required this.searchText,
    required this.statusFilter,
    required this.warehouseFilter,
    required this.availableWarehouses,
    required this.startDate,
    required this.endDate,
    required this.currentPage,
    required this.totalCount,
    required this.pageSize,
    required this.totalAmount,
    required this.pendingCount,
    required this.totalDebt,
    required this.sortBy,
    required this.sortAscending,
  });
}
