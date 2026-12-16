import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/widgets/account_statement_export_sheet.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/customers/domain/usecases/customer_credit_usecase.dart';

/// Lanzador centralizado del Reporte Detallado de Crédito del Cliente
/// (pedidos, boletas, productos y movimientos completos).
class CustomerCreditReportLauncher {
  const CustomerCreditReportLauncher._();

  static Future<void> show(
    BuildContext context, {
    required String creditId,
    required String customerId,
    required String customerName,
    double currentDebt = 0.0,
    double totalCharged = 0.0,
    double totalPaid = 0.0,
    String? phone,
    List<CreditMovementEntity> initialMovements = const [],
  }) {
    final resolvedName =
        customerName.trim().isNotEmpty ? customerName.trim() : 'Cliente';

    return AccountStatementExportSheet.show(
      context,
      titularName: resolvedName,
      isSupplier: false,
      currentBalance: currentDebt,
      totalCharged: totalCharged,
      totalPaid: totalPaid,
      phone: phone,
      items: initialMovements
          .map((m) => StatementItem.fromCustomer(m))
          .toList(growable: false),
      loadCustomerReport:
          ({String? dateFilter}) => sl<GetDetailedCreditReportUseCase>()(
            creditId: creditId,
            customerId: customerId,
            dateFilter: dateFilter,
          ),
    );
  }
}
