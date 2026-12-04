import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';

/// Parámetros de filtrado para la consulta de movimientos.
class MovementFilters extends Equatable {
  final String filterType; // 'Todos', 'INCOME', 'EXPENSE'
  final String filterAccountId; // 'Todas' o un UUID
  final String searchText;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  const MovementFilters({
    this.filterType = 'Todos',
    this.filterAccountId = 'Todas',
    this.searchText = '',
    this.dateFrom,
    this.dateTo,
  });

  MovementFilters copyWith({
    String? filterType,
    String? filterAccountId,
    String? searchText,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool clearDates = false,
  }) {
    return MovementFilters(
      filterType: filterType ?? this.filterType,
      filterAccountId: filterAccountId ?? this.filterAccountId,
      searchText: searchText ?? this.searchText,
      dateFrom: clearDates ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDates ? null : (dateTo ?? this.dateTo),
    );
  }

  @override
  List<Object?> get props => [
    filterType,
    filterAccountId,
    searchText,
    dateFrom,
    dateTo,
  ];
}

/// Totales agregados para el conjunto de movimientos filtrado.
class MovementTotals extends Equatable {
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;

  const MovementTotals({
    required this.totalIncome,
    required this.totalExpense,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
  });

  @override
  List<Object?> get props => [
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
  ];
}

/// Resultado paginado de la consulta de movimientos (incluye totales del bundle RPC).
class MovementPageResult extends Equatable {
  final List<AccountMovementEntity> items;
  final int totalCount;
  final double totalIncome;
  final double totalExpense;
  final String currencyCode;
  final bool isMixedCurrency;

  const MovementPageResult({
    required this.items,
    required this.totalCount,
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.currencyCode = 'PEN',
    this.isMixedCurrency = false,
  });

  @override
  List<Object?> get props => [
    items,
    totalCount,
    totalIncome,
    totalExpense,
    currencyCode,
    isMixedCurrency,
  ];
}

/// Contrato abstracto para la persistencia de Movimientos de Cuenta.
/// La capa de dominio depende de esta interfaz; la implementación concreta
/// vive en data/repositories_impl/.
abstract class AccountMovementsRepository {
  /// Retorna una página de movimientos junto con totales y conteo en 1 RTT.
  Future<MovementPageResult> getMovements({
    required MovementFilters filters,
    required int page,
    required int pageSize,
  });

  /// Retorna el conteo total de movimientos para la paginación.
  Future<int> getMovementsCount({required MovementFilters filters});

  /// Retorna los totales de ingresos y egresos del conjunto filtrado.
  Future<MovementTotals> getMovementTotals({required MovementFilters filters});

  /// Registra un movimiento de cuenta manual (ingreso o egreso) y actualiza el saldo de la cuenta.
  Future<void> registerManualMovement({
    required String profileId,
    required String accountId,
    required String movementType,
    required double amount,
    required String description,
  });

  /// Retorna un movimiento financiero puntual por su ID (para deep-linking).
  Future<AccountMovementEntity?> getMovementById(String id);

  /// Realiza una transferencia de fondos entre dos cuentas, actualizando saldos y registrando ambos movimientos.
  Future<void> transferFunds({
    required String profileId,
    required String sourceAccountId,
    required String destAccountId,
    required double amount,
    required String description,
  });
}
