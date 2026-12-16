import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/widgets/account_statement/services/account_statement_pdf_service.dart';
import 'package:danilore_one_app/core/widgets/account_statement/services/account_statement_share_service.dart';
import 'package:danilore_one_app/core/widgets/account_statement_export_sheet.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/credit_account_card.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/customer_credits_table.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_detail/customer_credit_section.dart';

class _StubAppConfigCubit extends Cubit<AppConfigState>
    implements AppConfigCubit {
  _StubAppConfigCubit() : super(const AppConfigState());

  @override
  String get businessName => 'Agro Nico';

  @override
  String get businessTaxId => '20123456789';

  @override
  String get businessAddress => 'Av. Principal 123';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CustomerCreditReportEntity _buildSampleReport({int movementCount = 18}) {
  const account = CustomerCreditEntity(
    id: 'cred-1',
    customerRecordId: 'cust-1',
    customerName: 'Daniel Gordillo',
    customerDocument: '45678912',
    customerPhone: '987654321',
    creditLimit: 0,
    currentDebt: 61.0,
    isActive: true,
  );

  final movements = List<CreditMovementEntity>.generate(movementCount, (i) {
    final isCharge = i % 3 == 0;
    final isRefund = i == 5;
    return CreditMovementEntity(
      id: 'mov-$i',
      customerCreditId: 'cred-1',
      orderId: i.isEven ? 'ord-1' : 'ord-2',
      orderNumber: i.isEven ? 'B001-00000101' : 'NV01-00000202',
      movementType: isCharge ? 'CHARGE' : (isRefund ? 'REFUND' : 'PAYMENT'),
      amount: 10.0 + i,
      paymentMethod: isCharge ? null : 'Caja Principal',
      notes: 'Movimiento detallado #$i',
      createdAt: DateTime(2026, 12, 16, 10).subtract(Duration(days: i)),
      createdByName: 'Admin QA',
    );
  });

  final orders = [
    CustomerCreditOrderReport(
      orderId: 'ord-1',
      documentType: 'BOLETA',
      documentSeries: 'B001',
      documentNumber: 'B001-00000101',
      receiptNumber: 'B001-00000101',
      createdAt: DateTime(2026, 12, 15, 14, 30),
      warehouseName: 'Tienda Principal',
      status: 'COMPLETED',
      paymentStatus: 'PARTIAL',
      paymentMethod: 'CRÉDITO',
      subtotalAmount: 76.27,
      taxAmount: 13.73,
      discountAmount: 0.0,
      totalAmount: 90.0,
      amountPaid: 29.0,
      items: const [
        CustomerCreditOrderItemDetail(
          id: 'oi-1',
          orderId: 'ord-1',
          productName: 'Powerfol Potasio xLt',
          variantLabel: 'Presentación: 1 Lt',
          sku: 'PFP-001',
          quantity: 3,
          unitPrice: 25.0,
          subtotal: 75.0,
        ),
        CustomerCreditOrderItemDetail(
          id: 'oi-2',
          orderId: 'ord-1',
          productName: 'DIONAL',
          quantity: 1,
          unitPrice: 15.0,
          subtotal: 15.0,
        ),
      ],
      linkedMovements: [movements.first, movements[2]],
    ),
    CustomerCreditOrderReport(
      orderId: 'ord-2',
      documentType: 'NOTA_VENTA',
      documentSeries: 'NV01',
      documentNumber: 'NV01-00000202',
      receiptNumber: 'NV01-00000202',
      createdAt: DateTime(2026, 12, 10, 9, 15),
      warehouseName: 'Almacén Norte',
      status: 'COMPLETED',
      paymentStatus: 'PAID',
      paymentMethod: 'CRÉDITO',
      totalAmount: 12.0,
      amountPaid: 12.0,
      items: const [
        CustomerCreditOrderItemDetail(
          id: 'oi-3',
          orderId: 'ord-2',
          productName: 'DIONAL',
          quantity: 1,
          unitPrice: 12.0,
          subtotal: 12.0,
        ),
      ],
      linkedMovements: [movements[1]],
    ),
  ];

  return CustomerCreditReportEntity(
    account: account,
    movements: movements,
    orders: orders,
    productSummary: CustomerCreditReportEntity.buildProductSummary(orders),
    totalCharged: 102.0,
    totalPaid: 41.0,
    totalRefunded: 15.0,
    generatedAt: DateTime(2026, 12, 16, 12, 0),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es', null);
  });

  group('CustomerCreditReportEntity & Share/PDF', () {
    test(
      'buildProductSummary consolida productos y onlyPendingOrders filtra cancelados/pagados',
      () {
        final report = _buildSampleReport();

        expect(report.orders.length, 2);
        expect(report.pendingOrdersCount, 1);
        expect(report.totalUnitsCount, 5.0);
        expect(report.productSummary.length, 2);
        expect(report.productSummary.first.productName, 'Powerfol Potasio xLt');
        expect(report.productSummary.first.formattedQuantity, '3');
        expect(report.productSummary[1].productName, 'DIONAL');
        expect(report.productSummary[1].orderCount, 2);
        expect(report.productSummary[1].formattedQuantity, '2');

        final onlyPending = report.onlyPendingOrders();
        expect(onlyPending.orders.length, 1);
        expect(onlyPending.orders.single.receiptNumber, 'B001-00000101');
        expect(
          onlyPending.movements.every((m) => m.orderId == 'ord-1'),
          isTrue,
        );
      },
    );

    test(
      'buildStatementShareText incluye boletas, productos y más de 15 movimientos sin truncar',
      () {
        final report = _buildSampleReport(movementCount: 18);
        final items = report.movements.map(StatementItem.fromCustomer).toList();

        final text = AccountStatementShareService.buildStatementShareText(
          titularName: 'Daniel Gordillo',
          isSupplier: false,
          currencySymbol: 'S/',
          currentBalance: 61.0,
          totalCharged: 102.0,
          totalPaid: 41.0,
          items: items,
          customerReport: report,
        );

        expect(text, contains('BOLETA B001-00000101'));
        expect(text, contains('NOTA DE VENTA NV01-00000202'));
        expect(text, contains('Powerfol Potasio xLt (Presentación: 1 Lt)'));
        expect(text, contains('DIONAL'));
        expect(text, contains('MOVIMIENTOS REGISTRADOS (18):'));
        expect(text, contains('Movimiento detallado #17'));
      },
    );

    test(
      'AccountStatementPdfService genera PDF válido con pedidos, boletas, productos y caché sensible al filtro',
      () async {
        final service = AccountStatementPdfService();
        final report = _buildSampleReport(movementCount: 18);
        final items = report.movements.map(StatementItem.fromCustomer).toList();

        final pdfFull = await service.generatePdfBytes(
          businessName: 'Agro Nico',
          businessTaxId: '20123456789',
          businessAddress: 'Av. Principal 123',
          titularName: 'Daniel Gordillo',
          isSupplier: false,
          currencySymbol: 'S/',
          currentBalance: 61.0,
          totalCharged: 102.0,
          totalPaid: 41.0,
          items: items,
          customerReport: report,
        );

        expect(pdfFull, isNotEmpty);
        expect(utf8.decode(pdfFull.take(5).toList()), '%PDF-');

        final pendingOnly = report.onlyPendingOrders();
        final pdfFiltered = await service.generatePdfBytes(
          businessName: 'Agro Nico',
          businessTaxId: '20123456789',
          businessAddress: 'Av. Principal 123',
          titularName: 'Daniel Gordillo',
          isSupplier: false,
          currencySymbol: 'S/',
          currentBalance: 61.0,
          totalCharged: 102.0,
          totalPaid: 41.0,
          items: pendingOnly.movements.map(StatementItem.fromCustomer).toList(),
          customerReport: pendingOnly,
        );

        expect(pdfFiltered, isNotEmpty);
        expect(identical(pdfFull, pdfFiltered), isFalse);
      },
    );
  });

  group('UI integración Reporte Detallado en las 3 vistas', () {
    testWidgets(
      'AccountStatementExportSheet carga y muestra boletas, productos y >15 movimientos sin truncar',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final report = _buildSampleReport(movementCount: 18);

        await tester.pumpWidget(
          BlocProvider<AppConfigCubit>.value(
            value: _StubAppConfigCubit(),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder:
                      (context) => AccountStatementExportSheet(
                        titularName: 'Daniel Gordillo',
                        isSupplier: false,
                        currentBalance: 61.0,
                        totalCharged: 102.0,
                        totalPaid: 41.0,
                        items: const [],
                        loadCustomerReport:
                            ({String? dateFilter}) async => Right(report),
                      ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Reporte de Crédito Detallado'), findsOneWidget);
        expect(find.text('BOLETA B001-00000101'), findsOneWidget);
        expect(find.text('NOTA DE VENTA NV01-00000202'), findsOneWidget);
        expect(find.textContaining('Powerfol Potasio xLt'), findsWidgets);
        expect(find.text('18 total'), findsOneWidget);
        expect(find.textContaining('Movimiento detallado #17'), findsOneWidget);

        // Toggle "Solo con saldo pendiente" oculta la nota de venta ya pagada
        await tester.tap(find.text('Solo con saldo pendiente'));
        await tester.pumpAndSettle();

        expect(find.text('BOLETA B001-00000101'), findsOneWidget);
        expect(find.text('NOTA DE VENTA NV01-00000202'), findsNothing);
      },
    );

    testWidgets(
      'CustomerCreditSection incluye botón Generar Reporte Detallado',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CustomerCreditSection(
                  debt: 300.0,
                  limit: 0.0,
                  isActive: true,
                  creditId: 'cred-1',
                  customer: const CustomerEntity(
                    id: 'cust-1',
                    fullName: 'Julio nicolas',
                    phone: '999888777',
                  ),
                  movements: const [],
                  onPaymentRegistered: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Generar Reporte Detallado'), findsOneWidget);
      },
    );

    testWidgets(
      'CustomerCreditsTable y CreditAccountCard disparan onReportTap',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        CustomerCreditEntity? reportedFromTable;
        var reportedFromCard = false;

        const account = CustomerCreditEntity(
          id: 'cred-1',
          customerRecordId: 'cust-1',
          customerName: 'Daniel Gordillo',
          currentDebt: 61.0,
          creditLimit: 0.0,
          isActive: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    height: 300,
                    child: CustomerCreditsTable(
                      accounts: const [account],
                      onPayTap: (_) {},
                      onHistoryTap: (_) {},
                      onReportTap: (acc) => reportedFromTable = acc,
                      onEditTap: (_) {},
                      onToggleStatusTap: (_) {},
                      onCopy: (_, _) {},
                    ),
                  ),
                  CreditAccountCard(
                    account: account,
                    onTap: () {},
                    onHistoryTap: () {},
                    onReportTap: () => reportedFromCard = true,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.picture_as_pdf_rounded).first);
        await tester.pump();
        expect(reportedFromTable?.id, 'cred-1');

        await tester.tap(find.text('Reporte'));
        await tester.pump();
        expect(reportedFromCard, isTrue);
      },
    );
  });
}
