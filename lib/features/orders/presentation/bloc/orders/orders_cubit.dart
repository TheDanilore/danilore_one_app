import 'package:fpdart/fpdart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_filtered_orders_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_items_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/orders_auxiliary_ucs.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/update_order_status_uc.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_state.dart';

@injectable
class OrdersCubit extends Cubit<OrdersState> {
  final GetFilteredOrdersUc _getFilteredOrdersUc;
  final UpdateOrderStatusUc _updateOrderStatusUc;
  final GetOrderItemsUc _getOrderItemsUc;
  final GetOrderByIdUseCase _getOrderByIdUc;
  final GetCachedOrderItemsUc _getCachedOrderItemsUc;
  final ShareOrderTicketPdfUc _shareOrderTicketPdfUc;
  final GetActiveWarehousesUseCase _getActiveWarehouses;

  OrdersCubit({
    required GetFilteredOrdersUc getFilteredOrdersUc,
    required UpdateOrderStatusUc updateOrderStatusUc,
    required GetOrderItemsUc getOrderItemsUc,
    GetOrderByIdUseCase? getOrderByIdUc,
    GetCachedOrderItemsUc? getCachedOrderItemsUc,
    ShareOrderTicketPdfUc? shareOrderTicketPdfUc,
    GetActiveWarehousesUseCase? getActiveWarehouses,
  }) : _getFilteredOrdersUc = getFilteredOrdersUc,
       _updateOrderStatusUc = updateOrderStatusUc,
       _getOrderItemsUc = getOrderItemsUc,
       _getOrderByIdUc = getOrderByIdUc ?? sl<GetOrderByIdUseCase>(),
       _getCachedOrderItemsUc =
           getCachedOrderItemsUc ?? sl<GetCachedOrderItemsUc>(),
       _shareOrderTicketPdfUc =
           shareOrderTicketPdfUc ?? sl<ShareOrderTicketPdfUc>(),
       _getActiveWarehouses =
           getActiveWarehouses ?? sl<GetActiveWarehousesUseCase>(),
       super(const OrdersState());

  Future<void> init({String? customerIdFilter}) async {
    if (customerIdFilter != null && customerIdFilter.isNotEmpty) {
      emit(state.copyWith(customerIdFilter: customerIdFilter));
    }

    final warehouses = <String>['Todos'];
    final whIdsByName = <String, String>{};
    try {
      final whList = await _getActiveWarehouses.call();
      for (final w in whList) {
        warehouses.add(w.name);
        whIdsByName[w.name] = w.id;
      }
    } catch (e, st) {
      LoggerService.w(
        'No se pudieron cargar los almacenes activos para filtro de pedidos',
        tag: 'OrdersCubit',
        error: e,
        stackTrace: st,
      );
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        availableWarehouses: warehouses,
        warehouseIdsByName: whIdsByName,
      ),
    );
    await loadOrders(reset: true);
  }

  Future<void> refresh() => loadOrders(reset: true, forceRefresh: true);

  int _currentLoadId = 0;

  Future<void> loadOrders({
    bool reset = false,
    bool background = false,
    bool forceRefresh = false,
  }) async {
    if (isClosed) return;
    final loadId = ++_currentLoadId;
    final targetPage = reset ? 0 : state.currentPage;
    final startRow = targetPage * state.pageSize;

    final warehouseFilter =
        (state.warehouseFilter == 'Todos' || state.warehouseFilter == 'TODOS')
            ? null
            : state.warehouseFilter;

    final params = GetFilteredOrdersParams(
      customerIdFilter: state.customerIdFilter,
      statusFilter: state.statusFilter,
      paymentStatusFilter: state.paymentStatusFilter,
      warehouseIdFilter: state.selectedWarehouseId,
      warehouseFilter: warehouseFilter,
      startDate: state.startDate,
      endDate: state.endDate,
      searchQuery: state.searchQuery,
      limit: state.pageSize,
      offset: startRow,
      forceRefresh: forceRefresh,
    );

    // ─── ZERO-SHIMMER POLICY: CONSULTA SÍNCRONA EN FRAME 0 (0 ms) ────────────
    final cached = _getFilteredOrdersUc.getCached(params);

    if (cached != null && !forceRefresh) {
      emit(
        state.copyWith(
          currentPage: targetPage,
          orders: cached.orders,
          totalRecords: cached.total,
          kpis: cached.kpis,
          isLoading: false,
          isBackgroundLoading: true,
          errorMessage: '',
        ),
      );
    } else if (reset) {
      if (state.orders.isEmpty) {
        emit(
          state.copyWith(
            currentPage: 0,
            orders: const [],
            totalRecords: 0,
            isLoading: true,
            isBackgroundLoading: false,
            errorMessage: '',
          ),
        );
      } else {
        emit(
          state.copyWith(
            currentPage: 0,
            isBackgroundLoading: true,
            errorMessage: '',
          ),
        );
      }
    } else if (background) {
      emit(state.copyWith(isBackgroundLoading: true, errorMessage: ''));
    } else {
      emit(state.copyWith(isLoading: true, errorMessage: ''));
    }

    final result = await _getFilteredOrdersUc(params);

    if (isClosed || loadId != _currentLoadId) return;

    result.fold(
      (failure) {
        LoggerService.e(
          'Error en loadOrders: ${failure.message}',
          tag: 'OrdersCubit',
        );
        emit(
          state.copyWith(
            isLoading: false,
            isBackgroundLoading: false,
            errorMessage: failure.message,
          ),
        );
      },
      (bundle) {
        emit(
          state.copyWith(
            isLoading: false,
            isBackgroundLoading: false,
            orders: bundle.orders,
            totalRecords: bundle.total,
            kpis: bundle.kpis,
            errorMessage: '',
          ),
        );
      },
    );
  }

  void updateOrderInList(OrderEntity updatedOrder) {
    if (isClosed) return;
    final index = state.orders.indexWhere((o) => o.id == updatedOrder.id);
    if (index != -1) {
      final updatedOrders = List<OrderEntity>.from(state.orders);
      updatedOrders[index] = updatedOrder;
      emit(state.copyWith(orders: updatedOrders));
    }
  }

  void goToPage(int page) {
    if (page < 0 || page >= state.totalPages || page == state.currentPage) {
      return;
    }
    emit(state.copyWith(currentPage: page));
    loadOrders();
  }

  void setPageSize(int size) {
    if (state.pageSize == size) return;
    emit(state.copyWith(pageSize: size, currentPage: 0));
    loadOrders(reset: true);
  }

  void setStatusFilter(String val) {
    if (state.statusFilter == val) return;
    emit(state.copyWith(statusFilter: val));
    loadOrders(reset: true);
  }

  void setPaymentStatusFilter(String val) {
    if (state.paymentStatusFilter == val) return;
    emit(state.copyWith(paymentStatusFilter: val));
    loadOrders(reset: true);
  }

  void setWarehouseFilter(String val) {
    if (state.warehouseFilter == val) return;
    emit(state.copyWith(warehouseFilter: val));
    loadOrders(reset: true);
  }

  void setDateRange(DateTime? start, DateTime? end) {
    if (start == null && end == null) {
      if (state.startDate == null && state.endDate == null) return;
      emit(state.copyWith(clearDates: true));
    } else {
      emit(state.copyWith(startDate: start, endDate: end));
    }
    loadOrders(reset: true);
  }

  void setSearchQuery(String val) {
    final clean = val.trim();
    if (state.searchQuery == clean) return;
    emit(state.copyWith(searchQuery: clean));
    loadOrders(reset: true);
  }

  void setCustomerIdFilter(String? val) {
    if (state.customerIdFilter == val) return;
    if (val == null || val.isEmpty) {
      emit(state.copyWith(clearCustomerId: true));
    } else {
      emit(state.copyWith(customerIdFilter: val));
    }
  }

  Future<Either<Failure, OrderEntity>> getOrderById(String orderId) =>
      _getOrderByIdUc(orderId);

  List<OrderItemEntity>? getCachedOrderItems(String orderId) =>
      _getCachedOrderItemsUc(orderId);

  Future<Either<Failure, List<OrderItemEntity>>> fetchOrderItems(
    String orderId,
  ) async {
    final result = await _getOrderItemsUc(orderId);
    return result.fold((failure) {
      LoggerService.e(
        'Error en fetchOrderItems (Admin): ${failure.message}',
        tag: 'OrdersCubit',
      );
      return Left(failure);
    }, Right.new);
  }

  Future<bool> updateOrderStatus(OrderEntity order, String newStatus) async {
    if (isClosed || state.isOrderProcessing(order.id)) return false;

    final processing = Set<String>.from(state.processingOrders)..add(order.id);
    emit(state.copyWith(processingOrders: processing, clearActionError: true));

    try {
      final result = await _updateOrderStatusUc(
        UpdateOrderStatusParams(
          order: order,
          newStatus: newStatus,
          currentProfileId: null,
        ),
      );

      if (isClosed) return false;

      return await result.fold(
        (failure) {
          LoggerService.e(
            'Error actualizando estado: ${failure.message}',
            tag: 'OrdersCubit',
          );
          emit(state.copyWith(actionError: failure.message));
          return false;
        },
        (_) {
          loadOrders(background: true, forceRefresh: true);
          return true;
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado actualizando estado',
        tag: 'OrdersCubit',
        error: e,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            actionError: 'Ocurrió un error inesperado al actualizar la orden.',
          ),
        );
      }
      return false;
    } finally {
      if (!isClosed) {
        final updatedProcessing = Set<String>.from(state.processingOrders)
          ..remove(order.id);
        emit(state.copyWith(processingOrders: updatedProcessing));
      }
    }
  }

  Future<void> generatePdfTicket(
    OrderEntity order, {
    required String businessName,
    required String taxId,
    required String address,
    required String phone,
  }) async {
    if (isClosed || state.generatingPdfOrderId != null) return;
    emit(state.copyWith(generatingPdfOrderId: order.id));

    try {
      final result = await _shareOrderTicketPdfUc(
        order: order,
        businessName: businessName,
        taxId: taxId,
        address: address,
        phone: phone,
      );

      if (isClosed) return;
      result.fold((failure) {
        LoggerService.e(
          'Error generando PDF: ${failure.message}',
          tag: 'OrdersCubit',
        );
        emit(state.copyWith(errorMessage: failure.message));
      }, (_) {});
    } catch (e, st) {
      LoggerService.e(
        'Error generando PDF',
        tag: 'OrdersCubit',
        error: e,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'Error al generar el ticket PDF.'));
      }
    } finally {
      if (!isClosed) {
        emit(state.copyWith(clearPdfOrderId: true));
      }
    }
  }
}
