import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';

abstract class AccountMovementsState extends Equatable {
  const AccountMovementsState();

  @override
  List<Object?> get props => [];
}

class AccountMovementsInitial extends AccountMovementsState {
  const AccountMovementsInitial();
}

class AccountMovementsLoading extends AccountMovementsState {
  final List<AccountMovementEntity> previousMovements;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters? filters;

  const AccountMovementsLoading({
    this.previousMovements = const [],
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    this.filters,
  });

  @override
  List<Object?> get props => [
    previousMovements,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}

class AccountMovementsLoaded extends AccountMovementsState {
  final List<AccountMovementEntity> movements;
  final int currentPage;
  final int totalPages;
  final int? totalCount;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters filters;

  const AccountMovementsLoaded({
    required this.movements,
    required this.currentPage,
    required this.totalPages,
    this.totalCount,
    required this.totalIncome,
    required this.totalExpense,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    required this.filters,
  });

  @override
  List<Object?> get props => [
    movements,
    currentPage,
    totalPages,
    totalCount,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}

class AccountMovementsError extends AccountMovementsState {
  final String message;
  final List<AccountMovementEntity> previousMovements;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters? filters;

  const AccountMovementsError(
    this.message, {
    this.previousMovements = const [],
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    this.filters,
  });

  @override
  List<Object?> get props => [
    message,
    previousMovements,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}

/// Estado emitido mientras se guarda un movimiento.
class AccountMovementSaving extends AccountMovementsState {
  final List<AccountMovementEntity> previousMovements;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters? filters;

  const AccountMovementSaving({
    this.previousMovements = const [],
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    this.filters,
  });

  @override
  List<Object?> get props => [
    previousMovements,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}

class AccountMovementSaved extends AccountMovementsState {
  final List<AccountMovementEntity> previousMovements;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters? filters;

  const AccountMovementSaved({
    this.previousMovements = const [],
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    this.filters,
  });

  @override
  List<Object?> get props => [
    previousMovements,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}

class AccountMovementSaveError extends AccountMovementsState {
  final String message;
  final List<AccountMovementEntity> previousMovements;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;
  final MovementFilters? filters;

  const AccountMovementSaveError(
    this.message, {
    this.previousMovements = const [],
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
    this.filters,
  });

  @override
  List<Object?> get props => [
    message,
    previousMovements,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
    filters,
  ];
}
