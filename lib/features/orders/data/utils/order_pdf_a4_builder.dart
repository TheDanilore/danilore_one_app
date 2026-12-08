part of 'order_pdf_generator.dart';

pw.Widget _buildA4Cell(
  String text, {
  bool isHeader = false,
  pw.TextAlign align = pw.TextAlign.left,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: isHeader ? 9 : 8.5,
        fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: isHeader ? PdfColors.white : PdfColors.black,
      ),
    ),
  );
}

Future<Uint8List> _buildA4PdfBytesImpl(
  OrderEntity order, {
  required List<OrderItemEntity> items,
  required String businessName,
  required String taxId,
  required String address,
  required String phone,
  double? amountReceived,
}) async {
  final pdf = pw.Document();
  final peruTime = OrderPdfGenerator._toPeruTime(
    order.createdAt ?? DateTime.now(),
  );
  final dateStr = DateFormat('dd/MM/yyyy HH:mm', 'es').format(peruTime);
  final cashChange = OrderPdfGenerator._resolveCashChange(
    order,
    amountReceived,
  );

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Cabecera A4 (Empresa a la izquierda, Recuadro de Comprobante a la derecha)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        businessName.isNotEmpty ? businessName : 'MI NEGOCIO',
                        style: const pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey900,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      if (taxId.isNotEmpty)
                        pw.Text(
                          'RUC / ID Fiscal: $taxId',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      if (address.isNotEmpty)
                        pw.Text(
                          'Dirección: $address',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      if (phone.isNotEmpty)
                        pw.Text(
                          'Teléfono: $phone',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                pw.Container(
                  width: 210,
                  padding: const pw.EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(
                      color: PdfColors.blueGrey800,
                      width: 1.5,
                    ),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    children: [
                      if (taxId.isNotEmpty)
                        pw.Text(
                          'R.U.C. $taxId',
                          style: const pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        order.documentType == "FACTURA"
                            ? "FACTURA ELECTRÓNICA"
                            : (order.documentType == "BOLETA"
                                ? "BOLETA ELECTRÓNICA"
                                : "NOTA DE VENTA"),
                        style: const pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey800,
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'N° ${order.displayReceiptNumber}',
                        style: const pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Datos del cliente
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Cliente: ${order.displayCustomerName}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Medio de Pago: ${order.paymentMethod}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Fecha de Emisión: $dateStr',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Estado: ${OrderPdfGenerator._translateStatus(order.status)} (${OrderPdfGenerator._translatePaymentStatus(order.paymentStatus)})',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Tabla de productos
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey300,
                width: 0.5,
              ),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(4.5),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.blueGrey800,
                  ),
                  children: [
                    _buildA4Cell(
                      'CANT.',
                      isHeader: true,
                      align: pw.TextAlign.center,
                    ),
                    _buildA4Cell('DESCRIPCIÓN', isHeader: true),
                    _buildA4Cell(
                      'P. UNIT.',
                      isHeader: true,
                      align: pw.TextAlign.right,
                    ),
                    _buildA4Cell(
                      'IMPORTE',
                      isHeader: true,
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
                ...items.map((item) {
                  String displayName = item.productName ?? 'Producto';
                  final vLabel = item.variantLabel.trim();
                  if (item.hasVariantAttributes &&
                      vLabel.isNotEmpty &&
                      vLabel != '()' &&
                      vLabel.toLowerCase() != 'variante estándar' &&
                      vLabel.toLowerCase() != 'estándar' &&
                      vLabel.toLowerCase() != 'única') {
                    displayName = '$displayName ($vLabel)';
                  }
                  return pw.TableRow(
                    children: [
                      _buildA4Cell(
                        '${item.quantity}',
                        align: pw.TextAlign.center,
                      ),
                      _buildA4Cell(displayName),
                      _buildA4Cell(
                        '${order.currencySymbol} ${item.appliedPrice.toStringAsFixed(2)}',
                        align: pw.TextAlign.right,
                      ),
                      _buildA4Cell(
                        '${order.currencySymbol} ${item.subtotal.toStringAsFixed(2)}',
                        align: pw.TextAlign.right,
                      ),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 14),

            // Totales y Código QR
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: OrderPdfGenerator.buildQrData(order, taxId: taxId),
                      width: 70,
                      height: 70,
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '#${order.id.length > 8 ? order.id.substring(0, 8).toUpperCase() : order.id}',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blueGrey700,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(
                  width: 220,
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Subtotal:',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                          pw.Text(
                            '${order.currencySymbol} ${items.fold<double>(0, (s, i) => s + i.subtotal).toStringAsFixed(2)}',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                      if (order.discountAmount > 0) ...[
                        pw.SizedBox(height: 3),
                        pw.Row(
                          mainAxisAlignment:
                              pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Descuento:',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                            pw.Text(
                              '- ${order.currencySymbol} ${order.discountAmount.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ],
                      if (order.pointsUsed > 0) ...[
                        pw.SizedBox(height: 3),
                        pw.Row(
                          mainAxisAlignment:
                              pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Puntos Canjeados:',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                            pw.Text(
                              '- ${order.pointsUsed} pts',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ],
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 4),
                        child: pw.Divider(color: PdfColors.grey400),
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'TOTAL A PAGAR:',
                            style: const pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blueGrey900,
                            ),
                          ),
                          pw.Text(
                            '${order.currencySymbol} ${order.totalAmount.toStringAsFixed(2)}',
                            style: const pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blueGrey900,
                            ),
                          ),
                        ],
                      ),
                      if (cashChange.show) ...[
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Divider(color: PdfColors.grey300),
                        ),
                        pw.Row(
                          mainAxisAlignment:
                              pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Pagó con:',
                              style: const pw.TextStyle(
                                fontSize: 9.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.Text(
                              '${order.currencySymbol} ${cashChange.received.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        pw.Row(
                          mainAxisAlignment:
                              pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Vuelto:',
                              style: const pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.blueGrey900,
                              ),
                            ),
                            pw.Text(
                              '${order.currencySymbol} ${cashChange.change.toStringAsFixed(2)}',
                              style: const pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.blueGrey900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey300),
            pw.Center(
              child: pw.Text(
                'Comprobante emitido como constancia de venta · ¡Gracias por su preferencia!',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  return pdf.save();
}
