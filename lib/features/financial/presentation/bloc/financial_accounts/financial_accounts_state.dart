import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';

abstract class FinancialAccountsState extends Equatable {
  const FinancialAccountsState();

  @override
  List<Object?> get props => [];
}

class FinancialAccountsInitial extends FinancialAccountsState {
  const FinancialAccountsInitial();
}

class FinancialAccountsLoading extends FinancialAccountsState {
  const FinancialAccountsLoading();
}

class FinancialAccountsLoaded extends FinancialAccountsState {
  final List<FinancialAccountEntity> accounts;
  final int currentPage;
  final int totalPages;
  final bool isRefreshing;
  final String? refreshError;

  const FinancialAccountsLoaded({
    required this.accounts,
    required this.currentPage,
    required this.totalPages,
    this.isRefreshing = false,
    this.refreshError,
  });

  FinancialAccountsLoaded copyWith({
    List<FinancialAccountEntity>? accounts,
    int? currentPage,
    int? totalPages,
    bool? isRefreshing,
    String? refreshError,
    bool clearRefreshError = false,
  }) {
    return FinancialAccountsLoaded(
      accounts: accounts ?? this.accounts,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      refreshError:
          clearRefreshError ? null : (refreshError ?? this.refreshError),
    );
  }

  @override
  List<Object?> get props => [
    accounts,
    currentPage,
    totalPages,
    isRefreshing,
    refreshError,
  ];
}

class FinancialAccountsError extends FinancialAccountsState {
  final String message;

  const FinancialAccountsError(this.message);

  @override
  List<Object?> get props => [message];
}

/// Estado emitido mientras se guarda una cuenta (crear/editar).
class FinancialAccountSaving extends FinancialAccountsState {
  final List<FinancialAccountEntity> previousAccounts;
  const FinancialAccountSaving({this.previousAccounts = const []});

  @override
  List<Object?> get props => [previousAccounts];
}

class FinancialAccountSaved extends FinancialAccountsState {
  final List<FinancialAccountEntity> accounts;
  const FinancialAccountSaved({this.accounts = const []});

  @override
  List<Object?> get props => [accounts];
}

class FinancialAccountSaveError extends FinancialAccountsState {
  final String message;
  final List<FinancialAccountEntity> previousAccounts;

  const FinancialAccountSaveError(
    this.message, {
    this.previousAccounts = const [],
  });

  @override
  List<Object?> get props => [message, previousAccounts];
}
