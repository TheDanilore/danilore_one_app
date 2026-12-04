import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/shift_breakdown_entity.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/cash_shift_repository.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/calc_expected_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/close_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/get_cash_shifts_status_count_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/get_cash_shifts_uc.dart';
import 'package:danilore_one_app/features/pos/domain/usecases/open_cash_shift_uc.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_state.dart';

@lazySingleton
class CashShiftsCubit extends Cubit<CashShiftsState> {
  // Mantenidos por compatibilidad de constructor DI; la carga paginada usa el bundle 1-RTT.
  // ignore: unused_field
  final GetCashShiftsUseCase _getCashShifts;
  // ignore: unused_field
  final GetCashShiftsStatusCountUseCase _getCounts;
  final OpenCashShiftUseCase _openShift;
  final CloseCashShiftUseCase _closeShift;
  final CalcExpectedCashShiftUseCase _calcExpected;
  final CashShiftRepository _repository;

  CashShiftsCubit({
    required GetCashShiftsUseCase getCashShifts,
    required GetCashShiftsStatusCountUseCase getCounts,
    required OpenCashShiftUseCase openShift,
    required CloseCashShiftUseCase closeShift,
    required CalcExpectedCashShiftUseCase calcExpected,
    required CashShiftRepository repository,
  }) : _getCashShifts = getCashShifts,
       _getCounts = getCounts,
       _openShift = openShift,
       _closeShift = closeShift,
       _calcExpected = calcExpected,
       _repository = repository,
       super(const CashShiftsState());

  void _safeEmit(CashShiftsState next) {
    if (!isClosed) emit(next);
  }

  /// Restablece el estado del singleton al cerrar sesión para evitar fugas entre usuarios.
  void resetForLogout() {
    _safeEmit(const CashShiftsState());
  }

  Future<void> loadProfiles() async {
    _safeEmit(state.copyWith(isLoadingProfiles: true));
    final res = await _repository.getStaffProfiles();
    res.fold(
      (failure) {
        LoggerService.w(
          'Error cargando perfiles de personal',
          tag: 'CashShiftsCubit',
          error: failure.message,
        );
        _safeEmit(state.copyWith(isLoadingProfiles: false));
      },
      (profiles) => _safeEmit(
        state.copyWith(isLoadingProfiles: false, profiles: profiles),
      ),
    );
  }

  /// Inicializa el filtro de perfil y realiza una sola carga inicial (1 RTT).
  Future<void> initWithProfileFilter(String? profileId) async {
    if (state.profileFilter != profileId) {
      _safeEmit(
        state.copyWith(
          profileFilter: profileId,
          currentPage: 0,
          clearProfileFilter: profileId == null,
        ),
      );
    }
    await fetchShifts();
  }

  void setFilterStatus(String status) {
    _safeEmit(state.copyWith(filterStatus: status, currentPage: 0));
    fetchShifts();
  }

  void setDateRange(DateTime? from, DateTime? to) {
    _safeEmit(
      state.copyWith(
        dateFrom: from,
        dateTo: to,
        currentPage: 0,
        clearDates: from == null && to == null,
      ),
    );
    fetchShifts();
  }

  void setPage(int page) {
    if (page >= 0 && page < state.totalPages) {
      _safeEmit(state.copyWith(currentPage: page));
      fetchShifts();
    }
  }

  void setPageSize(int newSize) {
    if (newSize > 0 && newSize != state.pageSize) {
      _safeEmit(state.copyWith(pageSize: newSize, currentPage: 0));
      fetchShifts();
    }
  }

  void clearAllFilters() {
    _safeEmit(
      state.copyWith(filterStatus: 'Todos', currentPage: 0, clearDates: true),
    );
    fetchShifts();
  }

  void setProfileFilter(String? profileId) {
    if (state.profileFilter != profileId) {
      _safeEmit(
        state.copyWith(
          profileFilter: profileId,
          currentPage: 0,
          clearProfileFilter: profileId == null,
        ),
      );
      fetchShifts();
    }
  }

  Future<void> fetchShifts() async {
    _safeEmit(state.copyWith(isLoading: true, errorMessage: ''));

    final offset = state.currentPage * state.pageSize;
    final statusQuery =
        state.filterStatus == 'Todos'
            ? null
            : (state.filterStatus == 'OPEN' ? 'OPEN' : 'CLOSED');

    final bundleRes = await _repository.getShiftsSummaryBundle(
      limit: state.pageSize,
      offset: offset,
      status: statusQuery,
      dateFrom: state.dateFrom,
      dateTo: state.dateTo,
      profileId: state.profileFilter,
    );

    bundleRes.fold(
      (failure) {
        _safeEmit(
          state.copyWith(isLoading: false, errorMessage: failure.message),
        );
      },
      (bundle) {
        _safeEmit(
          state.copyWith(
            isLoading: false,
            shifts: bundle.shifts,
            totalCount: bundle.totalCount,
            totalOpenCount: bundle.openCount,
            totalClosedCount: bundle.closedCount,
            openAccountIds: bundle.openAccountIds,
          ),
        );
      },
    );
  }

  Future<void> openShift(
    String accountId,
    double openingBalance, {
    String? notes,
    bool reconcileBalance = false,
  }) async {
    _safeEmit(state.copyWith(isLoading: true, errorMessage: ''));
    final res = await _openShift(
      OpenCashShiftParams(
        accountId: accountId,
        openingBalance: openingBalance,
        notes: notes,
        reconcileBalance: reconcileBalance,
      ),
    );
    if (isClosed) return;

    res.fold(
      (failure) => _safeEmit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (_) {
        _safeEmit(state.copyWith(isLoading: false, errorMessage: ''));
        TreasurySyncService.instance.notifyFinancialChange();
        unawaited(fetchShifts());
      },
    );
  }

  Future<void> closeShift(
    String shiftId,
    double closingBalance, {
    String? notes,
    bool reconcileBalance = true,
    double withdrawAmount = 0.0,
    String? withdrawToAccountId,
  }) async {
    _safeEmit(state.copyWith(isLoading: true, errorMessage: ''));
    final res = await _closeShift(
      CloseCashShiftParams(
        shiftId: shiftId,
        closingBalance: closingBalance,
        notes: notes,
        reconcileBalance: reconcileBalance,
        withdrawAmount: withdrawAmount,
        withdrawToAccountId: withdrawToAccountId,
      ),
    );
    if (isClosed) return;

    res.fold(
      (failure) => _safeEmit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (_) {
        _safeEmit(state.copyWith(isLoading: false, errorMessage: ''));
        TreasurySyncService.instance.notifyFinancialChange();
        unawaited(fetchShifts());
      },
    );
  }

  Future<ShiftBreakdownEntity?> getShiftBreakdown(CashShiftEntity shift) async {
    final res = await _repository.getShiftBreakdown(
      shiftId: shift.id,
      accountId: shift.accountId ?? '',
      openingAmount: shift.openingAmount,
    );
    return res.fold((_) => null, (breakdown) => breakdown);
  }

  Future<List<Map<String, dynamic>>> getTransferDestinationAccounts(
    String excludeAccountId,
  ) async {
    if (excludeAccountId.trim().isEmpty) return const [];
    final res = await _repository.getTransferDestinationAccounts(
      excludeAccountId,
    );
    return res.fold((_) => const [], (accounts) => accounts);
  }

  Future<double> calcExpected(
    String shiftId,
    String accountId,
    double openingAmount,
  ) async {
    final res = await _calcExpected(
      CalcExpectedCashShiftParams(
        shiftId: shiftId,
        accountId: accountId,
        openingAmount: openingAmount,
      ),
    );

    return res.fold(
      (failure) => openingAmount,
      (expectedAmount) => expectedAmount,
    );
  }

  Future<List<Map<String, dynamic>>> getAvailableAccounts() async {
    final res = await _repository.getAvailableAccounts(state.openAccountIds);
    return res.fold((failure) => [], (accounts) => accounts);
  }
}
