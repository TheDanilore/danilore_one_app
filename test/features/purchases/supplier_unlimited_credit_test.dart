import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_order_form/purchase_order_form_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credits/supplier_credit_card.dart';

void main() {
  group('SupplierCreditEntity (crédito ilimitado)', () {
    test('trata creditLimit <= 0 como ilimitado sin límite ni saturación', () {
      const account = SupplierCreditEntity(
        creditId: 'cred-1',
        supplierId: 'sup-1',
        supplierName: 'Agrevo',
        creditLimit: 0.0,
        currentDebt: 750.0,
        isActive: true,
      );

      expect(account.isUnlimited, isTrue);
      expect(account.availableCredit, double.infinity);
      expect(account.usagePercent, 0.0);
      expect(account.isMaxedOut, isFalse);
    });

    test('calcula disponible, uso y saturación cuando creditLimit > 0', () {
      const account = SupplierCreditEntity(
        creditId: 'cred-2',
        supplierId: 'sup-2',
        supplierName: 'Distribuidora Sur',
        creditLimit: 1000.0,
        currentDebt: 1000.0,
        isActive: true,
      );

      expect(account.isUnlimited, isFalse);
      expect(account.availableCredit, 0.0);
      expect(account.usagePercent, 1.0);
      expect(account.isMaxedOut, isTrue);
    });
  });

  group('PurchaseOrderFormLoaded.creditWarningMessage', () {
    const sampleItem = InventoryEntryItemEntity(
      productId: 'prod-1',
      productName: 'Producto Test',
      variantId: 'var-1',
      variantLabel: 'Estándar',
      usesBatches: false,
      quantity: 2.0,
      unitCost: 250.0,
      batchNumber: '',
    );

    test(
      'permite orden a CRÉDITO cuando el proveedor tiene límite ilimitado (0.0)',
      () {
        const state = PurchaseOrderFormLoaded(
          suppliers: [
            {'id': 'sup-1', 'name': 'Agrevo'},
          ],
          warehouses: [],
          accounts: [],
          items: [sampleItem],
          selectedSupplierId: 'sup-1',
          paymentMode: 'CRÉDITO',
          paymentStatus: 'PENDING',
          supplierCreditsBySupplierId: {
            'sup-1': {
              'id': 'cred-1',
              'supplier_id': 'sup-1',
              'credit_limit': 0.0,
              'current_debt': 500.0,
              'is_active': true,
            },
          },
        );

        expect(state.creditWarningMessage, isNull);
      },
    );

    test(
      'muestra alerta si crédito está inactivo, no existe o excede límite finito',
      () {
        const missingState = PurchaseOrderFormLoaded(
          suppliers: [],
          warehouses: [],
          accounts: [],
          items: [sampleItem],
          selectedSupplierId: 'sup-1',
          paymentMode: 'CRÉDITO',
          paymentStatus: 'PENDING',
        );
        expect(
          missingState.creditWarningMessage,
          contains('no tiene una línea de crédito registrada'),
        );

        const inactiveState = PurchaseOrderFormLoaded(
          suppliers: [],
          warehouses: [],
          accounts: [],
          items: [sampleItem],
          selectedSupplierId: 'sup-1',
          paymentMode: 'CRÉDITO',
          paymentStatus: 'PENDING',
          supplierCreditsBySupplierId: {
            'sup-1': {
              'id': 'cred-1',
              'supplier_id': 'sup-1',
              'credit_limit': 0.0,
              'current_debt': 0.0,
              'is_active': false,
            },
          },
        );
        expect(inactiveState.creditWarningMessage, contains('inactiva'));

        const exceededState = PurchaseOrderFormLoaded(
          suppliers: [],
          warehouses: [],
          accounts: [],
          items: [sampleItem],
          selectedSupplierId: 'sup-1',
          paymentMode: 'CRÉDITO',
          paymentStatus: 'PENDING',
          supplierCreditsBySupplierId: {
            'sup-1': {
              'id': 'cred-1',
              'supplier_id': 'sup-1',
              'credit_limit': 600.0,
              'current_debt': 200.0,
              'is_active': true,
            },
          },
        );
        expect(
          exceededState.creditWarningMessage,
          contains('Límite de crédito excedido'),
        );
      },
    );
  });

  testWidgets('SupplierCreditCard muestra crédito ilimitado sin "Infinity"', (
    tester,
  ) async {
    const unlimitedAccount = SupplierCreditEntity(
      creditId: 'cred-1',
      supplierId: 'sup-1',
      supplierName: 'Agrevo',
      creditLimit: 0.0,
      currentDebt: 150.0,
      isActive: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupplierCreditCard(account: unlimitedAccount, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Ilimitado'), findsOneWidget);
    expect(find.text('Límite: Sin límite (∞)'), findsOneWidget);
    expect(find.textContaining('Infinity'), findsNothing);
  });
}
