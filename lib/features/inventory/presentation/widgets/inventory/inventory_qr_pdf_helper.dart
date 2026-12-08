import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class _LabelPdfArgs {
  final String productName;
  final String variantLabel;
  final String data;
  final bool isBarcode;

  const _LabelPdfArgs({
    required this.productName,
    required this.variantLabel,
    required this.data,
    required this.isBarcode,
  });
}

Future<Uint8List> _generateLabelPdfBytes(_LabelPdfArgs args) async {
  final doc = pw.Document();
  const pageFormat = PdfPageFormat(
    50 * PdfPageFormat.mm,
    30 * PdfPageFormat.mm,
    marginAll: 2 * PdfPageFormat.mm,
  );

  doc.addPage(
    pw.Page(
      pageFormat: pageFormat,
      build: (pw.Context context) {
        return pw.Center(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                args.productName,
                maxLines: 1,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (args.variantLabel.isNotEmpty)
                pw.Text(
                  args.variantLabel,
                  maxLines: 1,
                  style: const pw.TextStyle(fontSize: 7),
                ),
              pw.SizedBox(height: 2),
              if (args.isBarcode)
                pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: args.data,
                  height: 14 * PdfPageFormat.mm,
                  width: 44 * PdfPageFormat.mm,
                  drawText: true,
                  textStyle: const pw.TextStyle(fontSize: 6.5),
                )
              else
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: args.data,
                  height: 16 * PdfPageFormat.mm,
                  width: 16 * PdfPageFormat.mm,
                  drawText: false,
                ),
              if (!args.isBarcode) ...[
                pw.SizedBox(height: 1),
                pw.Text(
                  args.data.length > 25
                      ? '${args.data.substring(0, 22)}...'
                      : args.data,
                  style: const pw.TextStyle(fontSize: 5.5),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );

  return doc.save();
}

/// Genera los bytes PDF de una etiqueta 50x30mm en un isolate secundario.
Future<Uint8List> generateInventoryLabelPdfBytes({
  required String productName,
  required String variantLabel,
  required String data,
  required bool isBarcode,
}) {
  return compute(
    _generateLabelPdfBytes,
    _LabelPdfArgs(
      productName: productName,
      variantLabel: variantLabel,
      data: data,
      isBarcode: isBarcode,
    ),
  );
}

/// Abre el diálogo de impresión térmica para una etiqueta de inventario.
Future<void> printInventoryLabelPdf({
  required String productName,
  required String variantLabel,
  required String data,
  required bool isBarcode,
}) async {
  final bytes = await generateInventoryLabelPdfBytes(
    productName: productName,
    variantLabel: variantLabel,
    data: data,
    isBarcode: isBarcode,
  );
  await Printing.layoutPdf(
    name: 'Etiqueta_${productName.replaceAll(' ', '_')}',
    onLayout: (format) async => bytes,
  );
}
