/// Resumen de cobros agrupados por método de pago dentro de un turno.
class ShiftPaymentMethodSummary {
  final String paymentMethod;
  final int transactions;
  final double totalAmount;
  final double totalAmountBase;

  const ShiftPaymentMethodSummary({
    required this.paymentMethod,
    required this.transactions,
    required this.totalAmount,
    required this.totalAmountBase,
  });

  factory ShiftPaymentMethodSummary.fromJson(Map<String, dynamic> json) {
    return ShiftPaymentMethodSummary(
      paymentMethod: (json['payment_method'] as String?) ?? 'OTRO',
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      totalAmountBase: (json['total_amount_base'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Desglose contable y financiero completo de un turno de caja.
class ShiftBreakdownEntity {
  final String shiftId;
  final String accountId;
  final String accountName;
  final double? accountBalance;
  final String currencyCode;
  final String status;
  final double openingAmount;
  final double totalIncomes;
  final double totalExpenses;
  final double netAdjustments;
  final double expectedClosing;
  final List<ShiftPaymentMethodSummary> salesByMethod;

  const ShiftBreakdownEntity({
    required this.shiftId,
    required this.accountId,
    this.accountName = '',
    this.accountBalance,
    this.currencyCode = 'PEN',
    this.status = 'OPEN',
    required this.openingAmount,
    required this.totalIncomes,
    required this.totalExpenses,
    this.netAdjustments = 0.0,
    required this.expectedClosing,
    this.salesByMethod = const [],
  });

  /// Indica si el saldo contable real de la cuenta difiere del esperado del turno.
  bool get hasAccountDiscrepancy =>
      accountBalance != null &&
      (accountBalance! - expectedClosing).abs() >= 0.01;

  /// Diferencia entre el saldo actual de la cuenta y el saldo esperado del turno.
  double get accountDiscrepancy =>
      (accountBalance ?? expectedClosing) - expectedClosing;

  ShiftBreakdownEntity copyWith({
    String? accountName,
    double? accountBalance,
    String? currencyCode,
  }) {
    return ShiftBreakdownEntity(
      shiftId: shiftId,
      accountId: accountId,
      accountName: accountName ?? this.accountName,
      accountBalance: accountBalance ?? this.accountBalance,
      currencyCode: currencyCode ?? this.currencyCode,
      status: status,
      openingAmount: openingAmount,
      totalIncomes: totalIncomes,
      totalExpenses: totalExpenses,
      netAdjustments: netAdjustments,
      expectedClosing: expectedClosing,
      salesByMethod: salesByMethod,
    );
  }

  factory ShiftBreakdownEntity.fromJson(Map<String, dynamic> json) {
    final rawMethods = (json['sales_by_payment_method'] as List?) ?? const [];
    final methods =
        rawMethods
            .map(
              (e) => ShiftPaymentMethodSummary.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();

    final opening = (json['opening_amount'] as num?)?.toDouble() ?? 0.0;
    final incomes = (json['total_incomes'] as num?)?.toDouble() ?? 0.0;
    final expenses = (json['total_expenses'] as num?)?.toDouble() ?? 0.0;
    final adjustments = (json['net_adjustments'] as num?)?.toDouble() ?? 0.0;
    final expected =
        (json['expected_closing'] as num?)?.toDouble() ??
        (opening + incomes - expenses + adjustments);

    return ShiftBreakdownEntity(
      shiftId: (json['shift_id'] as String?) ?? '',
      accountId: (json['account_id'] as String?) ?? '',
      accountName: (json['account_name'] as String?) ?? '',
      accountBalance: (json['account_balance'] as num?)?.toDouble(),
      currencyCode: (json['currency_code'] as String?) ?? 'PEN',
      status: (json['status'] as String?) ?? 'OPEN',
      openingAmount: opening,
      totalIncomes: incomes,
      totalExpenses: expenses,
      netAdjustments: adjustments,
      expectedClosing: expected,
      salesByMethod: methods,
    );
  }
}
