part of 'account_statement_pdf_service.dart';

pw.Widget _buildDocumentHeader({
  required String businessName,
  required String businessTaxId,
  required String businessAddress,
  required bool isSupplier,
  required bool isDetailedCustomerReport,
  required String nowStr,
}) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              businessName.isNotEmpty ? businessName : 'MI NEGOCIO',
              style: const pw.TextStyle(
                fontSize: 17,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
            if (businessTaxId.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                'RUC: $businessTaxId',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            if (businessAddress.isNotEmpty) ...[
              pw.SizedBox(height: 1),
              pw.Text(
                businessAddress,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      ),
      pw.SizedBox(width: 12),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.blueGrey800, width: 1.2),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              isDetailedCustomerReport
                  ? 'REPORTE DE CRÉDITO'
                  : 'ESTADO DE CUENTA',
              style: const pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blueGrey900,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              isSupplier ? 'CRÉDITO PROVEEDOR' : 'DETALLADO DE CLIENTE',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              nowStr,
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColors.grey600,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

pw.Widget _buildAccountSummaryCard({
  required String titularName,
  required bool isSupplier,
  required String currencySymbol,
  required double currentBalance,
  required double totalCharged,
  required double totalPaid,
  CustomerCreditReportEntity? customerReport,
}) {
  final account = customerReport?.account;
  final hasDoc =
      account?.customerDocument != null &&
      account!.customerDocument!.trim().isNotEmpty;
  final hasPhone =
      account?.customerPhone != null &&
      account!.customerPhone!.trim().isNotEmpty;
  final limitStr =
      account == null
          ? null
          : (account.isUnlimited
              ? 'Sin límite'
              : '$currencySymbol ${account.creditLimit.toStringAsFixed(2)}');
  final availStr =
      account == null
          ? null
          : (account.isUnlimited
              ? 'Ilimitado'
              : '$currencySymbol ${account.availableCredit.toStringAsFixed(2)}');

  return pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(
      color: PdfColors.grey100,
      borderRadius: pw.BorderRadius.circular(6),
      border: pw.Border.all(color: PdfColors.grey300),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Titular: $titularName',
                    style: const pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    [
                      'Tipo: ${isSupplier ? "Proveedor" : "Cliente"}',
                      if (hasDoc) 'Doc: ${account.customerDocument!.trim()}',
                      if (hasPhone) 'Tel: ${account.customerPhone!.trim()}',
                      if (account != null)
                        'Estado: ${account.isActive ? "Activa" : "Suspendida"}',
                    ].join('  ·  '),
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.grey800,
                    ),
                  ),
                ],
              ),
            ),
            pw.Row(
              children: [
                _buildPdfKpi(
                  'Total Cargos',
                  '$currencySymbol ${totalCharged.toStringAsFixed(2)}',
                ),
                pw.SizedBox(width: 12),
                _buildPdfKpi(
                  'Total Pagado',
                  '$currencySymbol ${totalPaid.toStringAsFixed(2)}',
                  color: PdfColors.green800,
                ),
                pw.SizedBox(width: 12),
                _buildPdfKpi(
                  'Saldo Actual',
                  '$currencySymbol ${currentBalance.toStringAsFixed(2)}',
                  isHighlight: currentBalance > 0,
                ),
              ],
            ),
          ],
        ),
        if (customerReport != null) ...[
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Límite: ${limitStr ?? '-'}  ·  Disponible: ${availStr ?? '-'}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey800,
                  ),
                ),
                pw.Text(
                  'Pedidos/Boletas: ${customerReport.orders.length}  ·  '
                  'Pendientes: ${customerReport.pendingOrdersCount}  ·  '
                  'Unidades: ${_fmtQty(customerReport.totalUnitsCount)}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blueGrey800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

List<pw.Widget> _buildCustomerOrdersAndProductsSections({
  required CustomerCreditReportEntity customerReport,
  required String currencySymbol,
}) {
  final widgets = <pw.Widget>[
    _buildSectionTitle(
      'DETALLE DE PEDIDOS, BOLETAS Y PRODUCTOS',
      trailing: '${customerReport.orders.length} comprobantes',
    ),
    pw.SizedBox(height: 6),
  ];

  if (customerReport.orders.isEmpty) {
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(5),
        ),
        child: pw.Text(
          'No se encontraron pedidos o comprobantes asociados en este periodo.',
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
      ),
    );
    widgets.add(pw.SizedBox(height: 12));
    return widgets;
  }

  final dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es');
  final shortFmt = DateFormat('dd/MM/yy', 'es');

  for (final order in customerReport.orders) {
    final oSym = order.currencySymbol;
    final oDate =
        order.effectiveDate != null
            ? dateFmt.format(order.effectiveDate!)
            : '-';
    final statusBadgeBg =
        order.isCancelled
            ? PdfColors.red50
            : (order.pendingAmount > 0 ? PdfColors.amber50 : PdfColors.green50);
    final statusTextColor =
        order.isCancelled
            ? PdfColors.red800
            : (order.pendingAmount > 0
                ? PdfColors.orange900
                : PdfColors.green800);

    // Cabecera de boleta/pedido (emitida por separado para evitar desbordes de MultiPage)
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const pw.BoxDecoration(
          color: PdfColors.blueGrey50,
          border: pw.Border(
            top: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
            left: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
            right: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    order.displayDocumentTitle,
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                  pw.Text(
                    [
                      'Fecha: $oDate',
                      'Método: ${order.paymentMethod}',
                      if (order.warehouseName != null &&
                          order.warehouseName!.isNotEmpty)
                        'Sede: ${order.warehouseName!}',
                    ].join('  ·  '),
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 3,
              ),
              decoration: pw.BoxDecoration(
                color: statusBadgeBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: statusTextColor, width: 0.5),
              ),
              child: pw.Text(
                order.paymentStatusLabel.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: statusTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (order.items.isNotEmpty) {
      widgets.add(
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.9),
            1: const pw.FlexColumnWidth(3.6),
            2: const pw.FlexColumnWidth(1.1),
            3: const pw.FlexColumnWidth(1.0),
            4: const pw.FlexColumnWidth(1.2),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              children: [
                _buildPdfCell(
                  'CANT.',
                  isHeader: true,
                  align: pw.TextAlign.center,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  'PRODUCTO / VARIANTE / SKU',
                  isHeader: true,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  'P. UNIT.',
                  isHeader: true,
                  align: pw.TextAlign.right,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  'DSCTO.',
                  isHeader: true,
                  align: pw.TextAlign.right,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  'SUBTOTAL',
                  isHeader: true,
                  align: pw.TextAlign.right,
                  fontSize: 7.5,
                ),
              ],
            ),
            ...order.items.map(
              (item) => pw.TableRow(
                children: [
                  _buildPdfCell(
                    item.formattedQuantity,
                    align: pw.TextAlign.center,
                    fontSize: 7.5,
                  ),
                  _buildPdfCell(item.fullDescription, fontSize: 7.5),
                  _buildPdfCell(
                    '$oSym ${item.unitPrice.toStringAsFixed(2)}',
                    align: pw.TextAlign.right,
                    fontSize: 7.5,
                  ),
                  _buildPdfCell(
                    item.discountAmount > 0
                        ? '$oSym ${item.discountAmount.toStringAsFixed(2)}'
                        : '-',
                    align: pw.TextAlign.right,
                    fontSize: 7.5,
                  ),
                  _buildPdfCell(
                    '$oSym ${item.subtotal.toStringAsFixed(2)}',
                    align: pw.TextAlign.right,
                    fontSize: 7.5,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      widgets.add(
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
              right: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
            ),
          ),
          child: pw.Text(
            'Sin detalle de productos registrado para este comprobante.',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
          ),
        ),
      );
    }

    // Pie del comprobante con totales fiscales, pagado y abonos vinculados
    final orderPayments = order.linkedMovements
        .where((m) => m.movementType.toUpperCase() != 'CHARGE')
        .toList(growable: false);
    widgets.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const pw.BoxDecoration(
          color: PdfColors.grey50,
          border: pw.Border(
            left: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
            right: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
            bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.7),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  [
                    if (order.subtotalAmount > 0)
                      'Op. Grav./Subt: $oSym ${order.subtotalAmount.toStringAsFixed(2)}',
                    if (order.taxAmount > 0)
                      'IGV: $oSym ${order.taxAmount.toStringAsFixed(2)}',
                    if (order.discountAmount > 0)
                      'Dscto.: -$oSym ${order.discountAmount.toStringAsFixed(2)}',
                  ].join('  ·  '),
                  style: const pw.TextStyle(
                    fontSize: 7.5,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  'Total: $oSym ${order.totalAmount.toStringAsFixed(2)}  |  '
                  'Pagado: $oSym ${order.amountPaid.toStringAsFixed(2)}  |  '
                  'Pendiente: $oSym ${order.pendingAmount.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color:
                        order.pendingAmount > 0
                            ? PdfColors.red800
                            : PdfColors.green800,
                  ),
                ),
              ],
            ),
            if (orderPayments.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                'Abonos / ajustes vinculados: ${orderPayments.map((p) {
                  final dt = p.createdAt != null ? shortFmt.format(p.createdAt!) : '-';
                  final label = p.movementType.toUpperCase() == 'REFUND' ? 'Rev.' : 'Abono';
                  final method = p.paymentMethod ?? p.orderPaymentMethod ?? '';
                  return '$dt $label $currencySymbol ${p.amount.toStringAsFixed(2)}${method.isNotEmpty ? ' ($method)' : ''}';
                }).join(' · ')}',
                style: const pw.TextStyle(
                  fontSize: 7.2,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    widgets.add(pw.SizedBox(height: 8));
  }

  return widgets;
}

pw.Widget _buildProductSummarySection({
  required List<CustomerCreditProductSummary> products,
  required String currencySymbol,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      _buildSectionTitle(
        'CONSOLIDADO DE PRODUCTOS ADQUIRIDOS',
        trailing: '${products.length} productos',
      ),
      pw.SizedBox(height: 6),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        columnWidths: {
          0: const pw.FlexColumnWidth(3.8),
          1: const pw.FlexColumnWidth(1.0),
          2: const pw.FlexColumnWidth(1.1),
          3: const pw.FlexColumnWidth(1.3),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            children: [
              _buildPdfCell(
                'PRODUCTO / VARIANTE / SKU',
                isHeader: true,
                fontSize: 7.5,
              ),
              _buildPdfCell(
                'PEDIDOS',
                isHeader: true,
                align: pw.TextAlign.center,
                fontSize: 7.5,
              ),
              _buildPdfCell(
                'CANT. TOTAL',
                isHeader: true,
                align: pw.TextAlign.right,
                fontSize: 7.5,
              ),
              _buildPdfCell(
                'IMPORTE',
                isHeader: true,
                align: pw.TextAlign.right,
                fontSize: 7.5,
              ),
            ],
          ),
          ...products.map(
            (p) => pw.TableRow(
              children: [
                _buildPdfCell(p.fullDescription, fontSize: 7.5),
                _buildPdfCell(
                  '${p.orderCount}',
                  align: pw.TextAlign.center,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  p.formattedQuantity,
                  align: pw.TextAlign.right,
                  fontSize: 7.5,
                ),
                _buildPdfCell(
                  '$currencySymbol ${p.totalAmount.toStringAsFixed(2)}',
                  align: pw.TextAlign.right,
                  fontSize: 7.5,
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

pw.Widget _buildMovementsTable({
  required List<StatementItem> items,
  required String currencySymbol,
  required bool showOrderRef,
}) {
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
    columnWidths:
        showOrderRef
            ? {
              0: const pw.FlexColumnWidth(1.3),
              1: const pw.FlexColumnWidth(1.0),
              2: const pw.FlexColumnWidth(1.3),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(2.1),
              5: const pw.FlexColumnWidth(1.1),
            }
            : {
              0: const pw.FlexColumnWidth(1.4),
              1: const pw.FlexColumnWidth(1.2),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(1.4),
              4: const pw.FlexColumnWidth(2.5),
            },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
        children:
            showOrderRef
                ? [
                  _buildPdfCell('FECHA', isHeader: true, fontSize: 7.5),
                  _buildPdfCell(
                    'TIPO',
                    isHeader: true,
                    align: pw.TextAlign.center,
                    fontSize: 7.5,
                  ),
                  _buildPdfCell(
                    'PEDIDO / BOLETA',
                    isHeader: true,
                    fontSize: 7.5,
                  ),
                  _buildPdfCell('MÉTODO', isHeader: true, fontSize: 7.5),
                  _buildPdfCell('NOTAS', isHeader: true, fontSize: 7.5),
                  _buildPdfCell(
                    'MONTO',
                    isHeader: true,
                    align: pw.TextAlign.right,
                    fontSize: 7.5,
                  ),
                ]
                : [
                  _buildPdfCell('FECHA', isHeader: true),
                  _buildPdfCell(
                    'TIPO',
                    isHeader: true,
                    align: pw.TextAlign.center,
                  ),
                  _buildPdfCell(
                    'MONTO',
                    isHeader: true,
                    align: pw.TextAlign.right,
                  ),
                  _buildPdfCell('MÉTODO', isHeader: true),
                  _buildPdfCell('NOTAS', isHeader: true),
                ],
      ),
      ...items.map((m) {
        final dateStr =
            m.date != null
                ? DateFormat('dd/MM/yyyy HH:mm', 'es').format(m.date!)
                : '-';
        if (showOrderRef) {
          return pw.TableRow(
            children: [
              _buildPdfCell(dateStr, fontSize: 7.5),
              _buildPdfCell(
                m.typeBadgeLabel,
                align: pw.TextAlign.center,
                fontSize: 7.5,
              ),
              _buildPdfCell(m.orderNumber ?? '-', fontSize: 7.5),
              _buildPdfCell(m.method ?? '-', fontSize: 7.5),
              _buildPdfCell(
                [
                  if (m.notes != null && m.notes!.trim().isNotEmpty)
                    m.notes!.trim(),
                  if (m.user != null && m.user!.trim().isNotEmpty)
                    'Resp: ${m.user!.trim()}',
                ].join(' · ').ifEmpty('-'),
                fontSize: 7.5,
              ),
              _buildPdfCell(
                '$currencySymbol ${m.amount.toStringAsFixed(2)}',
                align: pw.TextAlign.right,
                fontSize: 7.5,
              ),
            ],
          );
        }
        return pw.TableRow(
          children: [
            _buildPdfCell(dateStr),
            _buildPdfCell(m.typeBadgeLabel, align: pw.TextAlign.center),
            _buildPdfCell(
              '$currencySymbol ${m.amount.toStringAsFixed(2)}',
              align: pw.TextAlign.right,
            ),
            _buildPdfCell(m.method ?? '-'),
            _buildPdfCell(m.notes ?? '-'),
          ],
        );
      }),
    ],
  );
}

pw.Widget _buildSectionTitle(String title, {String? trailing}) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        title,
        style: const pw.TextStyle(
          fontSize: 9.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blueGrey900,
        ),
      ),
      if (trailing != null)
        pw.Text(
          trailing,
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
    ],
  );
}

pw.Widget _buildPdfKpi(
  String label,
  String value, {
  bool isHighlight = false,
  PdfColor? color,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: pw.FontWeight.bold,
          color:
              color ?? (isHighlight ? PdfColors.red800 : PdfColors.blueGrey900),
        ),
      ),
    ],
  );
}

pw.Widget _buildPdfCell(
  String text, {
  bool isHeader = false,
  pw.TextAlign align = pw.TextAlign.left,
  double? fontSize,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4.5, horizontal: 5),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: fontSize ?? (isHeader ? 8.5 : 8),
        fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: isHeader ? PdfColors.white : PdfColors.black,
      ),
    ),
  );
}

String _fmtQty(double q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  return q
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
