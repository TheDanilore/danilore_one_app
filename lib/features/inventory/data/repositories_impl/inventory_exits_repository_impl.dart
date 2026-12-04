import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_item_model.dart';
import 'package:danilore_one_app/features/inventory/data/models/inventory_exit_model.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exits_page_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_exits_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@LazySingleton(as: InventoryExitsRepository)
class InventoryExitsRepositoryImpl implements InventoryExitsRepository {
  static const String _tag = 'InventoryExitsRepositoryImpl';
  final _supabase = Supabase.instance.client;

  static bool _isMissingRpc(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  @override
  Future<Either<Failure, InventoryExitsPageEntity>> getExits({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    DateTime? startDate,
    DateTime? endDate,
    String sortBy = 'created_at',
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

    final cleanWh =
        (warehouseFilter == null ||
                warehouseFilter.isEmpty ||
                warehouseFilter.toUpperCase() == 'TODOS')
            ? null
            : warehouseFilter;

    try {
      final rpcRes = await _supabase.rpc(
        'get_inventory_exits_page_rpc',
        params: {
          'p_limit': limit,
          'p_offset': start,
          'p_search': searchQuery?.trim() ?? '',
          'p_warehouse_name': cleanWh,
          'p_start_date': dateFromUtc,
          'p_end_date': dateToUtc,
          'p_sort_by': sortBy,
          'p_sort_asc': sortAscending,
        },
      );

      final payload = Map<String, dynamic>.from(rpcRes as Map);
      final rawItems = payload['data'] as List<dynamic>? ?? const [];
      final exits =
          rawItems
              .map(
                (e) =>
                    InventoryExitModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();
      final totalCount = (payload['total_count'] as num?)?.toInt() ?? 0;
      final totalCost = (payload['total_cost'] as num?)?.toDouble() ?? 0.0;
      final totalUnits = (payload['total_units'] as num?)?.toInt() ?? 0;

      return Right(
        InventoryExitsPageEntity(
          items: exits,
          totalCount: totalCount,
          totalCost: totalCost,
          totalUnits: totalUnits,
        ),
      );
    } on PostgrestException catch (e, st) {
      if (_isMissingRpc(e)) {
        LoggerService.w(
          'get_inventory_exits_page_rpc no instalada; usando fallback PostgREST.',
          error: e,
          stackTrace: st,
          tag: _tag,
        );
        return _getExitsFallback(
          start: start,
          end: end,
          searchQuery: searchQuery,
          warehouseFilter: cleanWh,
          dateFromUtc: dateFromUtc,
          dateToUtc: dateToUtc,
        );
      }
      LoggerService.e(
        'getExits PostgrestException: ${e.message}',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'getExits unexpected error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  Future<Either<Failure, InventoryExitsPageEntity>> _getExitsFallback({
    required int start,
    required int end,
    String? searchQuery,
    String? warehouseFilter,
    String? dateFromUtc,
    String? dateToUtc,
  }) async {
    try {
      var query = _supabase.from('inventory_exits').select('''
          id, created_at, reason, notes, warehouse_id, created_by,
          warehouses!inner(name),
          inventory_exit_items(quantity, unit_cost)
        ''');

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final sq = '%${searchQuery.trim()}%';
        query = query.or('reason.ilike.$sq,notes.ilike.$sq');
      }
      if (warehouseFilter != null) {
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
                    InventoryExitModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();
      final pageCost = data.fold<double>(0.0, (s, e) => s + e.totalCost);
      final pageUnits = data.fold<int>(0, (s, e) => s + e.itemCount);

      return Right(
        InventoryExitsPageEntity(
          items: data,
          totalCount: resp.count,
          totalCost: pageCost,
          totalUnits: pageUnits,
        ),
      );
    } catch (e, st) {
      LoggerService.e(
        '_getExitsFallback error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, InventoryExitEntity?>> getExitById(
    String exitId,
  ) async {
    try {
      final res =
          await _supabase
              .from('inventory_exits')
              .select('''
          id, created_at, reason, notes, warehouse_id, created_by,
          warehouses!inner(name),
          inventory_exit_items(quantity, unit_cost)
        ''')
              .eq('id', exitId)
              .maybeSingle();

      if (res == null) return const Right(null);
      return Right(
        InventoryExitModel.fromJson(Map<String, dynamic>.from(res)).toEntity(),
      );
    } catch (e, st) {
      LoggerService.e('getExitById error', error: e, stackTrace: st, tag: _tag);
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<InventoryExitItemModel>>> getExitItems(
    String exitId,
  ) async {
    try {
      final resp = await _supabase
          .from('inventory_exit_items')
          .select('''
            id, exit_id, product_id, quantity, unit_cost, batch_number, variant_id,
            products!inner(
              id,
              name,
              uses_batches,
              product_images(image_url, is_main, variant_id)
            ),
            product_variants!inner(
              sku,
              variant_attribute_values(
                attribute_values(value)
              )
            )
          ''')
          .eq('exit_id', exitId);

      final items =
          (resp as List<dynamic>).map((raw) {
            final r = Map<String, dynamic>.from(raw as Map);
            final prod = r['products'] as Map<String, dynamic>?;
            final variant = r['product_variants'] as Map<String, dynamic>?;
            final variantId = r['variant_id'] as String?;

            final vavList =
                variant?['variant_attribute_values'] as List<dynamic>? ??
                const [];
            final attrValues = <String>[];
            for (final vav in vavList) {
              final av =
                  (vav as Map)['attribute_values'] as Map<String, dynamic>?;
              if (av != null && av['value'] != null) {
                attrValues.add(av['value'].toString());
              }
            }
            final attrsText = attrValues.join(' · ');
            final usesBatches = prod?['uses_batches'] == true;

            String? finalImageUrl;
            final imagesList =
                prod?['product_images'] as List<dynamic>? ?? const [];
            if (imagesList.isNotEmpty) {
              final castImages =
                  imagesList
                      .map((img) => Map<String, dynamic>.from(img as Map))
                      .toList();
              final variantImage = castImages.firstWhere(
                (img) => img['variant_id'] == variantId,
                orElse: () => <String, dynamic>{},
              );
              if (variantImage.isNotEmpty &&
                  variantImage['image_url'] != null) {
                finalImageUrl = variantImage['image_url'] as String;
              } else {
                final mainImage = castImages.firstWhere(
                  (img) => img['is_main'] == true,
                  orElse: () => castImages.first,
                );
                finalImageUrl = mainImage['image_url'] as String?;
              }
            }

            return InventoryExitItemModel(
              id: r['id'] as String? ?? '',
              exitId: r['exit_id'] as String? ?? exitId,
              productId:
                  r['product_id'] as String? ?? (prod?['id'] as String? ?? ''),
              variantId: variantId ?? '',
              productName: prod?['name'] as String? ?? '—',
              variantAttrs: attrsText,
              quantity: (r['quantity'] as num?)?.toDouble() ?? 0.0,
              unitCost: (r['unit_cost'] as num?)?.toDouble() ?? 0.0,
              batchNumber: r['batch_number'] as String? ?? 'DEFAULT',
              usesBatches: usesBatches,
              imageUrl: finalImageUrl,
              sku: variant?['sku'] as String?,
            );
          }).toList();

      return Right(items);
    } catch (e, st) {
      LoggerService.e(
        'getExitItems error for $exitId',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getBatchesForVariant(
    String variantId,
    String warehouseId,
  ) async {
    try {
      final resp = await _supabase
          .from('warehouse_stock_batches')
          .select('id, batch_number, expiry_date, available_quantity')
          .eq('variant_id', variantId)
          .eq('warehouse_id', warehouseId)
          .gt('available_quantity', 0)
          .order('expiry_date', ascending: true, nullsFirst: false)
          .order('created_at', ascending: true);

      final rows =
          (resp as List<dynamic>)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
      return Right(rows);
    } catch (e, st) {
      LoggerService.e(
        'getBatchesForVariant error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveExitTransaction({
    required String warehouseId,
    required String reason,
    required String? notes,
    required String? createdByProfileId,
    required List<dynamic> items,
    String? idempotencyKey,
  }) async {
    final baseParams = <String, dynamic>{
      'p_warehouse_id': warehouseId,
      'p_reason': reason,
      'p_notes': notes,
      'p_items': items,
    };

    try {
      try {
        await _supabase.rpc(
          'process_inventory_exit_rpc',
          params: {
            ...baseParams,
            if (idempotencyKey != null) 'p_idempotency_key': idempotencyKey,
          },
        );
      } on PostgrestException catch (e, st) {
        if (!_isMissingRpc(e) || idempotencyKey == null) rethrow;
        LoggerService.w(
          'process_inventory_exit_rpc legada (4 args) detectada; reintentando sin p_idempotency_key.',
          error: e,
          stackTrace: st,
          tag: _tag,
        );
        await _supabase.rpc('process_inventory_exit_rpc', params: baseParams);
      }
      return const Right(null);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'saveExitTransaction PostgrestException: ${e.message}',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    } catch (e, st) {
      LoggerService.e(
        'saveExitTransaction unexpected error',
        error: e,
        stackTrace: st,
        tag: _tag,
      );
      return Left(Failure.from(e));
    }
  }
}
