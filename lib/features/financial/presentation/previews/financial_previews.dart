import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/previews/app_preview_annotations.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/account_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/accounts_global_balance_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movement_detail_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_dashboard_summary.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shift_detail_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shifts_tab.dart';

final DateTime _previewDate = DateTime(2026, 12, 1, 14, 35);

final List<FinancialAccountEntity> _mockAccounts = [
  FinancialAccountEntity(
    id: 'acc-yape',
    name: 'Yape',
    type: 'DIGITAL',
    balance: 2961.40,
    isActive: true,
    currencyCode: 'PEN',
    createdAt: _previewDate,
  ),
  FinancialAccountEntity(
    id: 'acc-caja',
    name: 'Caja Principal',
    type: 'CAJA',
    balance: 3525.20,
    isActive: true,
    currencyCode: 'PEN',
    warehouseId: 'wh-1',
    warehouseName: 'Tienda Principal',
    createdAt: _previewDate,
  ),
  FinancialAccountEntity(
    id: 'acc-bcp-usd',
    name: 'BCP Dólares',
    type: 'BANCO',
    balance: 500.00,
    isActive: true,
    currencyCode: 'USD',
    createdAt: _previewDate,
  ),
];

final FinancialAccountEntity _mockInactiveAccount = FinancialAccountEntity(
  id: 'acc-inactive',
  name: 'Caja Secundaria',
  type: 'CAJA',
  balance: 999.00,
  isActive: false,
  currencyCode: 'PEN',
  warehouseId: 'wh-1',
  warehouseName: 'Tienda Principal',
  createdAt: _previewDate,
);

final AccountMovementEntity _mockIncomeMovement = AccountMovementEntity(
  id: 'mov-income-001',
  accountId: 'acc-caja',
  movementType: 'INCOME',
  amount: 175.00,
  description: 'Venta POS NV01-00000018',
  referenceType: 'POS_SALE',
  createdAt: _previewDate,
  currencyCode: 'PEN',
  accountName: 'Caja Principal',
  createdByName: 'Lorenzo',
);

final AccountMovementEntity _mockExpenseMovement = AccountMovementEntity(
  id: 'mov-expense-002',
  accountId: 'acc-caja',
  movementType: 'EXPENSE',
  amount: 1200.00,
  description: 'Compra de inventario a proveedor mayorista',
  referenceType: 'MANUAL',
  createdAt: _previewDate,
  currencyCode: 'PEN',
  accountName: 'Caja Principal',
  createdByName: 'Lorenzo',
);

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Global Balance Hero · Consolidado',
  size: Size(392, 224),
)
Widget accountsGlobalBalanceCardSelectedPreview() {
  return AccountsGlobalBalanceCard(
    activeAccounts: _mockAccounts,
    isSelected: true,
    onTap: () {},
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Global Balance Hero · Filtrado',
  size: Size(392, 224),
)
Widget accountsGlobalBalanceCardUnselectedPreview() {
  return AccountsGlobalBalanceCard(
    activeAccounts: _mockAccounts,
    isSelected: false,
    onTap: () {},
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Account Card · Activa',
  size: Size(392, 118),
)
Widget accountCardActivePreview() {
  return AccountCard(
    account: _mockAccounts[0],
    isSelected: false,
    onTap: () {},
    onEdit: () {},
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Account Card · Seleccionada',
  size: Size(392, 126),
)
Widget accountCardSelectedPreview() {
  return AccountCard(
    account: _mockAccounts[1],
    isSelected: true,
    onTap: () {},
    onEdit: () {},
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Account Card · Inactiva',
  size: Size(392, 118),
)
Widget accountCardInactivePreview() {
  return AccountCard(
    account: _mockInactiveAccount,
    isSelected: false,
    onTap: () {},
    onEdit: () {},
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Movements KPI Summary',
  size: Size(760, 156),
)
Widget movementsDashboardSummaryPreview() {
  return const MovementsDashboardSummary(
    totalIncome: 26145.80,
    totalExpense: 19194.20,
    currencyCode: 'PEN',
  );
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Movement Card · Ingreso',
  size: Size(412, 124),
)
Widget movementsCardIncomePreview() {
  return MovementsCard(movement: _mockIncomeMovement, onTap: () {});
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Movement Card · Egreso',
  size: Size(412, 132),
)
Widget movementsCardExpensePreview() {
  return MovementsCard(movement: _mockExpenseMovement, onTap: () {});
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Movement Detail Sheet',
  size: Size(460, 560),
)
Widget movementDetailSheetPreview() {
  return MovementDetailSheet(movement: _mockExpenseMovement, onClose: () {});
}

final CashShiftEntity _mockOpenShift = CashShiftEntity(
  id: 'shift-open-1',
  status: CashShiftStatus.open,
  openingAmount: 150.00,
  openedAt: DateTime(2026, 12, 1, 8, 30),
  accountId: 'acc-caja',
  accountName: 'Caja Principal',
  openedByName: 'Lorenzo',
);

final CashShiftEntity _mockClosedShift = CashShiftEntity(
  id: 'shift-closed-2',
  status: CashShiftStatus.closed,
  openingAmount: 15.00,
  expectedAmount: 3315.00,
  actualAmount: 3315.00,
  differenceAmount: 0.00,
  openedAt: DateTime(2026, 9, 8, 23, 2),
  closedAt: DateTime(2026, 9, 9, 7, 15),
  accountId: 'acc-caja',
  accountName: 'Caja Principal',
  openedByName: 'Lorenzo',
  closedByName: 'Lorenzo',
  notes: 'Cuadre nocturno sin incidencias.',
);

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Shift Card · Abierto',
  size: Size(412, 174),
)
Widget shiftCardOpenPreview() {
  return ShiftCard(shift: _mockOpenShift, onTap: () {}, onClose: () async {});
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Shift Card · Cerrado',
  size: Size(412, 174),
)
Widget shiftCardClosedPreview() {
  return ShiftCard(shift: _mockClosedShift, onTap: () {});
}

@LightDarkPreview(
  group: 'Financial Treasury',
  name: 'Shift Detail Sheet',
  size: Size(460, 560),
)
Widget shiftDetailSheetPreview() {
  return ShiftDetailSheet(shift: _mockClosedShift, onClose: () {});
}
