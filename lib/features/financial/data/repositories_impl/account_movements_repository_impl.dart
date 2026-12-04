import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/financial/data/models/account_movement_model.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@LazySingleton(as: AccountMovementsRepository)
class AccountMovementsRepositoryImpl implements AccountMovementsRepository {
  final SupabaseClient _supabase;

  AccountMovementsRepositoryImpl(this._supabase);

  @override
  Future<MovementPageResult> getMovements({
    required MovementFilters filters,
    required int page,
    required int pageSize,
  }) async {
    try {
      final raw = await _supabase.rpc(
        'get_account_movements_page_bundle_rpc',
        params: {
          'p_filter_type': filters.filterType,
          'p_account_id': filters.filterAccountId,
          'p_search_text': filters.searchText.trim(),
          'p_date_from': filters.dateFrom?.toUtc().toIso8601String(),
          'p_date_to': filters.dateTo?.toUtc().toIso8601String(),
          'p_page': page,
          'p_page_size': pageSize,
        },
      );

      final data = Map<String, dynamic>.from(raw as Map);
      final rawItems = (data['items'] as List?) ?? const [];
      final items =
          rawItems
              .map(
                (e) =>
                    AccountMovementModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();

      return MovementPageResult(
        items: items,
        totalCount: (data['total_count'] as num?)?.toInt() ?? 0,
        totalIncome: (data['total_income'] as num?)?.toDouble() ?? 0.0,
        totalExpense: (data['total_expense'] as num?)?.toDouble() ?? 0.0,
        currencyCode: (data['currency_code'] as String? ?? 'PEN').toUpperCase(),
        isMixedCurrency: data['is_mixed_currency'] as bool? ?? false,
      );
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsRepositoryImpl.getMovements ERROR',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<int> getMovementsCount({required MovementFilters filters}) async {
    try {
      var query = _supabase
          .from('account_movements')
          .select('id')
          .count(CountOption.exact);

      query = _applyFilters(query, filters);
      final response = await query;
      return response.count;
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsRepositoryImpl.getMovementsCount ERROR',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<MovementTotals> getMovementTotals({
    required MovementFilters filters,
  }) async {
    try {
      final res = await _supabase.rpc(
        'get_movement_totals_rpc',
        params: {
          'p_filter_type': filters.filterType,
          'p_account_id': filters.filterAccountId,
          'p_search_text': filters.searchText.trim(),
          'p_date_from': filters.dateFrom?.toUtc().toIso8601String(),
          'p_date_to': filters.dateTo?.toUtc().toIso8601String(),
        },
      );

      final data = Map<String, dynamic>.from(res as Map);
      return MovementTotals(
        totalIncome: (data['totalIncome'] as num?)?.toDouble() ?? 0.0,
        totalExpense: (data['totalExpense'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsRepositoryImpl.getMovementTotals ERROR',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<void> registerManualMovement({
    required String profileId,
    required String accountId,
    required String movementType,
    required double amount,
    required String description,
  }) async {
    try {
      await _supabase.rpc(
        'register_financial_movement',
        params: {
          'p_account_id': accountId,
          'p_movement_type': movementType,
          'p_amount': amount,
          'p_description': description.trim(),
          'p_reference_type': 'manual',
          'p_reference_id': null,
          'p_created_by': profileId,
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsRepositoryImpl.registerManualMovement ERROR',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<AccountMovementEntity?> getMovementById(String id) async {
    try {
      final row =
          await _supabase
              .from('account_movements')
              .select(
                '*, financial_accounts(id, name, type, currency_code), profiles(full_name)',
              )
              .eq('id', id)
              .maybeSingle();
      if (row == null) return null;
      return AccountMovementModel.fromJson(
        Map<String, dynamic>.from(row),
      ).toEntity();
    } catch (e, st) {
      LoggerService.w(
        'AccountMovementsRepositoryImpl.getMovementById($id) error: $e',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  @override
  Future<void> transferFunds({
    required String profileId,
    required String sourceAccountId,
    required String destAccountId,
    required double amount,
    required String description,
  }) async {
    try {
      await _supabase.rpc(
        'transfer_funds_rpc',
        params: {
          'p_source_account_id': sourceAccountId,
          'p_dest_account_id': destAccountId,
          'p_amount': amount,
          'p_description': description.trim(),
          'p_created_by': profileId,
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsRepositoryImpl.transferFunds ERROR',
        tag: 'ACCOUNT_MOVEMENTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  dynamic _applyFilters(dynamic query, MovementFilters filters) {
    if (filters.filterType != 'Todos') {
      query = query.eq('movement_type', filters.filterType);
    }
    if (filters.filterAccountId != 'Todas') {
      query = query.eq('account_id', filters.filterAccountId);
    }
    if (filters.searchText.isNotEmpty) {
      final term = filters.searchText.trim();
      final isUuid = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(term);
      if (isUuid) {
        query = query.or('description.ilike.%$term%,reference_id.eq.$term');
      } else {
        query = query.ilike('description', '%$term%');
      }
    }

    if (filters.dateFrom != null) {
      query = query.gte(
        'created_at',
        filters.dateFrom!.toUtc().toIso8601String(),
      );
    }
    if (filters.dateTo != null) {
      query = query.lte(
        'created_at',
        filters.dateTo!.toUtc().toIso8601String(),
      );
    }
    return query;
  }
}
