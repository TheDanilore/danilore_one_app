import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/orders/data/datasources/orders_cache_manager.dart';
import 'package:danilore_one_app/features/orders/data/datasources/orders_remote_datasource.dart';
import 'package:danilore_one_app/features/orders/data/utils/order_pdf_generator.dart'
    deferred as order_pdf;
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';

@LazySingleton(as: OrdersRepository)
class OrdersRepositoryImpl implements OrdersRepository {
  final OrdersRemoteDataSource _remoteDataSource;
  final OrdersCacheManager _cacheManager;

  OrdersRepositoryImpl({
    OrdersRemoteDataSource? remoteDataSource,
    OrdersCacheManager? cacheManager,
  }) : _remoteDataSource = remoteDataSource ?? sl<OrdersRemoteDataSource>(),
       _cacheManager = cacheManager ?? sl<OrdersCacheManager>();

  Future<Either<Failure, T>> _guard<T>(
    String operation,
    Future<T> Function() action, {
    String? fallbackMessage,
  }) async {
    try {
      return Right(await action());
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'PostgrestException en $operation: ${e.message}',
        tag: 'OrdersRepo',
        error: e,
        stackTrace: st,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'Error en $operation',
        tag: 'OrdersRepo',
        error: e,
        stackTrace: st,
      );
      final mapped = Failure.from(e);
      if (fallbackMessage != null && mapped is ServerFailure) {
        return Left(ServerFailure(message: fallbackMessage, code: mapped.code));
      }
      return Left(mapped);
    }
  }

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
    return _cacheManager.getCachedFilteredOrders(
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
  OrderEntity? getCachedOrder(String orderId) =>
      _cacheManager.getCachedOrder(orderId);

  @override
  List<OrderItemEntity>? getCachedOrderItems(String orderId) =>
      _cacheManager.getCachedOrderItems(orderId);

  @override
  Future<Either<Failure, List<OrderEntity>>> getCustomerOrders(
    String profileId, {
    int limit = 10,
    DateTime? lastCreatedAt,
  }) => _guard(
    'getCustomerOrders',
    () => _remoteDataSource.getCustomerOrders(
      profileId,
      limit: limit,
      lastCreatedAt: lastCreatedAt,
    ),
  );

  @override
  Future<Either<Failure, List<OrderEntity>>> getPendingOrdersByCustomer(
    String customerId,
  ) => _guard(
    'getPendingOrdersByCustomer',
    () => _remoteDataSource.getPendingOrdersByCustomer(customerId),
  );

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
    final cacheKey = OrdersCacheManager.buildFilteredOrdersKey(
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

    if (!forceRefresh) {
      final cached = _cacheManager.getCachedFilteredOrders(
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
      if (cached != null) {
        return Right(cached);
      }
    }

    return _guard('getFilteredOrders', () async {
      final bundle = await _remoteDataSource.getFilteredOrders(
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
      _cacheManager.cacheFilteredOrders(cacheKey, bundle);
      return bundle;
    });
  }

  @override
  Future<Either<Failure, OrderEntity>> getOrderById(String orderId) async {
    final cached = _cacheManager.getCachedOrder(orderId);
    if (cached != null) {
      return Right(cached);
    }

    final result = await _guard(
      'getOrderById($orderId)',
      () => _remoteDataSource.getOrderById(orderId),
    );
    return result.fold(Left.new, (order) {
      if (order == null) {
        LoggerService.w(
          'getOrderById: Pedido no encontrado para id: $orderId',
          tag: 'OrdersRepo',
        );
        return const Left(NotFoundFailure(message: 'Pedido no encontrado.'));
      }
      _cacheManager.cacheOrder(order);
      return Right(order);
    });
  }

  @override
  Future<Either<Failure, List<OrderItemEntity>>> getOrderItems(
    String orderId,
  ) async {
    final cached = _cacheManager.getCachedOrderItems(orderId);
    if (cached != null) {
      return Right(cached);
    }

    return _guard('getOrderItems($orderId)', () async {
      final items = await _remoteDataSource.getOrderItems(orderId);
      _cacheManager.cacheOrderItems(orderId, items);
      return items;
    });
  }

  @override
  Future<
    Either<
      Failure,
      ({
        List<CartItemEntity> validItems,
        List<String> outOfStock,
        List<String> priceChanged,
      })
    >
  >
  validateReorderItems(List<OrderItemEntity> items) => _guard(
    'validateReorderItems',
    () => _remoteDataSource.validateReorderItems(items),
  );

  @override
  Future<Either<Failure, void>> updateOrderStatus({
    required OrderEntity order,
    required String newStatus,
    required String? currentProfileId,
  }) async {
    final target = newStatus.toUpperCase();
    final current = order.status.toUpperCase();

    if (target == 'COMPLETED' && (current == 'PENDING' || current == 'DRAFT')) {
      return saveOrderChanges(
        orderId: order.id,
        originalStatus: order.status,
        newStatus: target,
        paymentMethod: order.paymentMethod,
        selectedCustomerId: order.customerRecordId ?? order.customerId,
        customerNameToSave: order.customerName,
        items: const [],
        pointsUsed: order.pointsUsed,
        pointsEarned: order.pointsEarned,
        totalAmount: order.totalAmount,
        totalProfit: order.totalProfit,
        batchOverrides: const {},
        currentProfileId: currentProfileId,
      );
    }

    if (target == 'CANCELLED' || target == 'RETURNED') {
      return cancelOrder(
        orderId: order.id,
        customerId: order.customerRecordId ?? order.customerId,
        currentProfileId: currentProfileId,
      );
    }

    return saveOrderChanges(
      orderId: order.id,
      originalStatus: order.status,
      newStatus: target,
      paymentMethod: order.paymentMethod,
      selectedCustomerId: order.customerRecordId ?? order.customerId,
      customerNameToSave: order.customerName,
      items: const [],
      pointsUsed: order.pointsUsed,
      pointsEarned: order.pointsEarned,
      totalAmount: order.totalAmount,
      totalProfit: order.totalProfit,
      batchOverrides: const {},
      currentProfileId: currentProfileId,
    );
  }

  @override
  Future<Either<Failure, void>> saveOrderChanges({
    required String orderId,
    required String originalStatus,
    required String newStatus,
    required String paymentMethod,
    required String? selectedCustomerId,
    required String? customerNameToSave,
    required List<OrderItemEntity> items,
    required int pointsUsed,
    required int pointsEarned,
    required double totalAmount,
    required double totalProfit,
    required Map<String, List<BatchAssignmentModel>> batchOverrides,
    required String? currentProfileId,
    String? notesOverride,
  }) async {
    final wasCompleted = originalStatus.toUpperCase() == 'COMPLETED';
    final isNowCompleted = newStatus.toUpperCase() == 'COMPLETED';
    final isNowCancelled =
        newStatus.toUpperCase() == 'CANCELLED' ||
        newStatus.toUpperCase() == 'RETURNED';

    if (isNowCompleted &&
        (paymentMethod == 'POR ACORDAR' || paymentMethod.trim().isEmpty)) {
      return const Left(
        ValidationFailure(message: '__PAYMENT_METHOD_REQUIRED__'),
      );
    }

    if (isNowCancelled) {
      return cancelOrder(
        orderId: orderId,
        customerId: selectedCustomerId,
        currentProfileId: currentProfileId,
        notesOverride: notesOverride,
      );
    }

    return _guard('saveOrderChanges($orderId)', () async {
      final effectiveProfileId = await _remoteDataSource
          .resolveCurrentProfileId(currentProfileId);

      final payload = {
        'order_id': orderId,
        'new_status': newStatus.toUpperCase(),
        'payment_method': paymentMethod,
        'selected_customer_id': selectedCustomerId,
        'customer_name_to_save': customerNameToSave,
        'points_used': pointsUsed,
        'points_earned': pointsEarned,
        'total_amount': totalAmount,
        'total_profit': totalProfit,
        'current_profile_id': effectiveProfileId,
        'items':
            items
                .map(
                  (i) => {
                    'id': i.id,
                    'variant_id': i.variantId,
                    'quantity': i.quantity,
                    'unit_cost': i.unitCost,
                    'applied_price': i.appliedPrice,
                  },
                )
                .toList(),
        'batch_overrides': batchOverrides.map(
          (k, v) => MapEntry(
            k,
            v
                .map((b) => {'batch_id': b.batchId, 'assigned': b.assigned})
                .toList(),
          ),
        ),
      };

      if (!wasCompleted && isNowCompleted) {
        await _remoteDataSource.completeOrderRpc(payload);
        _cacheManager.updateOrderStatusInCache(orderId, 'COMPLETED');
        _cacheManager.evictOrder(orderId);
      } else {
        await _remoteDataSource.saveOrderDraftRpc(payload);
        _cacheManager.updateOrderStatusInCache(
          orderId,
          newStatus.toUpperCase(),
        );
        _cacheManager.evictOrderItems(orderId);
      }
    });
  }

  @override
  Future<Either<Failure, void>> processReturn({
    required String orderId,
    required List<OrderItemEntity> items,
    required String? currentProfileId,
    String? notesOverride,
  }) {
    final shortId =
        orderId.length >= 8 ? orderId.substring(0, 8).toUpperCase() : orderId;
    return cancelOrder(
      orderId: orderId,
      customerId: null,
      currentProfileId: currentProfileId,
      notesOverride:
          notesOverride ?? 'Reembolso por devolución · Pedido #$shortId',
    );
  }

  @override
  Future<Either<Failure, void>> cancelOrder({
    required String orderId,
    required String? customerId,
    String? currentProfileId,
    String? notesOverride,
  }) => _guard('cancelOrder($orderId)', () async {
    final effectiveProfileId = await _remoteDataSource.resolveCurrentProfileId(
      currentProfileId,
    );
    final payload = {
      'order_id': orderId,
      'selected_customer_id': customerId,
      'current_profile_id': effectiveProfileId,
      'notes_override': notesOverride,
    };

    await _remoteDataSource.cancelOrderRpc(payload);
    _cacheManager.evictOrder(orderId);
  });

  @override
  Future<Either<Failure, List<OrderItemEntity>>> fetchOrderItemsForPdf(
    String orderId,
  ) => _guard('fetchOrderItemsForPdf($orderId)', () async {
    final cached = _cacheManager.getCachedOrderItems(orderId);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    return _remoteDataSource.fetchOrderItemsForPdf(orderId);
  });

  @override
  Future<Either<Failure, void>> shareOrderTicketPdf({
    required OrderEntity order,
    required String businessName,
    required String taxId,
    required String address,
    required String phone,
  }) => _guard('shareOrderTicketPdf(${order.id})', () async {
    final cached = _cacheManager.getCachedOrderItems(order.id);
    final items =
        (cached != null && cached.isNotEmpty)
            ? cached
            : await _remoteDataSource.fetchOrderItemsForPdf(order.id);

    await order_pdf.loadLibrary();
    await order_pdf.OrderPdfGenerator.shareTicket(
      order,
      items: items,
      businessName: businessName,
      taxId: taxId,
      address: address,
      phone: phone,
    );
  });

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getFinancialAccounts({
    bool forceRefresh = false,
  }) async {
    final cached = _cacheManager.getCachedFinancialAccounts(
      forceRefresh: forceRefresh,
    );
    if (cached != null) {
      return Right(cached);
    }
    return _guard('getFinancialAccounts', () async {
      final accounts = await _remoteDataSource.getFinancialAccounts();
      _cacheManager.cacheFinancialAccounts(accounts);
      return accounts;
    });
  }

  @override
  Future<Either<Failure, Map<String, dynamic>?>> getProfileById(
    String profileId,
  ) => _guard(
    'getProfileById($profileId)',
    () => _remoteDataSource.getProfileById(profileId),
  );

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> searchCustomers(
    String query,
  ) =>
      _guard('searchCustomers', () => _remoteDataSource.searchCustomers(query));

  @override
  Future<Either<Failure, String?>> checkActiveCashShift() => _guard(
    'checkActiveCashShift',
    () => _remoteDataSource.checkActiveCashShift(),
  );

  @override
  Future<Either<Failure, void>> registerCreditPayment({
    required String? customerId,
    required String? creditId,
    required double amount,
    required String accountId,
    required String orderId,
    required String notes,
    required String? shiftId,
  }) => _guard('registerCreditPayment($orderId)', () async {
    final rpcResp = await _remoteDataSource.registerCreditPaymentRpc({
      'p_customer_id': customerId,
      'p_credit_id': creditId,
      'p_amount': amount,
      'p_account_id': accountId,
      'p_order_id': orderId,
      'p_notes': notes,
      'p_shift_id': shiftId,
    });

    if (rpcResp != null && rpcResp['success'] == true) {
      final cached = _cacheManager.getCachedOrder(orderId);
      if (cached != null) {
        final newPaid = cached.amountPaid + amount;
        final newStatus = newPaid >= cached.totalAmount ? 'PAID' : 'PARTIAL';
        _cacheManager.updateOrderInCache(
          cached.copyWith(amountPaid: newPaid, paymentStatus: newStatus),
        );
      } else {
        _cacheManager.evictOrder(orderId);
      }
      return;
    }

    final errorMsg =
        rpcResp is Map
            ? (rpcResp['error']?.toString() ?? rpcResp.toString())
            : rpcResp?.toString() ?? 'Error desconocido';
    throw Exception('Error al registrar abono: $errorMsg');
  });

  @override
  Future<Either<Failure, List<BatchAssignmentModel>>> fetchBatchesForVariant(
    String variantId,
    String warehouseId,
  ) => _guard(
    'fetchBatchesForVariant($variantId, $warehouseId)',
    () => _remoteDataSource.fetchBatchesForVariant(variantId, warehouseId),
  );

  @override
  Stream<Either<Failure, int>> watchPendingOrdersCount() {
    return _remoteDataSource.watchPendingOrdersCount().transform(
      StreamTransformer<int, Either<Failure, int>>.fromHandlers(
        handleData: (count, sink) => sink.add(Right(count)),
        handleError: (error, st, sink) {
          LoggerService.w(
            'Error en stream de órdenes pendientes: $error',
            tag: 'OrdersRepository',
            error: error,
            stackTrace: st,
          );
          sink.add(Left<Failure, int>(Failure.from(error)));
        },
      ),
    );
  }
}
