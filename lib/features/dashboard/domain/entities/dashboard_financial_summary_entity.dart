import 'package:equatable/equatable.dart';

/// Posición financiera consolidada del negocio retornada en 1-RTT por
/// `get_dashboard_bundle_rpc` -> `financial_summary`.
///
/// Consolida totales globales reales (sin truncar al Top 5 visualizado):
/// - Cuentas por Cobrar (`customer_credits`)
/// - Cuentas por Pagar (`supplier_credits` + `purchase_orders` pendientes)
/// - Liquidez en Tesorería (`financial_accounts` PEN / USD)
/// - Gastos y Compras del período seleccionado
/// - Capital inmovilizado global en inventario sin rotación
class DashboardFinancialSummaryEntity extends Equatable {
  final double receivablesTotal;
  final int receivablesCount;
  final double payablesSupplierCredits;
  final int payablesSupplierCount;
  final double payablesOverdue;
  final double payablesPoPending;
  final int payablesPoCount;
  final double payablesTotal;
  final double treasuryPen;
  final double treasuryUsd;
  final int treasuryAccountsCount;
  final double periodExpenses;
  final double periodPurchases;
  final double stagnantTotalCapital;
  final int stagnantTotalCount;

  const DashboardFinancialSummaryEntity({
    this.receivablesTotal = 0.0,
    this.receivablesCount = 0,
    this.payablesSupplierCredits = 0.0,
    this.payablesSupplierCount = 0,
    this.payablesOverdue = 0.0,
    this.payablesPoPending = 0.0,
    this.payablesPoCount = 0,
    this.payablesTotal = 0.0,
    this.treasuryPen = 0.0,
    this.treasuryUsd = 0.0,
    this.treasuryAccountsCount = 0,
    this.periodExpenses = 0.0,
    this.periodPurchases = 0.0,
    this.stagnantTotalCapital = 0.0,
    this.stagnantTotalCount = 0,
  });

  /// Utilidad neta estimada del período = Ganancia Bruta - Gastos Operativos.
  double netProfitFor(double grossProfit) => grossProfit - periodExpenses;

  /// Posición neta operativa en moneda base = (Tesorería + Por Cobrar) - Por Pagar.
  double get netWorkingPosition =>
      (treasuryPen + receivablesTotal) - payablesTotal;

  DashboardFinancialSummaryEntity copyWith({
    double? receivablesTotal,
    int? receivablesCount,
    double? payablesSupplierCredits,
    int? payablesSupplierCount,
    double? payablesOverdue,
    double? payablesPoPending,
    int? payablesPoCount,
    double? payablesTotal,
    double? treasuryPen,
    double? treasuryUsd,
    int? treasuryAccountsCount,
    double? periodExpenses,
    double? periodPurchases,
    double? stagnantTotalCapital,
    int? stagnantTotalCount,
  }) {
    return DashboardFinancialSummaryEntity(
      receivablesTotal: receivablesTotal ?? this.receivablesTotal,
      receivablesCount: receivablesCount ?? this.receivablesCount,
      payablesSupplierCredits:
          payablesSupplierCredits ?? this.payablesSupplierCredits,
      payablesSupplierCount:
          payablesSupplierCount ?? this.payablesSupplierCount,
      payablesOverdue: payablesOverdue ?? this.payablesOverdue,
      payablesPoPending: payablesPoPending ?? this.payablesPoPending,
      payablesPoCount: payablesPoCount ?? this.payablesPoCount,
      payablesTotal: payablesTotal ?? this.payablesTotal,
      treasuryPen: treasuryPen ?? this.treasuryPen,
      treasuryUsd: treasuryUsd ?? this.treasuryUsd,
      treasuryAccountsCount:
          treasuryAccountsCount ?? this.treasuryAccountsCount,
      periodExpenses: periodExpenses ?? this.periodExpenses,
      periodPurchases: periodPurchases ?? this.periodPurchases,
      stagnantTotalCapital: stagnantTotalCapital ?? this.stagnantTotalCapital,
      stagnantTotalCount: stagnantTotalCount ?? this.stagnantTotalCount,
    );
  }

  @override
  List<Object?> get props => [
    receivablesTotal,
    receivablesCount,
    payablesSupplierCredits,
    payablesSupplierCount,
    payablesOverdue,
    payablesPoPending,
    payablesPoCount,
    payablesTotal,
    treasuryPen,
    treasuryUsd,
    treasuryAccountsCount,
    periodExpenses,
    periodPurchases,
    stagnantTotalCapital,
    stagnantTotalCount,
  ];
}
