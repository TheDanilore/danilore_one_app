import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_model.dart';
import 'package:danilore_one_app/features/catalog/data/models/product_variant_model.dart';
import 'package:danilore_one_app/features/inventory/data/cache/exit_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/models/warehouse_model.dart';
import 'package:danilore_one_app/features/inventory/data/services/inventory_exit_draft_service.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/create_inventory_exit_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_active_warehouses_exits_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/usecases/get_batches_for_variant_usecase.dart';
import 'package:danilore_one_app/features/inventory/domain/validators/inventory_exit_validator.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exit_form/inventory_exit_form_state.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exits/inventory_exits_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/add_exit_product/exit_sheet_helpers.dart';

/// Resultado tipado al resolver un código de barras en Salidas (FEFO seguro).
sealed class ExitScanResolution {
  const ExitScanResolution();
}

final class ExitScanAutoAdded extends ExitScanResolution {
  final ExitItemUI item;
  const ExitScanAutoAdded(this.item);
}

final class ExitScanNeedsBatchSelection extends ExitScanResolution {
  final List<Map<String, dynamic>> batches;
  const ExitScanNeedsBatchSelection(this.batches);
}

final class ExitScanNoStock extends ExitScanResolution {
  const ExitScanNoStock();
}

final class ExitScanError extends ExitScanResolution {
  final String message;
  const ExitScanError(this.message);
}

@injectable
class InventoryExitFormCubit extends Cubit<InventoryExitFormState> {
  static const String _tag = 'InventoryExitFormCubit';

  final GetActiveWarehousesExitsUseCase getActiveWarehousesUseCase;
  final CreateInventoryExitUseCase createInventoryExitUseCase;
  final GetBatchesForVariantUseCase getBatchesForVariantUseCase;
  final InventoryExitDraftService _draftService;

  static List<WarehouseModel>? _cachedWarehouses;

  Timer? _draftDebounceTimer;
  String? _pendingIdempotencyKey;

  InventoryExitFormCubit({
    required this.getActiveWarehousesUseCase,
    required this.createInventoryExitUseCase,
    GetBatchesForVariantUseCase? getBatchesForVariantUseCase,
    InventoryExitDraftService? draftService,
  }) : getBatchesForVariantUseCase =
           getBatchesForVariantUseCase ?? sl<GetBatchesForVariantUseCase>(),
       _draftService = draftService ?? sl<InventoryExitDraftService>(),
       super(
         InventoryExitFormState(
           warehouses: _cachedWarehouses ?? const [],
           isLoading: _cachedWarehouses == null || _cachedWarehouses!.isEmpty,
         ),
       );

  Future<void> loadInitialData() async {
    if (state.warehouses.isNotEmpty) {
      if (state.selectedWarehouseId == null) {
        emit(
          state.copyWith(
            selectedWarehouseId: state.warehouses.first.id,
            isLoading: false,
            errorMessage: '',
            isSuccess: false,
          ),
        );
      }
      if (state.items.isEmpty) {
        await _loadDraft();
      }
      _revalidateWarehouses();
      return;
    }

    final hasCache = _cachedWarehouses != null && _cachedWarehouses!.isNotEmpty;
    if (hasCache) {
      final initialWarehouseId =
          state.selectedWarehouseId ?? _cachedWarehouses!.first.id;
      emit(
        state.copyWith(
          warehouses: _cachedWarehouses!,
          selectedWarehouseId: initialWarehouseId,
          isLoading: false,
          errorMessage: '',
          isSuccess: false,
        ),
      );
      if (state.items.isEmpty) {
        await _loadDraft();
      }
      _revalidateWarehouses();
      return;
    }

    emit(state.copyWith(isLoading: true, errorMessage: '', isSuccess: false));

    try {
      final warehousesData = await getActiveWarehousesUseCase.call();
      final warehouses =
          warehousesData
              .map((w) => WarehouseModel(id: w.id, name: w.name))
              .toList();
      _cachedWarehouses = warehouses;

      final initialWarehouseId =
          warehouses.isNotEmpty ? warehouses.first.id : null;

      if (isClosed) return;
      emit(
        state.copyWith(
          warehouses: warehouses,
          selectedWarehouseId: initialWarehouseId,
        ),
      );

      await _loadDraft();
      if (!isClosed) {
        emit(state.copyWith(isLoading: false));
      }
    } catch (e, st) {
      LoggerService.e(
        'Error cargando almacenes en formulario de salida',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            errorMessage: 'Error cargando almacenes: $e',
            isLoading: false,
          ),
        );
      }
    }
  }

  Future<void> _revalidateWarehouses() async {
    try {
      final warehousesData = await getActiveWarehousesUseCase.call();
      final fresh =
          warehousesData
              .map((w) => WarehouseModel(id: w.id, name: w.name))
              .toList();
      _cachedWarehouses = fresh;
      if (!isClosed) {
        emit(state.copyWith(warehouses: fresh));
      }
    } catch (e, st) {
      LoggerService.w(
        'Revalidación silenciosa de almacenes falló',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
    }
  }

  @override
  Future<void> close() {
    _draftDebounceTimer?.cancel();
    return super.close();
  }

  void _invalidateIdempotencyKey() {
    _pendingIdempotencyKey = null;
  }

  void _scheduleSaveDraft() {
    _draftDebounceTimer?.cancel();
    _draftDebounceTimer = Timer(const Duration(milliseconds: 400), _saveDraft);
  }

  void selectWarehouse(String? id) {
    if (id != null && id != state.selectedWarehouseId) {
      _invalidateIdempotencyKey();
      emit(
        state.copyWith(
          selectedWarehouseId: id,
          items: const [],
          errorMessage: '',
        ),
      );
      _scheduleSaveDraft();
    }
  }

  void selectReason(String reason) {
    if (reason != state.selectedReason) {
      _invalidateIdempotencyKey();
      emit(state.copyWith(selectedReason: reason, errorMessage: ''));
      _scheduleSaveDraft();
    }
  }

  void addItem(ExitItemUI newItem) {
    _invalidateIdempotencyKey();
    final newItems = List<ExitItemUI>.from(state.items);
    final existingIdx = newItems.indexWhere(
      (item) =>
          item.product.id == newItem.product.id &&
          item.variant.id == newItem.variant.id &&
          exitBatchKey(item.selectedBatch) ==
              exitBatchKey(newItem.selectedBatch),
    );
    if (existingIdx >= 0) {
      newItems[existingIdx] = newItems[existingIdx].copyWith(
        quantity: newItems[existingIdx].quantity + newItem.quantity,
      );
    } else {
      newItems.add(newItem);
    }
    emit(state.copyWith(items: newItems, errorMessage: ''));
    _scheduleSaveDraft();
  }

  void removeItem(int index) {
    if (index < 0 || index >= state.items.length) return;
    _invalidateIdempotencyKey();
    final newItems = List<ExitItemUI>.from(state.items)..removeAt(index);
    emit(state.copyWith(items: newItems, errorMessage: ''));
    _scheduleSaveDraft();
  }

  void updateQuantity(int index, double newQuantity) {
    if (newQuantity > 0 && index >= 0 && index < state.items.length) {
      _invalidateIdempotencyKey();
      final newItems = List<ExitItemUI>.from(state.items);
      newItems[index] = newItems[index].copyWith(quantity: newQuantity);
      emit(state.copyWith(items: newItems, errorMessage: ''));
      _scheduleSaveDraft();
    }
  }

  /// Resuelve el lote FEFO activo tras escanear una variante, evitando ítems sin lote.
  Future<ExitScanResolution> resolveScannedVariant(
    ProductModel product,
    ProductVariantModel variant,
  ) async {
    final warehouseId = state.selectedWarehouseId;
    if (warehouseId == null || warehouseId.isEmpty) {
      return const ExitScanError('Seleccione el almacén de origen primero.');
    }

    final result = await getBatchesForVariantUseCase.call(
      variant.id,
      warehouseId,
    );

    return result.fold((failure) => ExitScanError(failure.message), (batches) {
      final reservedByBatch = <String, double>{};
      for (final i in state.items) {
        final key = exitBatchKey(i.selectedBatch);
        if (key.isEmpty) continue;
        reservedByBatch[key] = (reservedByBatch[key] ?? 0.0) + i.quantity;
      }

      final selectable =
          batches.where((b) {
            final avail = (b['available_quantity'] as num?)?.toDouble() ?? 0;
            final reserved = reservedByBatch[exitBatchKey(b)] ?? 0.0;
            return avail - reserved > 0.0001;
          }).toList();

      if (selectable.isEmpty) {
        return const ExitScanNoStock();
      }

      // Ordenar FEFO: fecha de vencimiento más próxima primero
      selectable.sort((a, b) {
        final ea =
            a['expiry_date'] != null
                ? DateTime.tryParse(a['expiry_date'].toString())
                : null;
        final eb =
            b['expiry_date'] != null
                ? DateTime.tryParse(b['expiry_date'].toString())
                : null;
        if (ea == null && eb == null) {
          return (a['batch_number'] ?? '').toString().compareTo(
            (b['batch_number'] ?? '').toString(),
          );
        }
        if (ea == null) return 1;
        if (eb == null) return -1;
        return ea.compareTo(eb);
      });

      if (product.usesBatches && selectable.length > 1) {
        return ExitScanNeedsBatchSelection(selectable);
      }

      final chosenBatch = selectable.first;
      final avail =
          (chosenBatch['available_quantity'] as num?)?.toDouble() ?? 0.0;
      final reserved = reservedByBatch[exitBatchKey(chosenBatch)] ?? 0.0;
      final remaining = (avail - reserved).clamp(0.0, double.infinity);
      final qty = remaining >= 1.0 ? 1.0 : remaining;
      if (qty <= 0) {
        return const ExitScanNoStock();
      }

      final unitCost =
          (variant.unitCost != null && variant.unitCost! > 0)
              ? variant.unitCost!
              : (product.defaultVariant?.unitCost ?? 0.0);

      final exitItem = ExitItemUI(
        product: product,
        variant: variant,
        selectedBatch: chosenBatch,
        quantity: qty,
        unitCost: unitCost,
      );
      addItem(exitItem);
      return ExitScanAutoAdded(exitItem);
    });
  }

  Future<void> saveExit(String? notes) async {
    final validationError = InventoryExitValidator.validate(
      selectedWarehouseId: state.selectedWarehouseId,
      selectedReason: state.selectedReason,
      items: state.items,
    );
    if (validationError != null) {
      emit(state.copyWith(errorMessage: validationError));
      return;
    }

    _pendingIdempotencyKey ??= _generateUuidV4();
    emit(state.copyWith(isSaving: true, errorMessage: '', isSuccess: false));

    final warehouseId = state.selectedWarehouseId!;
    final itemsData =
        state.items.map((item) {
          final batch = item.selectedBatch!;
          return {
            'batch_id': batch['id'],
            'batch_number': batch['batch_number'] ?? 'DEFAULT',
            'quantity': item.quantity,
            'variant_id': item.variant.id,
            'product_id': item.product.id,
            'unit_cost': item.unitCost,
            'total_cost': item.totalCost,
            'product_name': item.product.name,
          };
        }).toList();

    final result = await createInventoryExitUseCase.call(
      warehouseId: warehouseId,
      reason: state.selectedReason,
      notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
      createdByProfileId: null,
      items: itemsData,
      idempotencyKey: _pendingIdempotencyKey,
    );

    if (isClosed) return;

    await result.fold(
      (failure) async {
        LoggerService.w(
          'Error al guardar salida de inventario: ${failure.message}',
          tag: _tag,
        );
        emit(state.copyWith(isSaving: false, errorMessage: failure.message));
      },
      (_) async {
        _pendingIdempotencyKey = null;
        ExitProductCache.instance.invalidateWarehouseBatches(warehouseId);
        InventoryExitsCubit.invalidateCache();
        await clearDraft();
        if (!isClosed) {
          emit(state.copyWith(isSaving: false, isSuccess: true));
        }
      },
    );
  }

  Future<void> clearDraft() async {
    _draftDebounceTimer?.cancel();
    _invalidateIdempotencyKey();
    if (!isClosed) {
      emit(state.copyWith(items: const [], errorMessage: ''));
    }
    await _draftService.clearDraft();
  }

  Future<void> _saveDraft() async {
    final itemsJson = state.items.map((e) => e.toJson()).toList();
    final draftData = {
      'warehouseId': state.selectedWarehouseId,
      'reason': state.selectedReason,
      'items': itemsJson,
    };
    await _draftService.saveDraft(draftData);
  }

  Future<void> _loadDraft() async {
    final draftData = await _draftService.loadDraft();
    if (draftData == null) return;
    try {
      final itemsJson = draftData['items'] as List<dynamic>? ?? const [];
      final draftItems =
          itemsJson
              .map(
                (e) => ExitItemUI.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList();

      final draftWarehouseId = draftData['warehouseId'] as String?;
      final draftReason = draftData['reason'] as String?;

      var finalWarehouseId = state.selectedWarehouseId;
      if (draftWarehouseId != null &&
          state.warehouses.any((w) => w.id == draftWarehouseId)) {
        finalWarehouseId = draftWarehouseId;
      }

      if (!isClosed) {
        emit(
          state.copyWith(
            selectedWarehouseId: finalWarehouseId,
            selectedReason: draftReason ?? state.selectedReason,
            items: draftItems,
          ),
        );
      }
    } catch (e, st) {
      LoggerService.w(
        'Error decodificando borrador en formulario de salida; limpiando',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      await clearDraft();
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
