import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_financial_accounts_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/save_financial_account_usecase.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';

@lazySingleton
class FinancialAccountsCubit extends Cubit<FinancialAccountsState> {
  final GetFinancialAccountsUseCase _getAccounts;
  final SaveFinancialAccountUseCase _saveAccount;

  static const int _pageSize = 50;
  int _currentPage = 0;
  int _totalPages = 1;
  bool _isFetching = false;

  FinancialAccountsCubit({
    required GetFinancialAccountsUseCase getAccounts,
    required SaveFinancialAccountUseCase saveAccount,
  }) : _getAccounts = getAccounts,
       _saveAccount = saveAccount,
       super(const FinancialAccountsInitial());

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;

  List<FinancialAccountEntity> _extractCurrentAccounts() {
    return switch (state) {
      FinancialAccountsLoaded(:final accounts) => accounts,
      FinancialAccountSaving(:final previousAccounts) => previousAccounts,
      FinancialAccountSaved(:final accounts) => accounts,
      FinancialAccountSaveError(:final previousAccounts) => previousAccounts,
      _ => <FinancialAccountEntity>[],
    };
  }

  Future<void> fetchAccounts({int page = 0, bool force = false}) async {
    if (_isFetching && !force) return;
    _isFetching = true;

    final currentAccounts = _extractCurrentAccounts();

    if (currentAccounts.isEmpty) {
      emit(const FinancialAccountsLoading());
    } else if (force) {
      emit(
        FinancialAccountsLoaded(
          accounts: currentAccounts,
          currentPage: _currentPage,
          totalPages: _totalPages,
          isRefreshing: true,
        ),
      );
    }

    try {
      _currentPage = page;
      final accounts = await _getAccounts(
        page: page,
        pageSize: _pageSize,
        force: force,
      );
      if (accounts.length < _pageSize && page == 0) {
        _totalPages = 1;
      } else if (accounts.length < _pageSize) {
        _totalPages = page + 1;
      }

      emit(
        FinancialAccountsLoaded(
          accounts: accounts,
          currentPage: _currentPage,
          totalPages: _totalPages,
          isRefreshing: false,
        ),
      );
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsCubit.fetchAccounts ERROR',
        tag: 'FINANCIAL_ACCOUNTS_CUBIT',
        error: e,
        stackTrace: st,
      );
      final failure = Failure.from(e);

      if (currentAccounts.isNotEmpty) {
        emit(
          FinancialAccountsLoaded(
            accounts: currentAccounts,
            currentPage: _currentPage,
            totalPages: _totalPages,
            isRefreshing: false,
            refreshError: failure.message,
          ),
        );
      } else {
        emit(FinancialAccountsError(failure.message));
      }
    } finally {
      _isFetching = false;
    }
  }

  Future<void> setPage(int page) async {
    if (page >= 0 && page < _totalPages) {
      await fetchAccounts(page: page, force: true);
    }
  }

  Future<void> saveAccount({
    String? accountId,
    required String name,
    required String type,
    required bool isActive,
    double? initialBalance,
    String currencyCode = 'PEN',
    String? warehouseId,
  }) async {
    final currentAccounts = _extractCurrentAccounts();

    emit(FinancialAccountSaving(previousAccounts: currentAccounts));
    try {
      await _saveAccount(
        accountId: accountId,
        name: name,
        type: type,
        isActive: isActive,
        initialBalance: initialBalance,
        currencyCode: currencyCode,
        warehouseId: warehouseId,
      );
      emit(FinancialAccountSaved(accounts: currentAccounts));
      TreasurySyncService.instance.notifyFinancialChange();
      await fetchAccounts(page: _currentPage, force: true);
    } catch (e, st) {
      LoggerService.e(
        'FinancialAccountsCubit.saveAccount ERROR',
        tag: 'FINANCIAL_ACCOUNTS_CUBIT',
        error: e,
        stackTrace: st,
      );
      final failure = Failure.from(e);
      emit(
        FinancialAccountSaveError(
          failure.message,
          previousAccounts: currentAccounts,
        ),
      );
      rethrow;
    }
  }
}
