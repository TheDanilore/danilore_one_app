import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_entry_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_entry_model.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entries_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@LazySingleton(as: InventoryEntriesRepository)
class InventoryEntriesRepositoryImpl implements InventoryEntriesRepository {
  static const String _tag = 'InventoryEntriesRepositoryImpl';
  final _supabase = Supabase.instance.client;

  static bool _isMissingRpc(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  @override
  Future<Either<Failure, String>> createInventoryEntry({
    required List<InventoryEntryItemEntity> items,
    required String warehouseId,
    required String? supplierId,
    required String? purchaseOrderId,
    required String paymentMode,
    required String? accountId,
    required String? activeShiftId,
    required String documentType,
    required String? documentNumber,
    required DateTime? documentDate,
    required String notes,
    String? idempotencyKey,
  }) async {
    final itemsJson =
        items
            .map(
              (e) => {
                'productId': e.productId,
                'variantId': e.variantId,
                'quantity': e.quantity,
                'unitCost': e.unitCost,
                'batchNumber':
                    e.batchNumber.trim().isEmpty ? 'DEFAULT' : e.batchNumber,
                'expiryDate': e.expiryDate?.toIso8601String().split('T').first,
              },
            )
            .toList();

    final baseParams = <String, dynamic>{
      'p_warehouse_id': warehouseId,
      'p_supplier_id': supplierId,
      'p_purchase_order_id': purchaseOrderId,
      'p_payment_mode': paymentMode,
      'p_account_id': accountId,
      'p_active_shift_id': activeShiftId,
      'p_document_type': documentType,
      'p_document_number': documentNumber,
      'p_document_date': documentDate?.toIso8601String().split('T').first,
      'p_notes': notes,
      'p_items': itemsJson,
      'p_profile_id': null,
    };

    try {
      dynamic rpcRes;
      try {
        rpcRes = await _supabase.rpc(
          'process_inventory_entry_rpc',
          params: {
            ...baseParams,
            if (idempotencyKey != null) 'p_idempotency_key': idempotencyKey,
          },
        );
      } on PostgrestException catch (e, st) {
        if (!_isMissingRpc(e) || idempotencyKey == null) rethrow;
        LoggerService.w(
          'process_inventory_entry_rpc legada (12 args) detectada; reintentando sin p_idempotency_key.',
          error: e,
          stackTrace: st,
          tag: _tag,
        );
        rpcRes = await _supabase.rpc(
          'process_inventory_entry_rpc',
          params: baseParams,
        );
      }
      return Right((rpcRes ?? '').toString());
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'createInventoryEntry PostgrestException: ${e.message}',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      if (e.code == '23503' &&
          e.message.contains('account_movements_created_by_fkey')) {
        return const Left(
          ServerFailure(
            message:
                'No se pudo vincular el perfil del usuario autenticado para registrar el movimiento de cuenta. Vuelva a iniciar sesión.',
            code: '23503',
          ),
        );
      }
      if (e.code == '23503') {
        return const Left(
          ServerFailure(
            message:
                'Uno de los registros relacionados (almacén, proveedor o cuenta) no existe o no es válido.',
            code: '23503',
          ),
        );
      }
      if (e.code == '42703') {
        return const Left(
          ServerFailure(
            message:
                'Error de sincronización en base de datos: columna faltante en entradas de inventario. Aplique la migración SQL requerida.',
            code: '42703',
          ),
        );
      }
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'createInventoryEntry unexpected error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, InventoryEntriesPageEntity>> getEntries({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String? sortBy,
    bool sortAscending = false,
  }) async {
    final limit = (end - start + 1).clamp(1, 100);
    final dateFromUtc =
        startDate != null
            ? DateTime(
              startDate.year,
              startDate.month,
              startDate.day,
            ).toUtc().toIso8601String()
            : null;
    final dateToUtc =
        endDate != null
            ? DateTime(
              endDate.year,
              endDate.month,
              endDate.day,
              23,
              59,
              59,
              999,
            ).toUtc().toIso8601String()
            : null;

    try {
      final rpcRes = await _supabase.rpc(
        'get_inventory_entries_page_rpc',
        params: {
          'p_search_query': searchQuery?.trim() ?? '',
          'p_warehouse_name':
              (warehouseFilter == null || warehouseFilter == 'Todos')
                  ? null
                  : warehouseFilter,
          'p_date_from': dateFromUtc,
          'p_date_to': dateToUtc,
          'p_sort_by': sortBy ?? 'date',
          'p_sort_asc': sortAscending,
          'p_limit': limit,
          'p_offset': start,
        },
      );

      final payload = Map<String, dynamic>.from(rpcRes as Map);
      final rawItems = payload['items'] as List<dynamic>? ?? const [];
      final entries =
          rawItems
              .map(
                (e) =>
                    InventoryEntryModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();
      final totalCount = (payload['total_count'] as num?)?.toInt() ?? 0;
      final totalInvestment =
          (payload['total_investment'] as num?)?.toDouble() ?? 0.0;

      return Right(
        InventoryEntriesPageEntity(
          items: entries,
          totalCount: totalCount,
          totalInvestment: totalInvestment,
        ),
      );
    } on PostgrestException catch (e, st) {
      if (_isMissingRpc(e)) {
        LoggerService.w(
          'get_inventory_entries_page_rpc no instalada; usando fallback PostgREST.',
          error: e,
          stackTrace: st,
          tag: _tag,
        );
        return _getEntriesFallback(
          start: start,
          end: end,
          searchQuery: searchQuery,
          warehouseFilter: warehouseFilter,
          dateFromUtc: dateFromUtc,
          dateToUtc: dateToUtc,
        );
      }
      LoggerService.e(
        'getEntries PostgrestException: ${e.message}',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'getEntries unexpected error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, InventoryEntriesPageEntity>> _getEntriesFallback({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    String? dateFromUtc,
    String? dateToUtc,
  }) async {
    try {
      var query = _supabase.from('inventory_entries').select('''
          id, warehouse_id, supplier_id, created_at, notes, total_amount,
          payment_mode, status, document_type, document_number, document_date,
          purchase_order_id, currency_code, exchange_rate, total_amount_base,
          warehouses!inner(name),
          suppliers(name),
          inventory_entry_items(quantity)
        ''');

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final clean = searchQuery.replaceAll('#', '').trim();
        final txt = '%$clean%';
        final isFullUuid = RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(clean);
        final isShortUuid = RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(clean);

        if (isFullUuid) {
          query = query.or(
            'id.eq.$clean,purchase_order_id.eq.$clean,document_number.ilike.$txt,notes.ilike.$txt',
          );
        } else if (isShortUuid) {
          final minUuid = '${clean.toLowerCase()}-0000-0000-0000-000000000000';
          final maxUuid = '${clean.toLowerCase()}-ffff-ffff-ffff-ffffffffffff';
          query = query.or(
            'and(id.gte.$minUuid,id.lte.$maxUuid),and(purchase_order_id.gte.$minUuid,purchase_order_id.lte.$maxUuid),document_number.ilike.$txt,notes.ilike.$txt',
          );
        } else {
          query = query.or('document_number.ilike.$txt,notes.ilike.$txt');
        }
      }

      if (warehouseFilter != null && warehouseFilter != 'Todos') {
        query = query.eq('warehouses.name', warehouseFilter);
      }
      if (dateFromUtc != null) {
        query = query.gte('created_at', dateFromUtc);
      }
      if (dateToUtc != null) {
        query = query.lte('created_at', dateToUtc);
      }

      final resp = await query
          .order('created_at', ascending: false)
          .range(start, end)
          .count(CountOption.exact);

      final data =
          (resp.data as List<dynamic>)
              .map(
                (e) =>
                    InventoryEntryModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();
      final pageSum = data.fold<double>(0.0, (s, e) => s + e.totalAmount);

      return Right(
        InventoryEntriesPageEntity(
          items: data,
          totalCount: resp.count,
          totalInvestment: pageSum,
        ),
      );
    } catch (e, st) {
      LoggerService.e(
        '_getEntriesFallback error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<InventoryEntryItemEntity>>> getEntryItems(
    String entryId,
  ) async {
    try {
      final resp = await _supabase
          .from('inventory_entry_items')
          .select('''
          id, product_id, quantity, unit_cost, batch_number, expiry_date, variant_id,
          products(
            id,
            name,
            uses_batches,
            product_images(id, image_url, is_main, variant_id)
          ),
          product_variants(
            id,
            variant_attribute_values(
              attribute_values(value)
            )
          )
        ''')
          .eq('entry_id', entryId);

      final items =
          (resp as List<dynamic>)
              .map(
                (r) =>
                    InventoryEntryItemModel.fromSupabaseQueryResult(
                      Map<String, dynamic>.from(r as Map),
                      entryId,
                    ).toEntity(),
              )
              .toList();

      return Right(items);
    } catch (e, st) {
      LoggerService.e(
        'getEntryItems error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, InventoryEntryEntity?>> getEntryById(
    String entryId,
  ) async {
    try {
      final res =
          await _supabase
              .from('inventory_entries')
              .select('''
          id, warehouse_id, supplier_id, created_by, created_at, notes,
          total_amount, payment_mode, status, document_type, document_number,
          document_date, purchase_order_id, currency_code, exchange_rate,
          total_amount_base,
          warehouses!inner(name),
          suppliers(name),
          inventory_entry_items(quantity)
        ''')
              .eq('id', entryId)
              .maybeSingle();

      if (res == null) return const Right(null);
      return Right(
        InventoryEntryModel.fromJson(Map<String, dynamic>.from(res)).toEntity(),
      );
    } catch (e, st) {
      LoggerService.e(
        'getEntryById error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, String>>> getOpenCashShifts() async {
    try {
      final res = await _supabase
          .from('cash_shifts')
          .select('id, account_id')
          .eq('status', 'OPEN');
      final Map<String, String> shifts = {};
      for (final item in (res as List)) {
        if (item['account_id'] != null && item['id'] != null) {
          shifts[item['account_id'] as String] = item['id'] as String;
        }
      }
      return Right(shifts);
    } catch (e, st) {
      LoggerService.e(
        'getOpenCashShifts error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }
}
