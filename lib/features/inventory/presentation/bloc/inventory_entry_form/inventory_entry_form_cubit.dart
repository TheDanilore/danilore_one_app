import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_financial_accounts_usecase.dart';
import 'package:danilore_one_app/features/inventory/data/cache/entry_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_entry_catalog_cache.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_entry_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/create_inventory_entry_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_open_cash_shifts_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/validators/inventory_entry_validator.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entry_form/inventory_entry_form_state.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_purchase_order_items_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_active_suppliers_uc.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_purchase_order_by_id_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/utils/purchase_cache_sync_helper.dart';

@injectable
class InventoryEntryFormCubit extends Cubit<InventoryEntryFormState> {
  static const String _tag = 'InventoryEntryFormCubit';

  final GetActiveWarehousesUseCase getActiveWarehouses;
  final GetActiveSuppliersUseCase getActiveSuppliers;
  final GetFinancialAccountsUseCase getActiveAccounts;
  final CreateInventoryEntryUseCase createInventoryEntry;
  final GetPurchaseOrderByIdUseCase getPurchaseOrderById;
  final GetOpenCashShiftsUseCase getOpenCashShifts;
  final FetchPurchaseOrderItemsUseCase fetchPurchaseOrderItems;
  final InventoryEntryDraftService draftService;

  Timer? _draftTimer;
  String? _pendingIdempotencyKey;

  InventoryEntryFormCubit({
    required this.getActiveWarehouses,
    required this.getActiveSuppliers,
    required this.getActiveAccounts,
    required this.createInventoryEntry,
    required this.getPurchaseOrderById,
    GetOpenCashShiftsUseCase? getOpenCashShifts,
    FetchPurchaseOrderItemsUseCase? fetchPurchaseOrderItems,
    InventoryEntryDraftService? draftService,
  }) : getOpenCashShifts = getOpenCashShifts ?? sl<GetOpenCashShiftsUseCase>(),
       fetchPurchaseOrderItems =
           fetchPurchaseOrderItems ?? sl<FetchPurchaseOrderItemsUseCase>(),
       draftService = draftService ?? sl<InventoryEntryDraftService>(),
       super(const InventoryEntryFormState());

  @override
  Future<void> close() {
    _draftTimer?.cancel();
    return super.close();
  }

  Future<void> init({
    String? purchaseOrderId,
    List<InventoryEntryItemEntity>? prefillItems,
    String? prefillSupplierId,
    String? prefillWarehouseId,
    String? prefillDocumentType,
    String? prefillDocumentNumber,
    DateTime? prefillDocumentDate,
  }) async {
    // ── Política Zero-Shimmer (Cache-First / Stale-While-Revalidate) ─────────
    final hasCachedCatalogs =
        state.warehouses.isNotEmpty && state.accounts.isNotEmpty;
    final isSameContext = state.purchaseOrderId == purchaseOrderId;

    if (hasCachedCatalogs && isSameContext) {
      await refreshCashShifts();
      return;
    }

    // 1. Hidratación instantánea desde caché L1 en memoria (0ms)
    final l1Cache = InventoryEntryCatalogCache.instance.getCached();
    if (l1Cache != null) {
      final initialWarehouseId = _resolveInitialWarehouseId(
        l1Cache.warehouses,
        prefillWarehouseId ?? state.selectedWarehouseId,
      );
      final initialAccountId = _resolveInitialAccountId(
        l1Cache.accounts,
        state.selectedAccountId,
      );
      final initialActiveShiftId =
          initialAccountId != null
              ? l1Cache.activeShiftsByAccount[initialAccountId]
              : null;

      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: '',
          shiftsLoadFailed: false,
          purchaseOrderId: purchaseOrderId,
          warehouses: l1Cache.warehouses,
          suppliers: l1Cache.suppliers,
          accounts: l1Cache.accounts,
          activeShiftsByAccount: l1Cache.activeShiftsByAccount,
          selectedWarehouseId: initialWarehouseId,
          selectedAccountId: initialAccountId,
          activeShiftId: initialActiveShiftId,
          selectedSupplierId: prefillSupplierId ?? state.selectedSupplierId,
          documentType: prefillDocumentType ?? state.documentType,
          documentNumber: prefillDocumentNumber ?? state.documentNumber,
          documentDate: prefillDocumentDate ?? state.documentDate,
        ),
      );

      await _loadInitialItems(purchaseOrderId, prefillItems);
      _revalidateCatalogsSilently();
      return;
    }

    // 2. Cold Start absoluto
    emit(
      state.copyWith(
        isLoading: true,
        errorMessage: '',
        shiftsLoadFailed: false,
        purchaseOrderId: purchaseOrderId,
        selectedSupplierId: prefillSupplierId ?? state.selectedSupplierId,
        selectedWarehouseId: prefillWarehouseId ?? state.selectedWarehouseId,
        documentType: prefillDocumentType ?? state.documentType,
        documentNumber: prefillDocumentNumber ?? state.documentNumber,
        documentDate: prefillDocumentDate ?? state.documentDate,
      ),
    );

    try {
      final loaded = await _fetchAllCatalogs();
      if (isClosed) return;

      InventoryEntryCatalogCache.instance.put(
        warehouses: loaded.warehouses,
        suppliers: loaded.suppliers,
        accounts: loaded.accounts,
        activeShiftsByAccount: loaded.activeShiftsByAccount,
      );

      final initialWarehouseId = _resolveInitialWarehouseId(
        loaded.warehouses,
        prefillWarehouseId ?? state.selectedWarehouseId,
      );
      final initialAccountId = _resolveInitialAccountId(
        loaded.accounts,
        state.selectedAccountId,
      );
      final initialActiveShiftId =
          initialAccountId != null
              ? loaded.activeShiftsByAccount[initialAccountId]
              : null;

      emit(
        state.copyWith(
          warehouses: loaded.warehouses,
          suppliers: loaded.suppliers,
          accounts: loaded.accounts,
          activeShiftsByAccount: loaded.activeShiftsByAccount,
          shiftsLoadFailed: loaded.shiftsLoadFailed,
          selectedWarehouseId: initialWarehouseId,
          selectedAccountId: initialAccountId,
          activeShiftId: initialActiveShiftId,
        ),
      );

      await _loadInitialItems(purchaseOrderId, prefillItems);
    } catch (e, st) {
      LoggerService.e(
        'Error en init de formulario de entrada',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (!isClosed) {
        emit(state.copyWith(errorMessage: Failure.from(e).message));
      }
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isLoading: false));
      }
    }
  }

  Future<void> _loadInitialItems(
    String? purchaseOrderId,
    List<InventoryEntryItemEntity>? prefillItems,
  ) async {
    if (purchaseOrderId != null && purchaseOrderId.isNotEmpty) {
      await _loadFromPurchaseOrder(purchaseOrderId);
      if (prefillItems != null && prefillItems.isNotEmpty && !isClosed) {
        emit(state.copyWith(items: List.from(prefillItems)));
      }
    } else if (prefillItems != null && prefillItems.isNotEmpty) {
      emit(state.copyWith(items: List.from(prefillItems)));
    } else {
      await _loadDraft();
    }
  }

  String? _resolveInitialWarehouseId(
    List<WarehouseEntity> warehouses,
    String? current,
  ) {
    if (current != null) return current;
    if (warehouses.length == 1) return warehouses.first.id;
    return null;
  }

  String? _resolveInitialAccountId(
    List<FinancialAccountEntity> accounts,
    String? current,
  ) {
    if (current != null) return current;
    if (accounts.isEmpty) return null;
    final cashAccount = accounts.firstWhere(
      (a) => a.type.toUpperCase() == 'CAJA',
      orElse: () => accounts.first,
    );
    return cashAccount.id;
  }

  Future<
    ({
      List<WarehouseEntity> warehouses,
      List<SupplierEntity> suppliers,
      List<FinancialAccountEntity> accounts,
      Map<String, String> activeShiftsByAccount,
      bool shiftsLoadFailed,
    })
  >
  _fetchAllCatalogs() async {
    final futures = await Future.wait([
      getActiveWarehouses.call(),
      getActiveSuppliers.call(),
      getActiveAccounts.call(page: 0, pageSize: 100),
      getOpenCashShifts.call(),
    ]);

    final warehouses = futures[0] as List<WarehouseEntity>;
    final suppliersResult = futures[1] as Either<Failure, List<SupplierEntity>>;
    final suppliers = suppliersResult.fold((l) {
      LoggerService.w(
        'Error cargando proveedores en formulario: ${l.message}',
        tag: _tag,
      );
      return <SupplierEntity>[];
    }, (r) => r);

    final rawAccounts = futures[2] as List<FinancialAccountEntity>;
    final accounts = rawAccounts.where((a) => a.isActive).toList();

    final shiftsResult = futures[3] as Either<Failure, Map<String, String>>;
    bool shiftsFailed = false;
    final activeShiftsByAccount = shiftsResult.fold((l) {
      shiftsFailed = true;
      LoggerService.w(
        'Error consultando turnos de caja abiertos: ${l.message}',
        tag: _tag,
      );
      return <String, String>{};
    }, (r) => r);

    return (
      warehouses: warehouses,
      suppliers: suppliers,
      accounts: accounts,
      activeShiftsByAccount: activeShiftsByAccount,
      shiftsLoadFailed: shiftsFailed,
    );
  }

  Future<void> _revalidateCatalogsSilently() async {
    try {
      final loaded = await _fetchAllCatalogs();
      if (isClosed) return;

      InventoryEntryCatalogCache.instance.put(
        warehouses: loaded.warehouses,
        suppliers: loaded.suppliers,
        accounts: loaded.accounts,
        activeShiftsByAccount: loaded.activeShiftsByAccount,
      );

      final shiftId =
          state.selectedAccountId != null
              ? loaded.activeShiftsByAccount[state.selectedAccountId]
              : null;

      emit(
        state.copyWith(
          warehouses: loaded.warehouses,
          suppliers: loaded.suppliers,
          accounts: loaded.accounts,
          activeShiftsByAccount: loaded.activeShiftsByAccount,
          shiftsLoadFailed: loaded.shiftsLoadFailed,
          activeShiftId: shiftId,
          clearActiveShiftId: shiftId == null,
        ),
      );
    } catch (e, st) {
      LoggerService.w(
        'Error en revalidación silenciosa de catálogos',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
  }

  void _invalidateIdempotencyKey() {
    _pendingIdempotencyKey = null;
  }

  void setWarehouse(String? id) {
    _invalidateIdempotencyKey();
    emit(state.copyWith(selectedWarehouseId: id));
    _scheduleSaveDraft();
  }

  void setSupplier(String? id) {
    _invalidateIdempotencyKey();
    emit(
      state.copyWith(
        selectedSupplierId: id,
        clearSelectedSupplierId: id == null,
      ),
    );
    _scheduleSaveDraft();
  }

  void setDocumentType(String type) {
    emit(state.copyWith(documentType: type));
    _scheduleSaveDraft();
  }

  void setDocumentNumber(String? num) {
    emit(state.copyWith(documentNumber: num, clearDocumentNumber: num == null));
    _scheduleSaveDraft();
  }

  void setDocumentDate(DateTime? date) {
    emit(state.copyWith(documentDate: date, clearDocumentDate: date == null));
    _scheduleSaveDraft();
  }

  void setPaymentMode(String mode) {
    _invalidateIdempotencyKey();
    emit(state.copyWith(paymentMode: mode));
    _scheduleSaveDraft();
  }

  void setAccount(String? id) {
    _invalidateIdempotencyKey();
    final shiftId = id != null ? state.activeShiftsByAccount[id] : null;
    emit(
      state.copyWith(
        selectedAccountId: id,
        activeShiftId: shiftId,
        clearSelectedAccountId: id == null,
        clearActiveShiftId: shiftId == null,
      ),
    );
    _scheduleSaveDraft();
  }

  void setActiveShiftId(String? id) {
    emit(state.copyWith(activeShiftId: id));
  }

  Future<void> refreshCashShifts() async {
    final result = await getOpenCashShifts.call();
    if (isClosed) return;

    result.fold(
      (failure) {
        LoggerService.w(
          'refreshCashShifts error: ${failure.message}',
          tag: _tag,
        );
        emit(state.copyWith(shiftsLoadFailed: true));
      },
      (shifts) {
        InventoryEntryCatalogCache.instance.updateShifts(shifts);
        final shiftId =
            state.selectedAccountId != null
                ? shifts[state.selectedAccountId]
                : null;
        emit(
          state.copyWith(
            activeShiftsByAccount: shifts,
            shiftsLoadFailed: false,
            activeShiftId: shiftId,
            clearActiveShiftId: shiftId == null,
          ),
        );
      },
    );
  }

  /// Maneja productos escaneados con deduplicación y asignación de lote/variante.
  bool handleScannedProduct({
    required ProductEntity product,
    ProductVariantEntity? variant,
  }) {
    final targetVariant = variant ?? product.defaultVariant;
    final existingIndex = state.items.indexWhere(
      (item) =>
          item.productId == product.id &&
          (targetVariant == null || item.variantId == targetVariant.id),
    );

    if (existingIndex != -1) {
      final currentItem = state.items[existingIndex];
      updateItemQuantity(existingIndex, currentItem.quantity + 1);
      return false;
    }

    final entryItem = InventoryEntryItemEntity(
      productId: product.id,
      productName: product.name,
      variantId: targetVariant?.id ?? product.id,
      variantLabel: targetVariant?.label ?? targetVariant?.sku ?? 'Estándar',
      usesBatches: product.usesBatches,
      quantity: 1.0,
      unitCost: targetVariant?.unitCost ?? 0.0,
      batchNumber: product.usesBatches ? '' : 'DEFAULT',
      expiryDate: null,
      imageUrl: product.primaryImageUrl,
    );
    addItem(entryItem);
    return true;
  }

  void addItem(InventoryEntryItemEntity item) {
    _invalidateIdempotencyKey();
    final newItems = List<InventoryEntryItemEntity>.from(state.items);
    final existingIndex = newItems.indexWhere(
      (i) => i.variantId == item.variantId && i.batchNumber == item.batchNumber,
    );
    if (existingIndex != -1) {
      newItems[existingIndex] = newItems[existingIndex].copyWith(
        quantity: newItems[existingIndex].quantity + item.quantity,
      );
    } else {
      newItems.add(item);
    }
    emit(state.copyWith(items: newItems));
    _scheduleSaveDraft();
  }

  void updateItemQuantity(int index, double newQty) {
    if (newQty <= 0 || index < 0 || index >= state.items.length) return;
    _invalidateIdempotencyKey();
    final newItems = List<InventoryEntryItemEntity>.from(state.items);
    newItems[index] = newItems[index].copyWith(quantity: newQty);
    emit(state.copyWith(items: newItems));
    _scheduleSaveDraft();
  }

  void updateItemCost(int index, double newCost) {
    if (newCost < 0 || index < 0 || index >= state.items.length) return;
    _invalidateIdempotencyKey();
    final newItems = List<InventoryEntryItemEntity>.from(state.items);
    newItems[index] = newItems[index].copyWith(unitCost: newCost);
    emit(state.copyWith(items: newItems));
    _scheduleSaveDraft();
  }

  void updateItemBatch(int index, String batchNumber, DateTime? expiryDate) {
    if (index < 0 || index >= state.items.length) return;
    _invalidateIdempotencyKey();
    final cleanBatch =
        batchNumber.trim().isEmpty ? 'DEFAULT' : batchNumber.trim();
    final newItems = List<InventoryEntryItemEntity>.from(state.items);
    newItems[index] = newItems[index].copyWith(
      batchNumber: cleanBatch,
      expiryDate: expiryDate,
      clearExpiryDate: expiryDate == null,
    );
    emit(state.copyWith(items: newItems));
    _scheduleSaveDraft();
  }

  void removeItem(int index) {
    if (index < 0 || index >= state.items.length) return;
    _invalidateIdempotencyKey();
    final newItems = List<InventoryEntryItemEntity>.from(state.items);
    newItems.removeAt(index);
    emit(state.copyWith(items: newItems));
    _scheduleSaveDraft();
  }

  bool validate(String activeShiftId) {
    final validationError = InventoryEntryValidator.validate(
      selectedWarehouseId: state.selectedWarehouseId,
      purchaseOrderId: state.purchaseOrderId,
      paymentMode: state.paymentMode,
      selectedAccountId: state.selectedAccountId,
      accounts: state.accounts,
      activeShiftsByAccount: state.activeShiftsByAccount,
      shiftsLoadFailed: state.shiftsLoadFailed,
      selectedSupplierId: state.selectedSupplierId,
      items: state.items,
    );

    if (validationError != null) {
      emit(state.copyWith(errorMessage: validationError));
      return false;
    }

    emit(state.copyWith(errorMessage: ''));
    return true;
  }

  Future<void> saveEntry(String notes) async {
    if (state.isSaving) return;
    emit(state.copyWith(errorMessage: '', isSaving: true));

    _pendingIdempotencyKey ??= _generateUuidV4();
    final warehouseId = state.selectedWarehouseId!;
    final isFromOrder =
        state.purchaseOrderId != null && state.purchaseOrderId!.isNotEmpty;
    final effectivePaymentMode =
        isFromOrder ? 'ORDEN_COMPRA' : state.paymentMode;
    final isCashPayment = !isFromOrder && effectivePaymentMode == 'CONTADO';

    final result = await createInventoryEntry.call(
      items: state.items,
      warehouseId: warehouseId,
      supplierId: state.selectedSupplierId,
      purchaseOrderId: state.purchaseOrderId,
      paymentMode: effectivePaymentMode,
      accountId: isCashPayment ? state.selectedAccountId : null,
      activeShiftId: isCashPayment ? state.activeShiftId : null,
      documentType: state.documentType,
      documentNumber: state.documentNumber,
      documentDate: state.documentDate,
      notes: notes,
      idempotencyKey: _pendingIdempotencyKey,
    );

    if (isClosed) return;

    await result.fold(
      (failure) async {
        LoggerService.e(
          'saveEntry failure: ${failure.message}',
          error: failure,
          tag: _tag,
        );
        emit(state.copyWith(errorMessage: failure.message, isSaving: false));
      },
      (_) async {
        _pendingIdempotencyKey = null;
        final savedItems = List<InventoryEntryItemEntity>.from(state.items);
        await clearDraft();

        // Invalidar cachés dependientes (saldos financieros, lotes y lista)
        InventoryEntryCatalogCache.instance.clear();
        for (final item in savedItems) {
          EntryProductCache.instance.invalidateBatch(
            item.variantId,
            warehouseId,
          );
        }
        if (isFromOrder) {
          PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
          if (sl.isRegistered<PurchaseOrdersRepository>()) {
            sl<PurchaseOrdersRepository>().invalidateCaches();
          }
        }
        if (sl.isRegistered<InventoryEntriesCubit>()) {
          unawaited(sl<InventoryEntriesCubit>().markDirtyAndReload());
        }
        if (isCashPayment) {
          TreasurySyncService.instance.notifyFinancialChange();
        }

        if (!isClosed) {
          emit(state.copyWith(isSaving: false, isSuccess: true));
        }
      },
    );
  }

  void _scheduleSaveDraft() {
    if (state.purchaseOrderId != null) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 500), _saveDraft);
  }

  Future<void> _saveDraft() async {
    if (state.purchaseOrderId != null) return;

    final itemsJson =
        state.items.map((e) {
          return {
            'product_id': e.productId,
            'product_name': e.productName,
            'variant_id': e.variantId,
            'variant_label': e.variantLabel,
            'image_url': e.imageUrl,
            'uses_batches': e.usesBatches,
            'quantity': e.quantity,
            'unit_cost': e.unitCost,
            'batch_number': e.batchNumber,
            'expiry_date': e.expiryDate?.toIso8601String(),
          };
        }).toList();

    await draftService.saveDraft({
      'warehouseId': state.selectedWarehouseId,
      'supplierId': state.selectedSupplierId,
      'documentType': state.documentType,
      'documentNumber': state.documentNumber,
      'documentDate': state.documentDate?.toIso8601String(),
      'paymentMode': state.paymentMode,
      'accountId': state.selectedAccountId,
      'items': itemsJson,
    });
  }

  Future<void> _loadDraft() async {
    if (state.purchaseOrderId != null) return;

    final draftData = await draftService.loadDraft();
    if (draftData == null || isClosed) return;

    try {
      final newItems = <InventoryEntryItemEntity>[];
      final itemsJson = draftData['items'] as List<dynamic>? ?? [];
      for (final itemJson in itemsJson) {
        newItems.add(
          InventoryEntryItemEntity(
            productId: itemJson['product_id'] as String? ?? '',
            productName: itemJson['product_name'] as String? ?? '—',
            variantId: itemJson['variant_id'] as String? ?? '',
            variantLabel: itemJson['variant_label'] as String? ?? '',
            imageUrl: itemJson['image_url'] as String?,
            usesBatches: itemJson['uses_batches'] as bool? ?? false,
            quantity: (itemJson['quantity'] as num).toDouble(),
            unitCost: (itemJson['unit_cost'] as num).toDouble(),
            batchNumber: itemJson['batch_number'] as String? ?? 'DEFAULT',
            expiryDate:
                itemJson['expiry_date'] != null
                    ? DateTime.tryParse(itemJson['expiry_date'] as String)
                    : null,
          ),
        );
      }

      emit(
        state.copyWith(
          selectedWarehouseId: draftData['warehouseId'] as String?,
          selectedSupplierId: draftData['supplierId'] as String?,
          documentType: (draftData['documentType'] as String?) ?? 'NINGUNO',
          documentNumber: draftData['documentNumber'] as String?,
          documentDate:
              draftData['documentDate'] != null
                  ? DateTime.tryParse(draftData['documentDate'] as String)
                  : null,
          paymentMode: (draftData['paymentMode'] as String?) ?? 'CONTADO',
          selectedAccountId: draftData['accountId'] as String?,
          items: newItems,
        ),
      );
    } catch (e, st) {
      LoggerService.w(
        'Error parseando items del borrador; descartando estado corrupto.',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      await clearDraft();
    }
  }

  Future<void> clearDraft() async {
    _draftTimer?.cancel();
    _invalidateIdempotencyKey();
    await draftService.clearDraft();
    if (!isClosed) {
      emit(state.copyWith(items: []));
    }
  }

  Future<void> _loadFromPurchaseOrder(String poId) async {
    try {
      final poRespEither = await getPurchaseOrderById.call(poId);
      final poResp = poRespEither.fold((l) {
        LoggerService.w(
          'getPurchaseOrderById failure: ${l.message}',
          tag: _tag,
        );
        return null;
      }, (r) => r);

      if (poResp == null || isClosed) return;

      final itemsResult = await fetchPurchaseOrderItems.call(poId);
      final loadedItems = <InventoryEntryItemEntity>[];

      itemsResult.fold(
        (failure) {
          LoggerService.w(
            'fetchOrderItems failure: ${failure.message}',
            tag: _tag,
          );
        },
        (items) {
          for (final i in items) {
            final remaining = i.quantityOrdered - i.quantityReceived;
            final qtyToUse = remaining > 0 ? remaining : i.quantityOrdered;
            loadedItems.add(
              InventoryEntryItemEntity(
                productId: i.productId,
                productName: i.productName ?? '—',
                variantId: i.variantId,
                variantLabel: i.variantAttrs,
                imageUrl: i.imageUrl,
                usesBatches: i.usesBatches,
                quantity: qtyToUse,
                unitCost: i.unitCost,
                batchNumber: i.batchNumber,
                expiryDate: i.expiryDate,
              ),
            );
          }
        },
      );

      final supId = poResp['supplier_id'] as String?;
      final whId = poResp['warehouse_id'] as String?;
      final docType = poResp['document_type'] as String?;
      final docNum = poResp['document_number'] as String?;
      final docDate =
          poResp['created_at'] != null
              ? DateTime.tryParse(poResp['created_at'] as String)
              : null;

      String? selectedWh = whId ?? state.selectedWarehouseId;
      if (selectedWh == null && state.warehouses.isNotEmpty) {
        selectedWh = state.warehouses.first.id;
      }

      if (!isClosed) {
        emit(
          state.copyWith(
            selectedSupplierId: supId ?? state.selectedSupplierId,
            selectedWarehouseId: selectedWh,
            documentType: docType ?? state.documentType,
            documentNumber: docNum ?? state.documentNumber,
            documentDate: docDate ?? state.documentDate,
            items: loadedItems.isNotEmpty ? loadedItems : state.items,
          ),
        );
      }
    } catch (e, st) {
      LoggerService.e(
        'Error cargando orden de compra $poId',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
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
