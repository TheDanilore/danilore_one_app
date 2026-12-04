import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/domain/usecases/customer_credit_usecase.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_financial_accounts_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_profile_by_id_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/search_customers_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/check_active_cash_shift_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/register_credit_payment_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/get_order_details_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/orders_auxiliary_ucs.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/save_order_changes_uc.dart';
import 'package:danilore_one_app/features/orders/domain/usecases/process_return_uc.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/order_detail/order_detail_state.dart';

import 'package:injectable/injectable.dart';

@injectable
class OrderDetailCubit extends Cubit<OrderDetailState> {
  final GetOrderDetailsUc getOrderDetailsUc;
  final SaveOrderChangesUc saveOrderChangesUc;
  final GetFinancialAccountsUc getFinancialAccountsUc;
  final GetProfileByIdUc getProfileByIdUc;
  final SearchCustomersUc searchCustomersUc;
  final CheckActiveCashShiftUc checkActiveCashShiftUc;
  final RegisterCreditPaymentUc registerCreditPaymentUc;
  final ProcessReturnUc processReturnUc;
  final GetCreditAccountByCustomerUseCase? getCreditAccountByCustomerUseCase;
  final GetCachedOrderUc? getCachedOrderUc;
  final GetCachedOrderItemsUc? getCachedOrderItemsUc;
  final FetchBatchesForVariantUc? fetchBatchesForVariantUc;

  GetCreditAccountByCustomerUseCase get _creditAccountUc =>
      getCreditAccountByCustomerUseCase ??
      sl<GetCreditAccountByCustomerUseCase>();

  GetCachedOrderUc get _cachedOrderUc =>
      getCachedOrderUc ?? sl<GetCachedOrderUc>();

  GetCachedOrderItemsUc get _cachedOrderItemsUc =>
      getCachedOrderItemsUc ?? sl<GetCachedOrderItemsUc>();

  FetchBatchesForVariantUc get _fetchBatchesUc =>
      fetchBatchesForVariantUc ?? sl<FetchBatchesForVariantUc>();

  OrderDetailCubit({
    required this.getOrderDetailsUc,
    required this.saveOrderChangesUc,
    required this.getFinancialAccountsUc,
    required this.getProfileByIdUc,
    required this.searchCustomersUc,
    required this.checkActiveCashShiftUc,
    required this.registerCreditPaymentUc,
    required this.processReturnUc,
    this.getCreditAccountByCustomerUseCase,
    this.getCachedOrderUc,
    this.getCachedOrderItemsUc,
    this.fetchBatchesForVariantUc,
  }) : super(const OrderDetailState());

  static const String _creditPaymentMethod = 'CRÉDITO';

  void setInitialOrder(OrderEntity order) {
    final cachedItems = _cachedOrderItemsUc(order.id) ?? const [];
    final hasCachedItems = cachedItems.isNotEmpty;
    emit(
      state.copyWith(
        order: order,
        items: hasCachedItems ? cachedItems : state.items,
        isLoading: false,
        isBackgroundLoading: hasCachedItems,
        currentStatus: order.status,
        selectedCustomerId: order.customerId,
        pointsUsed: order.pointsUsed,
        pointsEarned: order.pointsEarned,
        paymentMethod: order.paymentMethod,
      ),
    );
  }

  void setWasModified() {
    emit(state.copyWith(wasModified: true));
  }

  void resetEditState() {
    if (state.order != null) {
      setInitialOrder(state.order!);
    }
  }

  Future<void> fetchData(String orderId) async {
    final cachedOrder = state.order ?? _cachedOrderUc(orderId);
    final cachedItems =
        state.items.isNotEmpty
            ? state.items
            : (_cachedOrderItemsUc(orderId) ?? const []);
    final hasData = cachedOrder != null && cachedItems.isNotEmpty;

    emit(
      state.copyWith(
        order: cachedOrder ?? state.order,
        items: cachedItems.isNotEmpty ? cachedItems : state.items,
        isLoading: !hasData,
        isBackgroundLoading: hasData,
        isAccountsLoading: state.accounts.isEmpty,
        clearAccountsError: true,
        hasError: false,
      ),
    );

    // Cargar cuentas financieras en paralelo desde el inicio sin bloquear la vista de orden
    final accountsFuture = _loadAccountsInBackground();

    try {
      // 1. Fetch main order in parallel with accounts
      final orderResult = await getOrderDetailsUc(orderId);
      if (isClosed) return;

      await orderResult.fold<Future<void>>(
        (failure) async {
          LoggerService.e(
            'Error al cargar orden ($orderId)',
            tag: 'ORDER_DETAIL_CUBIT',
            error: failure.message,
          );
          if (state.order != null && state.items.isNotEmpty) {
            // SWR: Fallback resiliente conservando datos cacheados en pantalla
            emit(
              state.copyWith(
                isLoading: false,
                isBackgroundLoading: false,
                hasError: false,
              ),
            );
          } else {
            emit(
              state.copyWith(
                isLoading: false,
                isBackgroundLoading: false,
                hasError: true,
                errorMessage: failure.message,
              ),
            );
          }
          await accountsFuture;
        },
        (details) async {
          // Emitir primero orden e ítems apenas lleguen para desbloquear UI rápidamente
          emit(
            state.copyWith(
              isLoading: false,
              order: details.order,
              items: details.items,
              selectedCustomerId: details.order.customerId,
              currentStatus: details.order.status,
              pointsUsed: details.order.pointsUsed,
              pointsEarned: details.order.pointsEarned,
              paymentMethod: details.order.paymentMethod,
            ),
          );

          // 2. Extract customer ID and execute secondary queries in parallel
          final customerId = details.order.customerId;
          final profileFuture =
              (customerId != null && customerId.isNotEmpty)
                  ? getProfileByIdUc(customerId)
                  : Future.value(null);

          final creditFuture =
              (customerId != null && customerId.isNotEmpty)
                  ? _creditAccountUc(customerId)
                  : Future.value(null);

          final secondaryResults = await Future.wait([
            profileFuture,
            creditFuture,
          ]);
          if (isClosed) return;

          final profileResult = secondaryResults[0] as dynamic;
          final creditEither = secondaryResults[1] as dynamic;

          List<Map<String, dynamic>> profilesData = [];
          if (profileResult != null) {
            profileResult.fold(
              (l) => LoggerService.w(
                'Error en profile',
                tag: 'ORDER_DETAIL_CUBIT',
                error: l.message,
              ),
              (r) {
                if (r != null) profilesData = [r as Map<String, dynamic>];
              },
            );
          }

          final CustomerCreditEntity? creditResult = creditEither?.fold((l) {
            LoggerService.w(
              'Error en crédito',
              tag: 'ORDER_DETAIL_CUBIT',
              error: l.message,
            );
            return null;
          }, (r) => r as CustomerCreditEntity?);

          Map<String, dynamic>? creditInfoData;
          if (creditResult != null) {
            creditInfoData = {
              'id': creditResult.id,
              'profile_id': creditResult.effectiveCustomerId,
              'credit_limit': creditResult.creditLimit,
              'current_debt': creditResult.currentDebt,
              'is_active': creditResult.isActive,
            };
          }

          emit(
            state.copyWith(
              isLoading: false,
              isBackgroundLoading: false,
              profiles: profilesData,
              creditInfo: creditInfoData,
            ),
          );

          await accountsFuture;
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error fatal en fetchData',
        tag: 'ORDER_DETAIL_CUBIT',
        error: e,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            isBackgroundLoading: false,
            isAccountsLoading: false,
            hasError: true,
            errorMessage: 'Error inesperado al cargar la orden.',
          ),
        );
      }
      await accountsFuture;
    }
  }

  Future<void> _loadAccountsInBackground({bool forceRefresh = false}) async {
    try {
      final result = await getFinancialAccountsUc(forceRefresh: forceRefresh);
      if (isClosed) return;
      result.fold(
        (failure) {
          LoggerService.w(
            'Error en accounts',
            tag: 'ORDER_DETAIL_CUBIT',
            error: failure.message,
          );
          emit(
            state.copyWith(
              isAccountsLoading: false,
              accountsError: failure.message,
            ),
          );
        },
        (accounts) => emit(
          state.copyWith(
            accounts: accounts,
            isAccountsLoading: false,
            clearAccountsError: true,
          ),
        ),
      );
    } catch (e, st) {
      LoggerService.w(
        'Error inesperado cargando cuentas',
        tag: 'ORDER_DETAIL_CUBIT',
        error: e,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            isAccountsLoading: false,
            accountsError: 'No se pudieron cargar las cuentas financieras.',
          ),
        );
      }
    }
  }

  Future<void> reloadAccounts() async {
    if (isClosed) return;
    emit(state.copyWith(isAccountsLoading: true, clearAccountsError: true));
    await _loadAccountsInBackground(forceRefresh: true);
  }

  Future<String?> getActiveCashShift() async {
    final result = await checkActiveCashShiftUc();
    return result.fold((l) {
      LoggerService.w(
        'Error comprobando turno activo',
        tag: 'ORDER_DETAIL_CUBIT',
        error: l.message,
      );
      return null;
    }, (r) => r);
  }

  Future<void> selectCustomer(
    String? customerId,
    double ratio,
    double earnRate,
  ) async {
    final validId =
        (customerId != null && customerId.isNotEmpty) ? customerId : null;
    emit(state.copyWith(selectedCustomerId: validId, creditInfo: null));
    _recalculatePoints(ratio, earnRate);

    if (validId != null) {
      try {
        final creditRes = await _creditAccountUc(validId);
        creditRes.fold(
          (l) => LoggerService.w(
            'Error obteniendo línea de crédito para cliente $validId',
            tag: 'ORDER_DETAIL_CUBIT',
            error: l.message,
          ),
          (credit) {
            if (credit != null && state.selectedCustomerId == validId) {
              emit(
                state.copyWith(
                  creditInfo: {
                    'id': credit.id,
                    'profile_id': credit.effectiveCustomerId,
                    'credit_limit': credit.creditLimit,
                    'current_debt': credit.currentDebt,
                    'is_active': credit.isActive,
                  },
                ),
              );
            }
          },
        );
      } catch (e, st) {
        LoggerService.w(
          'Error obteniendo línea de crédito para cliente $validId',
          tag: 'ORDER_DETAIL_CUBIT',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> searchCustomers(String query) async {
    if (query.trim().isEmpty) return [];
    final result = await searchCustomersUc(query);
    return result.fold((l) {
      LoggerService.w(
        'Error searching customers',
        tag: 'ORDER_DETAIL_CUBIT',
        error: l.message,
      );
      return [];
    }, (r) => r);
  }

  void updatePaymentMethod(String method, double ratio, double earnRate) {
    emit(
      state.copyWith(
        paymentMethod: method,
        pointsUsed: method == _creditPaymentMethod ? 0 : state.pointsUsed,
      ),
    );
    _recalculatePoints(ratio, earnRate);
  }

  void updateStatus(String status) {
    emit(state.copyWith(currentStatus: status));
  }

  double calculateOrderFinalAmount(double pointsToSolesRatio) {
    final subtotal = state.items.fold(0.0, (sum, i) => sum + i.subtotal);
    final discountAmount = state.order?.discountAmount ?? 0.0;
    double appliedDiscount = state.pointsUsed * pointsToSolesRatio;
    final maxDiscount = subtotal * 0.5;
    if (appliedDiscount > maxDiscount) appliedDiscount = maxDiscount;
    return (subtotal - appliedDiscount - discountAmount).clamp(
      0.0,
      double.infinity,
    );
  }

  double calculateOrderTotalProfit() {
    double totalProfit = 0.0;
    for (final item in state.items) {
      totalProfit += (item.appliedPrice - item.unitCost) * item.quantity;
    }
    return totalProfit;
  }

  void _recalculatePoints(double pointsToSolesRatio, double earningRate) {
    if (state.selectedCustomerId == null ||
        state.items.isEmpty ||
        state.paymentMethod == _creditPaymentMethod ||
        earningRate <= 0) {
      emit(state.copyWith(pointsEarned: 0));
      return;
    }

    final totalFinal = calculateOrderFinalAmount(pointsToSolesRatio);
    final earned = (totalFinal * earningRate / pointsToSolesRatio).floor();
    emit(state.copyWith(pointsEarned: earned));
  }

  void updateItemQuantity(int idx, int qty, double ratio, double earnRate) {
    final updatedItems = List<OrderItemEntity>.from(state.items);
    final item = updatedItems[idx];

    // We cannot modify final fields, we need a copyWith (assumes OrderItemEntity has it)
    updatedItems[idx] = item.copyWith(quantity: qty);

    final updatedOverrides = Map<String, List<BatchAssignmentModel>>.from(
      state.batchOverrides,
    );
    updatedOverrides.remove(item.id);

    emit(state.copyWith(items: updatedItems, batchOverrides: updatedOverrides));
    _recalculatePoints(ratio, earnRate);
  }

  void updatePointsUsed(int pts, double ratio, double earnRate) {
    emit(state.copyWith(pointsUsed: pts));
    _recalculatePoints(ratio, earnRate);
  }

  void updateBatchOverrides(String itemId, List<BatchAssignmentModel> result) {
    final updatedOverrides = Map<String, List<BatchAssignmentModel>>.from(
      state.batchOverrides,
    );
    updatedOverrides[itemId] = result;
    emit(state.copyWith(batchOverrides: updatedOverrides));
  }

  Future<bool> registerPayment({
    required String? customerId,
    required String? creditId,
    required double amount,
    required String accountId,
    required String orderId,
    required String notes,
    required String? shiftId,
  }) async {
    emit(state.copyWith(isSaving: true));
    final result = await registerCreditPaymentUc(
      RegisterCreditPaymentParams(
        customerId: customerId,
        creditId: creditId,
        amount: amount,
        accountId: accountId,
        orderId: orderId,
        notes: notes,
        shiftId: shiftId,
      ),
    );

    return result.fold(
      (failure) {
        emit(state.copyWith(isSaving: false, errorMessage: failure.message));
        return false;
      },
      (_) {
        emit(state.copyWith(isSaving: false, errorMessage: null));
        return true;
      },
    );
  }

  Future<bool> saveChanges({
    required String? notesOverride,
    required String manualCustomerName,
    required double pointsToSolesRatio,
  }) async {
    if (state.order == null) return false;

    emit(state.copyWith(isSaving: true));

    final customerNameToSave =
        state.selectedCustomerId != null
            ? null
            : (manualCustomerName.trim().isEmpty
                ? null
                : manualCustomerName.trim());

    final result = await saveOrderChangesUc(
      SaveOrderChangesParams(
        orderId: state.order!.id,
        originalStatus: state.order!.status,
        newStatus: state.currentStatus,
        paymentMethod: state.paymentMethod,
        selectedCustomerId: state.selectedCustomerId,
        customerNameToSave: customerNameToSave,
        items: state.items,
        pointsUsed: state.pointsUsed,
        pointsEarned: state.pointsEarned,
        totalAmount: calculateOrderFinalAmount(pointsToSolesRatio),
        totalProfit: calculateOrderTotalProfit(),
        batchOverrides: state.batchOverrides,
        notesOverride: notesOverride,
        currentProfileId: null, // Default
      ),
    );

    return result.fold(
      (failure) {
        emit(state.copyWith(isSaving: false, errorMessage: failure.message));
        return false;
      },
      (_) {
        emit(state.copyWith(isSaving: false, wasModified: true));
        return true;
      },
    );
  }

  bool isCompleted() {
    return state.currentStatus.toUpperCase() == 'COMPLETED';
  }

  bool canToggleEdit() {
    final s = state.currentStatus.toUpperCase();
    return s != 'CANCELLED' && s != 'COMPLETED' && s != 'RETURNED';
  }

  Future<List<BatchAssignmentModel>> fetchAvailableBatches(
    String variantId,
    String warehouseId,
  ) async {
    try {
      final result = await _fetchBatchesUc(variantId, warehouseId);
      return await result.fold((failure) {
        LoggerService.e(
          'Error al obtener lotes disponibles para variante $variantId',
          tag: 'ORDER_DETAIL_CUBIT',
          error: failure.message,
        );
        return [];
      }, (batches) => batches);
    } catch (e, st) {
      LoggerService.e(
        'Excepción al obtener lotes para variante $variantId',
        tag: 'ORDER_DETAIL_CUBIT',
        error: e,
        stackTrace: st,
      );
      return [];
    }
  }

  Future<bool> processReturn(String? notes) async {
    if (state.order == null) return false;

    emit(state.copyWith(isReturning: true, errorMessage: null));

    final result = await processReturnUc(
      ProcessReturnParams(
        orderId: state.order!.id,
        items: state.items,
        currentProfileId: null,
        notesOverride: notes,
      ),
    );

    return result.fold(
      (failure) {
        LoggerService.e(
          'Error al procesar devolución',
          tag: 'ORDER_DETAIL_CUBIT',
          error: failure.message,
        );
        emit(state.copyWith(isReturning: false, errorMessage: failure.message));
        return false;
      },
      (_) {
        emit(
          state.copyWith(
            isReturning: false,
            currentStatus: 'RETURNED',
            wasModified: true,
          ),
        );
        return true;
      },
    );
  }
}
