import 'package:equatable/equatable.dart';

/// Crédito / cuenta por pagar vigente con un proveedor (`supplier_credits`).
class SupplierCreditPayableEntity extends Equatable {
  final String creditId;
  final String supplierId;
  final String supplierName;
  final String? supplierRuc;
  final String? supplierPhone;
  final double currentDebt;
  final double creditLimit;
  final int paymentTermsDays;
  final int daysWithDebt;
  final DateTime? nextDueDate;
  final bool isOverdue;

  const SupplierCreditPayableEntity({
    required this.creditId,
    required this.supplierId,
    required this.supplierName,
    this.supplierRuc,
    this.supplierPhone,
    required this.currentDebt,
    this.creditLimit = 0.0,
    this.paymentTermsDays = 30,
    this.daysWithDebt = 0,
    this.nextDueDate,
    this.isOverdue = false,
  });

  /// Nivel de urgencia del compromiso por pagar con el proveedor.
  /// - `'overdue'`: Tiene cargos con `due_date` vencido.
  /// - `'due_soon'`: Vence dentro de los próximos 7 días o excede 85% del límite.
  /// - `'ok'`: Dentro de plazo normal.
  String get statusKey {
    if (isOverdue) return 'overdue';
    if (nextDueDate != null) {
      final daysUntilDue = nextDueDate!.difference(DateTime.now()).inDays;
      if (daysUntilDue < 0) return 'overdue';
      if (daysUntilDue <= 7) return 'due_soon';
    }
    if (creditLimit > 0 && currentDebt >= creditLimit * 0.85) {
      return 'due_soon';
    }
    return 'ok';
  }

  /// Porcentaje utilizado de la línea de crédito con el proveedor (0.0 a 1.0+).
  double get utilizationRatio =>
      creditLimit > 0 ? (currentDebt / creditLimit) : 0.0;

  @override
  List<Object?> get props => [
    creditId,
    supplierId,
    supplierName,
    supplierRuc,
    supplierPhone,
    currentDebt,
    creditLimit,
    paymentTermsDays,
    daysWithDebt,
    nextDueDate,
    isOverdue,
  ];
}
