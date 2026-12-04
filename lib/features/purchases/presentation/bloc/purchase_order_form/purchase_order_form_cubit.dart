import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/features/financial/data/models/financial_account_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/purchases/data/services/purchase_order_draft_service.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/create_purchase_order_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_order_items_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_active_cash_shift_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_form_catalogs_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_supplier_credit_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_purchase_order_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_order_form/purchase_order_form_state.dart';

class _DraftData {
  final List<InventoryEntryItemEntity> items;
  final String? supplierId;
  final String? warehouseId;
  final bool isRestored;

  const _DraftData({
    this.items = const [],
    this.supplierId,
    this.warehouseId,
    this.isRestored = false,
  });
}

@injectable
class PurchaseOrderFormCubit extends Cubit<PurchaseOrderFormState> {
  static const String _tag = 'PurchaseOrderFormCubit';

  final CreatePurchaseOrderUseCase createPurchaseOrderUseCase;
  final UpdatePurchaseOrderUseCase updatePurchaseOrderUseCase;
  final GetPurchaseOrderByIdUseCase getPurchaseOrderByIdUseCase;
  final FetchPurchaseOrderItemsUseCase fetchPurchaseOrderItemsUseCase;
  final GetActiveCashShiftUseCase getActiveCashShiftUseCase;
  final GetPurchaseOrderFormCatalogsUseCase getPurchaseOrderFormCatalogsUseCase;
  final GetSupplierCreditUseCase getSupplierCreditUseCase;
  final PurchaseOrderDraftService _draftService;

  Timer? _draftTimer;
  String? _pendingIdempotencyKey;

  PurchaseOrderFormCubit({
    required this.createPurchaseOrderUseCase,
    required this.updatePurchaseOrderUseCase,
    required this.getPurchaseOrderByIdUseCase,
    required this.fetchPurchaseOrderItemsUseCase,
    required this.getActiveCashShiftUseCase,
    required this.getPurchaseOrderFormCatalogsUseCase,
    required this.getSupplierCreditUseCase,
    PurchaseOrderDraftService? draftService,
  }) : _draftService = draftService ?? sl<PurchaseOrderDraftService>(),
       super(PurchaseOrderFormInitial());

  void _invalidateIdempotencyKey() {
    _pendingIdempotencyKey = null;
  }

  Future<void> initForm({bool forceReload = false, String? editOrderId}) async {
    if (editOrderId == null &&
        !forceReload &&
        state is PurchaseOrderFormLoaded) {
      final loaded = state as PurchaseOrderFormLoaded;
      if (loaded.suppliers.isNotEmpty || loaded.warehouses.isNotEmpty) {
        return;
      }
    }

    final cachedData = getPurchaseOrderFormCatalogsUseCase.getCached();

    if (cachedData != null && editOrderId == null) {
      final parsed = _parseCatalogs(cachedData);
      final draft = await _loadDraft();
      if (isClosed) return;

      emit(
        PurchaseOrderFormLoaded(
          suppliers: parsed['suppliers'] as List<Map<String, dynamic>>,
          warehouses: parsed['warehouses'] as List<WarehouseModel>,
          accounts: parsed['accounts'] as List<FinancialAccountModel>,
          activeShiftsByAccount:
              parsed['activeShiftsByAccount'] as Map<String, String>,
          items: draft.items,
          selectedSupplierId: draft.supplierId,
          selectedWarehouseId: draft.warehouseId,
          isDraftRestored: draft.isRestored,
          isBackgroundLoading: true,
        ),
      );

      if (draft.supplierId != null) {
        _fetchSupplierCreditIfNeeded(draft.supplierId!);
      }

      _revalidateCatalogsInBackground(forceReload);
      return;
    }

    emit(const PurchaseOrderFormLoading());

    try {
      final catalogsResult = await getPurchaseOrderFormCatalogsUseCase(
        forceRefresh: forceReload,
      );
      if (isClosed) return;

      await catalogsResult.fold(
        (failure) async {
          LoggerService.e(
            'Error al cargar catálogos en initForm: ${failure.message}',
            tag: _tag,
          );
          emit(
            PurchaseOrderFormLoaded(
              suppliers: const [],
              warehouses: const [],
              accounts: const [],
              errorMessage: failure.message,
            ),
          );
        },
        (data) async {
          final parsed = _parseCatalogs(data);
          final suppliers = parsed['suppliers'] as List<Map<String, dynamic>>;
          final warehouses = parsed['warehouses'] as List<WarehouseModel>;
          final accounts = parsed['accounts'] as List<FinancialAccountModel>;
          final activeShiftsByAccount =
              parsed['activeShiftsByAccount'] as Map<String, String>;

          if (editOrderId != null) {
            final orderRes = await getPurchaseOrderByIdUseCase(editOrderId);
            if (isClosed) return;

            Map<String, dynamic>? orderData;
            String? orderError;
            orderRes.fold((f) => orderError = f.message, (d) => orderData = d);

            if (orderError != null || orderData == null) {
              emit(
                PurchaseOrderFormLoaded(
                  suppliers: suppliers,
                  warehouses: warehouses,
                  accounts: accounts,
                  errorMessage:
                      orderError ??
                      'No se encontró la orden de compra a editar.',
                ),
              );
              return;
            }

            final status = orderData!['status']?.toString().toUpperCase();
            final amountPaid =
                (orderData!['amount_paid'] as num?)?.toDouble() ?? 0.0;
            if (status != 'PENDING' || amountPaid > 0) {
              emit(
                PurchaseOrderFormLoaded(
                  suppliers: suppliers,
                  warehouses: warehouses,
                  accounts: accounts,
                  errorMessage:
                      'Solo se pueden editar órdenes en estado PENDIENTE y sin pagos registrados.',
                ),
              );
              return;
            }

            final itemsRes = await fetchPurchaseOrderItemsUseCase(editOrderId);
            if (isClosed) return;

            List<PurchaseOrderItemEntity> fetchedItems = [];
            String? itemsError;
            itemsRes.fold(
              (f) => itemsError = f.message,
              (its) => fetchedItems = its,
            );

            if (itemsError != null) {
              emit(
                PurchaseOrderFormLoaded(
                  suppliers: suppliers,
                  warehouses: warehouses,
                  accounts: accounts,
                  errorMessage: itemsError,
                ),
              );
              return;
            }

            final hasReceived = fetchedItems.any((i) => i.quantityReceived > 0);
            if (hasReceived) {
              emit(
                PurchaseOrderFormLoaded(
                  suppliers: suppliers,
                  warehouses: warehouses,
                  accounts: accounts,
                  errorMessage:
                      'No se puede editar una orden que ya tiene mercadería recibida.',
                ),
              );
              return;
            }

            final convertedItems =
                fetchedItems.map((e) {
                  return InventoryEntryItemEntity(
                    productId: e.productId,
                    variantId: e.variantId,
                    productName: e.productName ?? 'Producto',
                    variantLabel: e.variantAttrs,
                    imageUrl: e.imageUrl,
                    batchNumber: e.batchNumber,
                    usesBatches: e.usesBatches,
                    expiryDate: e.expiryDate,
                    unitCost: e.unitCost,
                    quantity: e.quantityOrdered,
                  );
                }).toList();

            final supplierId = orderData!['supplier_id'] as String?;
            final warehouseId = orderData!['warehouse_id'] as String?;
            final paymentMethod =
                orderData!['payment_method'] as String? ?? 'EFECTIVO';
            final paymentStatus =
                orderData!['payment_status'] as String? ?? 'PENDING';
            final docType = orderData!['document_type'] as String? ?? 'NINGUNO';
            final docNumber = orderData!['document_number'] as String? ?? '';
            final notes = orderData!['notes'] as String? ?? '';
            final dueDate =
                orderData!['due_date'] != null
                    ? DateTime.tryParse(orderData!['due_date'].toString())
                    : null;
            final docDate =
                orderData!['document_date'] != null
                    ? DateTime.tryParse(orderData!['document_date'].toString())
                    : null;
            final currencyCode =
                (orderData!['currency_code'] as String? ?? 'PEN').toUpperCase();
            final exchangeRate =
                (orderData!['exchange_rate'] as num?)?.toDouble() ?? 1.0;

            emit(
              PurchaseOrderFormLoaded(
                suppliers: suppliers,
                warehouses: warehouses,
                accounts: accounts,
                activeShiftsByAccount: activeShiftsByAccount,
                items: convertedItems,
                selectedSupplierId: supplierId,
                selectedWarehouseId: warehouseId,
                paymentMode: paymentMethod,
                paymentStatus: paymentStatus,
                documentType: docType,
                documentNumber: docNumber,
                notes: notes,
                dueDate: dueDate,
                documentDate: docDate,
                currencyCode: currencyCode,
                exchangeRate: exchangeRate,
                editOrderId: editOrderId,
                isDraftRestored: false,
              ),
            );

            if (supplierId != null) {
              _fetchSupplierCreditIfNeeded(supplierId);
            }
            return;
          }

          final draft = await _loadDraft();
          if (isClosed) return;

          emit(
            PurchaseOrderFormLoaded(
              suppliers: suppliers,
              warehouses: warehouses,
              accounts: accounts,
              activeShiftsByAccount: activeShiftsByAccount,
              items: draft.items,
              selectedSupplierId: draft.supplierId,
              selectedWarehouseId: draft.warehouseId,
              isDraftRestored: draft.isRestored,
            ),
          );

          if (draft.supplierId != null) {
            _fetchSupplierCreditIfNeeded(draft.supplierId!);
          }
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en initForm',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (!isClosed) {
        emit(
          PurchaseOrderFormLoaded(
            suppliers: const [],
            warehouses: const [],
            accounts: const [],
            errorMessage: 'Error inesperado al cargar catálogos: $e',
          ),
        );
      }
    }
  }

  Map<String, dynamic> _parseCatalogs(Map<String, dynamic> data) {
    return {
      'suppliers': data['suppliers'] as List<Map<String, dynamic>>? ?? [],
      'warehouses': data['warehouses'] as List<WarehouseModel>? ?? [],
      'accounts': data['accounts'] as List<FinancialAccountModel>? ?? [],
      'activeShiftsByAccount':
          data['activeShiftsByAccount'] as Map<String, String>? ?? {},
    };
  }

  Future<_DraftData> _loadDraft() async {
    final draftData = await _draftService.loadDraft();
    if (draftData == null) return const _DraftData();
    try {
      final initialSupplier = draftData['supplierId'] as String?;
      final initialWarehouse = draftData['warehouseId'] as String?;
      final initialItems = <InventoryEntryItemEntity>[];
      if (draftData['items'] != null) {
        final rawItems = draftData['items'] as List;
        for (final raw in rawItems) {
          final e = Map<String, dynamic>.from(raw as Map);
          initialItems.add(
            InventoryEntryItemEntity(
              productId: e['productId'] as String,
              variantId: e['variantId'] as String,
              productName: e['productName'] as String,
              variantLabel: e['variantLabel'] as String? ?? '',
              imageUrl: (e['imageUrl'] ?? e['image_url']) as String?,
              batchNumber: e['batchNumber'] as String? ?? 'DEFAULT',
              usesBatches: e['usesBatches'] as bool? ?? false,
              expiryDate:
                  e['expiryDate'] != null
                      ? DateTime.tryParse(e['expiryDate'].toString())
                      : null,
              unitCost: (e['unitCost'] as num?)?.toDouble() ?? 0.0,
              quantity: (e['quantity'] as num?)?.toDouble() ?? 0.0,
            ),
          );
        }
      }
      final isRestored =
          initialItems.isNotEmpty ||
          initialSupplier != null ||
          initialWarehouse != null;
      return _DraftData(
        items: initialItems,
        supplierId: initialSupplier,
        warehouseId: initialWarehouse,
        isRestored: isRestored,
      );
    } catch (e, st) {
      LoggerService.w(
        'Error decodificando borrador de OC; limpiando.',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      await _draftService.clearDraft();
      return const _DraftData();
    }
  }

  Future<void> _revalidateCatalogsInBackground(bool forceRefresh) async {
    try {
      final catalogsResult = await getPurchaseOrderFormCatalogsUseCase(
        forceRefresh: forceRefresh,
      );
      if (isClosed) return;
      catalogsResult.fold(
        (failure) {
          LoggerService.w(
            'Revalidación silenciosa de catálogos OC falló: ${failure.message}',
            tag: _tag,
          );
          if (state is PurchaseOrderFormLoaded) {
            emit(
              (state as PurchaseOrderFormLoaded).copyWith(
                isBackgroundLoading: false,
              ),
            );
          }
        },
        (data) {
          if (state is PurchaseOrderFormLoaded) {
            final parsed = _parseCatalogs(data);
            emit(
              (state as PurchaseOrderFormLoaded).copyWith(
                suppliers: parsed['suppliers'] as List<Map<String, dynamic>>,
                warehouses: parsed['warehouses'] as List<WarehouseModel>,
                accounts: parsed['accounts'] as List<FinancialAccountModel>,
                activeShiftsByAccount:
                    parsed['activeShiftsByAccount'] as Map<String, String>,
                isBackgroundLoading: false,
              ),
            );
          }
        },
      );
    } catch (e, st) {
      LoggerService.w(
        'Excepción en revalidación de catálogos OC',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (!isClosed && state is PurchaseOrderFormLoaded) {
        emit(
          (state as PurchaseOrderFormLoaded).copyWith(
            isBackgroundLoading: false,
          ),
        );
      }
    }
  }

  Future<void> _fetchSupplierCreditIfNeeded(String supplierId) async {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;
    if (currentState.supplierCreditsBySupplierId.containsKey(supplierId)) {
      return;
    }

    try {
      final res = await getSupplierCreditUseCase(supplierId);
      if (isClosed) return;
      res.fold(
        (failure) {
          LoggerService.w(
            'Error cargando crédito de proveedor $supplierId: ${failure.message}',
            tag: _tag,
          );
        },
        (creditData) {
          final updatedState = state;
          if (updatedState is PurchaseOrderFormLoaded) {
            final newCreditsMap = Map<String, Map<String, dynamic>>.from(
              updatedState.supplierCreditsBySupplierId,
            );
            newCreditsMap[supplierId] = creditData ?? const {};
            emit(
              updatedState.copyWith(supplierCreditsBySupplierId: newCreditsMap),
            );
          }
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado al consultar crédito en _fetchSupplierCreditIfNeeded',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
  }

  void _scheduleDraftSave() {
    final currentState = state;
    if (currentState is PurchaseOrderFormLoaded && currentState.isEditing) {
      return;
    }
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), _saveDraft);
  }

  Future<void> _saveDraft() async {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    await _draftService.saveDraft({
      'supplierId': currentState.selectedSupplierId,
      'warehouseId': currentState.selectedWarehouseId,
      'items':
          currentState.items
              .map(
                (i) => {
                  'productId': i.productId,
                  'variantId': i.variantId,
                  'productName': i.productName,
                  'variantLabel': i.variantLabel,
                  'imageUrl': i.imageUrl,
                  'batchNumber': i.batchNumber,
                  'usesBatches': i.usesBatches,
                  'expiryDate': i.expiryDate?.toIso8601String(),
                  'unitCost': i.unitCost,
                  'quantity': i.quantity,
                },
              )
              .toList(),
    });
  }

  Future<void> clearDraft() async {
    _draftTimer?.cancel();
    _invalidateIdempotencyKey();
    await _draftService.clearDraft();
  }

  void updateField({
    String? supplierId,
    String? warehouseId,
    DateTime? dueDate,
    DateTime? documentDate,
    String? documentType,
    String? paymentMode,
    String? paymentStatus,
    String? accountId,
    String? documentNumber,
    String? notes,
  }) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    _invalidateIdempotencyKey();
    final newState = currentState.copyWith(
      selectedSupplierId: supplierId,
      selectedWarehouseId: warehouseId,
      dueDate: dueDate,
      documentDate: documentDate,
      documentType: documentType,
      paymentMode: paymentMode,
      paymentStatus: paymentStatus,
      selectedAccountId: accountId,
      documentNumber: documentNumber,
      notes: notes,
    );

    emit(newState);

    if (supplierId != null && newState.selectedSupplierId != null) {
      _fetchSupplierCreditIfNeeded(newState.selectedSupplierId!);
    } else if ((paymentMode == 'CRÉDITO' || paymentStatus == 'PENDING') &&
        newState.selectedSupplierId != null) {
      _fetchSupplierCreditIfNeeded(newState.selectedSupplierId!);
    }

    if (supplierId != null || warehouseId != null) {
      _scheduleDraftSave();
    }
  }

  void clearDueDate() {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;
    _invalidateIdempotencyKey();
    emit(currentState.clearDueDate());
    _scheduleDraftSave();
  }

  void clearDocumentDate() {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;
    _invalidateIdempotencyKey();
    emit(currentState.clearDocumentDate());
    _scheduleDraftSave();
  }

  void addItem(InventoryEntryItemEntity item) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    _invalidateIdempotencyKey();
    final existingIndex = currentState.items.indexWhere(
      (i) => i.productId == item.productId && i.variantId == item.variantId,
    );

    final newItems = List<InventoryEntryItemEntity>.from(currentState.items);

    if (existingIndex >= 0) {
      final ex = newItems[existingIndex];
      newItems[existingIndex] = ex.copyWith(
        quantity: ex.quantity + item.quantity,
        unitCost: item.unitCost,
      );
    } else {
      newItems.add(item);
    }

    emit(currentState.copyWith(items: newItems));
    _scheduleDraftSave();
  }

  void removeItem(String productId, String variantId) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    _invalidateIdempotencyKey();
    final newItems =
        currentState.items
            .where(
              (i) => !(i.productId == productId && i.variantId == variantId),
            )
            .toList();

    emit(currentState.copyWith(items: newItems));
    _scheduleDraftSave();
  }

  void updateItemQuantity(String productId, String variantId, double qty) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    _invalidateIdempotencyKey();
    final newItems =
        currentState.items.map((i) {
          if (i.productId == productId && i.variantId == variantId) {
            return i.copyWith(quantity: qty);
          }
          return i;
        }).toList();

    emit(currentState.copyWith(items: newItems));
    _scheduleDraftSave();
  }

  void updateItemCost(String productId, String variantId, double cost) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;

    _invalidateIdempotencyKey();
    final newItems =
        currentState.items.map((i) {
          if (i.productId == productId && i.variantId == variantId) {
            return i.copyWith(unitCost: cost);
          }
          return i;
        }).toList();

    emit(currentState.copyWith(items: newItems));
    _scheduleDraftSave();
  }

  void setCurrency(String currencyCode, double suggestedRate) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;
    _invalidateIdempotencyKey();
    emit(
      currentState.copyWith(
        currencyCode: currencyCode.toUpperCase(),
        exchangeRate: suggestedRate > 0 ? suggestedRate : 1.0,
      ),
    );
    _scheduleDraftSave();
  }

  void setExchangeRate(double rate) {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded) return;
    _invalidateIdempotencyKey();
    emit(currentState.copyWith(exchangeRate: rate > 0 ? rate : 1.0));
    _scheduleDraftSave();
  }

  Future<void> submitOrder() async {
    final currentState = state;
    if (currentState is! PurchaseOrderFormLoaded ||
        !currentState.isValid ||
        currentState.isSaving) {
      return;
    }

    final loadingState = currentState.clearError().copyWith(isSaving: true);
    emit(loadingState);

    try {
      final supplier = loadingState.suppliers.firstWhere(
        (s) => s['id'] == loadingState.selectedSupplierId,
      );

      if (loadingState.isEditing) {
        final updateResult = await updatePurchaseOrderUseCase(
          orderId: loadingState.editOrderId!,
          supplierId: loadingState.selectedSupplierId!,
          supplierName: supplier['name'] as String,
          warehouseId: loadingState.selectedWarehouseId!,
          items: loadingState.items,
          totalAmount: loadingState.totalAmount,
          paymentMode: loadingState.paymentMode,
          paymentStatus: loadingState.paymentStatus,
          dueDate: loadingState.dueDate,
          documentDate: loadingState.documentDate,
          documentType: loadingState.documentType,
          documentNumber: loadingState.documentNumber.trim(),
          notes: loadingState.notes.trim(),
        );

        if (isClosed) return;
        await updateResult.fold(
          (failure) async {
            LoggerService.w(
              'Error al actualizar orden en submitOrder: ${failure.message}',
              tag: _tag,
            );
            emit(
              loadingState.copyWith(
                isSaving: false,
                errorMessage:
                    'Error al actualizar la orden: ${failure.message}',
              ),
            );
          },
          (_) async {
            emit(PurchaseOrderFormSuccess());
          },
        );
        return;
      }

      _pendingIdempotencyKey ??= _generateUuidV4();
      String? activeShiftId;
      if (loadingState.paymentStatus == 'PAID' &&
          loadingState.selectedAccountId != null) {
        activeShiftId =
            loadingState.activeShiftsByAccount[loadingState.selectedAccountId];
      }

      final result = await createPurchaseOrderUseCase(
        supplierId: loadingState.selectedSupplierId!,
        supplierName: supplier['name'] as String,
        warehouseId: loadingState.selectedWarehouseId!,
        items: loadingState.items,
        totalAmount: loadingState.totalAmount,
        paymentMode: loadingState.paymentMode,
        paymentStatus: loadingState.paymentStatus,
        accountId: loadingState.selectedAccountId,
        activeShiftId: activeShiftId,
        dueDate: loadingState.dueDate,
        documentDate: loadingState.documentDate,
        documentType: loadingState.documentType,
        documentNumber: loadingState.documentNumber.trim(),
        notes: loadingState.notes.trim(),
        currencyCode: loadingState.currencyCode,
        exchangeRate: loadingState.exchangeRate,
        idempotencyKey: _pendingIdempotencyKey,
      );

      if (isClosed) return;
      await result.fold(
        (failure) async {
          LoggerService.w(
            'Error al crear orden en submitOrder: ${failure.message}',
            tag: _tag,
          );
          emit(
            loadingState.copyWith(
              isSaving: false,
              errorMessage: 'Error al guardar la orden: ${failure.message}',
            ),
          );
        },
        (_) async {
          _pendingIdempotencyKey = null;
          if (loadingState.paymentStatus == 'PAID') {
            TreasurySyncService.instance.notifyFinancialChange();
          }
          await clearDraft();
          if (!isClosed) {
            emit(PurchaseOrderFormSuccess());
          }
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado al ejecutar submitOrder',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (!isClosed) {
        emit(
          loadingState.copyWith(
            isSaving: false,
            errorMessage: 'Error inesperado: $e',
          ),
        );
      }
    }
  }

  void clearError() {
    final currentState = state;
    if (currentState is PurchaseOrderFormLoaded) {
      emit(currentState.clearError());
    }
  }

  @override
  Future<void> close() {
    _draftTimer?.cancel();
    return super.close();
  }

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }
}
