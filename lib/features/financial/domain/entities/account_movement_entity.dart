import 'package:equatable/equatable.dart';

/// Entidad inmutable que representa un Movimiento de Cuenta en el dominio.
/// La UI y los casos de uso interactúan exclusivamente con esta clase.
class AccountMovementEntity extends Equatable {
  final String id;
  final String? accountId;
  final String movementType; // Ej: 'INCOME', 'EXPENSE'
  final double amount;
  final String description;
  final String? referenceType;
  final String? referenceId;
  final DateTime createdAt;
  final String? shiftId;

  // Multimoneda
  final String currencyCode;
  final double exchangeRate;
  final double amountBase;

  // Datos desnormalizados de relaciones (read-only, no son FK de escritura)
  final String? accountName;
  final String? accountType;
  final String? createdByName;

  const AccountMovementEntity({
    required this.id,
    this.accountId,
    required this.movementType,
    required this.amount,
    required this.description,
    this.referenceType,
    this.referenceId,
    required this.createdAt,
    this.shiftId,
    this.currencyCode = 'PEN',
    this.exchangeRate = 1.0,
    this.amountBase = 0.0,
    this.accountName,
    this.accountType,
    this.createdByName,
  });

  @override
  List<Object?> get props => [
    id,
    accountId,
    movementType,
    amount,
    description,
    referenceType,
    referenceId,
    createdAt,
    shiftId,
    currencyCode,
    exchangeRate,
    amountBase,
    accountName,
    accountType,
    createdByName,
  ];

  @override
  String toString() =>
      'AccountMovementEntity(id: $id, movementType: $movementType, amount: $amount $currencyCode)';
}
