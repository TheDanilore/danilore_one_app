import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/core/usecases/usecase.dart';
import 'package:danilore_one_app/features/auth/domain/usecases/get_current_user_uc.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_account_movement_totals_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/get_account_movements_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/save_account_movement_usecase.dart';
import 'package:danilore_one_app/features/financial/domain/usecases/transfer_funds_usecase.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';

typedef _MovementSnapshot =
    ({
      List<AccountMovementEntity> movements,
      double totalIncome,
      double totalExpense,
      String currencyCode,
      bool isMixedCurrency,
    });

@lazySingleton
class AccountMovementsCubit extends Cubit<AccountMovementsState> {
  final GetAccountMovementsUseCase _getMovements;
  final SaveAccountMovementUseCase _saveMovement;
  final TransferFundsUseCase _transferFunds;
  final GetCurrentUserUseCase _getCurrentUser;
  // Mantenido por compatibilidad DI; los totales vienen incluidos en el bundle 1-RTT.
  // ignore: unused_field
  final GetAccountMovementTotalsUseCase _getTotals;

  int _pageSize = 24;
  int _currentPage = 0;
  int _totalPages = 1;
  int _requestSeq = 0;
  MovementFilters _filters = const MovementFilters();
  Timer? _searchDebounce;

  int get pageSize => _pageSize;

  AccountMovementsCubit({
    required GetAccountMovementsUseCase getMovements,
    required SaveAccountMovementUseCase saveMovement,
    required TransferFundsUseCase transferFunds,
    required GetCurrentUserUseCase getCurrentUser,
    required GetAccountMovementTotalsUseCase getTotals,
  }) : _getMovements = getMovements,
       _saveMovement = saveMovement,
       _transferFunds = transferFunds,
       _getCurrentUser = getCurrentUser,
       _getTotals = getTotals,
       super(const AccountMovementsInitial());

  MovementFilters get filters => _filters;

  Future<AccountMovementEntity?> getMovementById(String id) {
    return _getMovements.getById(id);
  }

  _MovementSnapshot _extractCurrentSnapshot() {
    return switch (state) {
      AccountMovementsLoaded(
        :final movements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: movements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      AccountMovementsLoading(
        :final previousMovements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: previousMovements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      AccountMovementSaving(
        :final previousMovements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: previousMovements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      AccountMovementSaved(
        :final previousMovements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: previousMovements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      AccountMovementsError(
        :final previousMovements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: previousMovements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      AccountMovementSaveError(
        :final previousMovements,
        :final totalIncome,
        :final totalExpense,
        :final currencyCode,
        :final isMixedCurrency,
      ) =>
        (
          movements: previousMovements,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          currencyCode: currencyCode,
          isMixedCurrency: isMixedCurrency,
        ),
      _ => (
        movements: <AccountMovementEntity>[],
        totalIncome: 0.0,
        totalExpense: 0.0,
        currencyCode: 'PEN',
        isMixedCurrency: false,
      ),
    };
  }

  Future<void> fetchMovements({int page = 0}) async {
    final seq = ++_requestSeq;
    final snap = _extractCurrentSnapshot();

    emit(
      AccountMovementsLoading(
        previousMovements: snap.movements,
        totalIncome: snap.totalIncome,
        totalExpense: snap.totalExpense,
        currencyCode: snap.currencyCode,
        isMixedCurrency: snap.isMixedCurrency,
        filters: _filters,
      ),
    );

    try {
      _currentPage = page;
      final result = await _getMovements(
        filters: _filters,
        page: page,
        pageSize: _pageSize,
      );

      // Descartar respuesta obsoleta si se disparó una nueva consulta mientras esperaba
      if (seq != _requestSeq || isClosed) return;

      final totalPages = (result.totalCount / _pageSize).ceil();
      _totalPages = totalPages > 0 ? totalPages : 1;

      emit(
        AccountMovementsLoaded(
          movements: result.items,
          currentPage: _currentPage,
          totalPages: _totalPages,
          totalCount: result.totalCount,
          totalIncome: result.totalIncome,
          totalExpense: result.totalExpense,
          currencyCode: result.currencyCode,
          isMixedCurrency: result.isMixedCurrency,
          filters: _filters,
        ),
      );
    } catch (e, st) {
      if (seq != _requestSeq || isClosed) return;

      LoggerService.e(
        'AccountMovementsCubit.fetchMovements ERROR',
        tag: 'ACCOUNT_MOVEMENTS_CUBIT',
        error: e,
        stackTrace: st,
      );
      final failure = Failure.from(e);
      emit(
        AccountMovementsError(
          failure.message,
          previousMovements: snap.movements,
          totalIncome: snap.totalIncome,
          totalExpense: snap.totalExpense,
          currencyCode: snap.currencyCode,
          isMixedCurrency: snap.isMixedCurrency,
          filters: _filters,
        ),
      );
    }
  }

  void setFilterType(String type) {
    _filters = _filters.copyWith(filterType: type);
    fetchMovements(page: 0);
  }

  void setFilterAccount(String accountId) {
    _filters = _filters.copyWith(filterAccountId: accountId);
    fetchMovements(page: 0);
  }

  void setSearchText(String text) {
    _filters = _filters.copyWith(searchText: text);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      fetchMovements(page: 0);
    });
  }

  void setDateRange(DateTime? from, DateTime? to) {
    _filters = MovementFilters(
      filterType: _filters.filterType,
      filterAccountId: _filters.filterAccountId,
      searchText: _filters.searchText,
      dateFrom: from,
      dateTo: to,
    );
    fetchMovements(page: 0);
  }

  void clearAllFilters() {
    _searchDebounce?.cancel();
    _filters = const MovementFilters();
    fetchMovements(page: 0);
  }

  void setPage(int page) {
    if (page >= 0 && page < _totalPages) {
      fetchMovements(page: page);
    }
  }

  void setPageSize(int newSize) {
    if (newSize > 0 && newSize != _pageSize) {
      _pageSize = newSize;
      fetchMovements(page: 0);
    }
  }

  Future<void> saveMovement({
    required String accountId,
    required String movementType,
    required double amount,
    required String description,
    bool refreshList = true,
  }) async {
    final snap = _extractCurrentSnapshot();
    emit(
      AccountMovementSaving(
        previousMovements: snap.movements,
        totalIncome: snap.totalIncome,
        totalExpense: snap.totalExpense,
        currencyCode: snap.currencyCode,
        isMixedCurrency: snap.isMixedCurrency,
        filters: _filters,
      ),
    );
    try {
      final userResult = await _getCurrentUser(const NoParams());
      final profileId = userResult.fold(
        (failure) => throw Exception(failure.message),
        (user) => user.id,
      );

      await _saveMovement(
        profileId: profileId,
        accountId: accountId,
        movementType: movementType,
        amount: amount,
        description: description,
      );

      emit(
        AccountMovementSaved(
          previousMovements: snap.movements,
          totalIncome: snap.totalIncome,
          totalExpense: snap.totalExpense,
          currencyCode: snap.currencyCode,
          isMixedCurrency: snap.isMixedCurrency,
          filters: _filters,
        ),
      );
      TreasurySyncService.instance.notifyFinancialChange();
      if (refreshList) {
        await fetchMovements(page: _currentPage);
      }
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsCubit.saveMovement ERROR',
        tag: 'ACCOUNT_MOVEMENTS_CUBIT',
        error: e,
        stackTrace: st,
      );
      final failure = Failure.from(e);
      emit(
        AccountMovementSaveError(
          failure.message,
          previousMovements: snap.movements,
          totalIncome: snap.totalIncome,
          totalExpense: snap.totalExpense,
          currencyCode: snap.currencyCode,
          isMixedCurrency: snap.isMixedCurrency,
          filters: _filters,
        ),
      );
    }
  }

  Future<void> transferFunds({
    required String sourceAccountId,
    required String destAccountId,
    required double amount,
    required String description,
  }) async {
    final snap = _extractCurrentSnapshot();
    emit(
      AccountMovementSaving(
        previousMovements: snap.movements,
        totalIncome: snap.totalIncome,
        totalExpense: snap.totalExpense,
        currencyCode: snap.currencyCode,
        isMixedCurrency: snap.isMixedCurrency,
        filters: _filters,
      ),
    );
    try {
      final userResult = await _getCurrentUser(const NoParams());
      final profileId = userResult.fold(
        (failure) => throw Exception(failure.message),
        (user) => user.id,
      );

      await _transferFunds(
        profileId: profileId,
        sourceAccountId: sourceAccountId,
        destAccountId: destAccountId,
        amount: amount,
        description: description,
      );

      emit(
        AccountMovementSaved(
          previousMovements: snap.movements,
          totalIncome: snap.totalIncome,
          totalExpense: snap.totalExpense,
          currencyCode: snap.currencyCode,
          isMixedCurrency: snap.isMixedCurrency,
          filters: _filters,
        ),
      );
      TreasurySyncService.instance.notifyFinancialChange();
      await fetchMovements(page: _currentPage);
    } catch (e, st) {
      LoggerService.e(
        'AccountMovementsCubit.transferFunds ERROR',
        tag: 'ACCOUNT_MOVEMENTS_CUBIT',
        error: e,
        stackTrace: st,
      );
      final failure = Failure.from(e);
      emit(
        AccountMovementSaveError(
          failure.message,
          previousMovements: snap.movements,
          totalIncome: snap.totalIncome,
          totalExpense: snap.totalExpense,
          currencyCode: snap.currencyCode,
          isMixedCurrency: snap.isMixedCurrency,
          filters: _filters,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _searchDebounce?.cancel();
    return super.close();
  }
}
