import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';

/// Modelo transversal para representar un movimiento en el estado de cuenta.
class StatementItem {
  final DateTime? date;
  final bool isCharge;
  final double amount;
  final String? method;
  final String? notes;
  final String? user;
  final String? movementType;
  final String? orderId;
  final String? orderNumber;

  const StatementItem({
    required this.date,
    required this.isCharge,
    required this.amount,
    this.method,
    this.notes,
    this.user,
    this.movementType,
    this.orderId,
    this.orderNumber,
  });

  bool get isRefund => movementType?.toUpperCase() == 'REFUND';

  String get typeBadgeLabel =>
      isCharge ? 'CARGO' : (isRefund ? 'REVERSIÓN' : 'ABONO');

  factory StatementItem.fromCustomer(CreditMovementEntity m) {
    return StatementItem(
      date: m.createdAt,
      isCharge: m.movementType.toUpperCase() == 'CHARGE',
      amount: m.amount,
      method: m.paymentMethod ?? m.orderPaymentMethod,
      notes: m.notes,
      user: m.createdByName,
      movementType: m.movementType,
      orderId: m.orderId,
      orderNumber: m.orderNumber,
    );
  }

  factory StatementItem.fromSupplier(SupplierCreditMovementEntity m) {
    return StatementItem(
      date: m.createdAt,
      isCharge: m.isCharge,
      amount: m.amount,
      method: m.paymentMethod,
      notes: m.notes,
      user: m.createdByName,
      movementType: m.isCharge ? 'CHARGE' : 'PAYMENT',
    );
  }
}
