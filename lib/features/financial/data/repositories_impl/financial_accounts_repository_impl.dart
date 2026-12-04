import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/financial/data/models/financial_account_model.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/financial_accounts_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@LazySingleton(as: FinancialAccountsRepository)
class FinancialAccountsRepositoryImpl implements FinancialAccountsRepository {
  final SupabaseClient _supabase;
  List<FinancialAccountEntity>? _cachedAccounts;
  DateTime? _accountsCacheTime;
  static const Duration _cacheTtl = Duration(seconds: 45);

  FinancialAccountsRepositoryImpl(this._supabase);

  @override
  void invalidateCache() {
    _cachedAccounts = null;
    _accountsCacheTime = null;
  }

  @override
  Future<List<FinancialAccountEntity>> getAccounts({
    required int page,
    required int pageSize,
    bool force = false,
  }) async {
    if (page == 0 &&
        !force &&
        _cachedAccounts != null &&
        _accountsCacheTime != null &&
        DateTime.now().difference(_accountsCacheTime!) < _cacheTtl) {
      return _cachedAccounts!;
    }

    final start = page * pageSize;
    final end = start + pageSize - 1;

    try {
      final response = await _supabase
          .from('financial_accounts')
          .select(
            'id, name, type, balance, is_active, created_at, currency_code, warehouse_id, warehouses(id, name)',
          )
          .order('is_active', ascending: false)
          .order('name')
          .range(start, end);

      final data = response as List;
      final accounts =
          data
              .map(
                (e) =>
                    FinancialAccountModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();

      if (page == 0) {
        _cachedAccounts = accounts;
        _accountsCacheTime = DateTime.now();
      }

      return accounts;
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsRepositoryImpl.getAccounts ERROR',
        tag: 'FINANCIAL_ACCOUNTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<FinancialAccountEntity?> getAccountById(String accountId) async {
    try {
      final response =
          await _supabase
              .from('financial_accounts')
              .select(
                'id, name, type, balance, is_active, created_at, currency_code, warehouse_id, warehouses(id, name)',
              )
              .eq('id', accountId)
              .maybeSingle();
      if (response == null) return null;
      return FinancialAccountModel.fromJson(response).toEntity();
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsRepositoryImpl.getAccountById ERROR',
        tag: 'FINANCIAL_ACCOUNTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<int> getAccountsCount() async {
    try {
      final response = await _supabase
          .from('financial_accounts')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsRepositoryImpl.getAccountsCount ERROR',
        tag: 'FINANCIAL_ACCOUNTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  @override
  Future<void> saveAccount({
    String? accountId,
    required String name,
    required String type,
    required bool isActive,
    double? initialBalance,
    String currencyCode = 'PEN',
    String? warehouseId,
  }) async {
    try {
      await _supabase.rpc(
        'rpc_save_financial_account',
        params: {
          'p_account_id': accountId,
          'p_name': name.trim(),
          'p_type': type,
          'p_is_active': isActive,
          'p_balance': initialBalance,
          'p_currency_code': currencyCode.toUpperCase(),
          'p_warehouse_id': type == 'CAJA' ? warehouseId : null,
          'p_reason': 'Ajuste manual de saldo desde formulario',
        },
      );

      invalidateCache();
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsRepositoryImpl.saveAccount ERROR',
        tag: 'FINANCIAL_ACCOUNTS_REPO',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }
}
