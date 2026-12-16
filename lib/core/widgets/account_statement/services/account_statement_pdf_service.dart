import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:danilore_one_app/core/services/file_export_service.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/utils/pdf_font_helper.dart';
import 'package:danilore_one_app/core/widgets/account_statement/statement_item_model.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';

part 'account_statement_pdf_report_sections.dart';

/// Servicio de generación, maquetación vectorial y exportación de PDFs para Estados de Cuenta.
class AccountStatementPdfService {
  Uint8List? _cachedPdfBytes;
  String? _cachedSignature;

  String _buildSignature({
    required String businessName,
    required String titularName,
    required bool isSupplier,
    required String currencySymbol,
    required double currentBalance,
    required double totalCharged,
    required double totalPaid,
    required List<StatementItem> items,
    CustomerCreditReportEntity? customerReport,
  }) {
    final itemsSig =
        items
            .map(
              (i) =>
                  '${i.date?.millisecondsSinceEpoch}-${i.typeBadgeLabel}-${i.amount.toStringAsFixed(2)}-${i.orderNumber ?? ''}',
            )
            .join('|')
            .hashCode;
    final ordersSig =
        customerReport == null
            ? 'none'
            : '${customerReport.dateFilter}-${customerReport.orders.length}-${customerReport.productSummary.length}-${customerReport.orders.map((o) => '${o.orderId}:${o.items.length}:${o.amountPaid.toStringAsFixed(2)}').join(',').hashCode}';
    return '$businessName-$titularName-$isSupplier-$currencySymbol-${currentBalance.toStringAsFixed(2)}-${totalCharged.toStringAsFixed(2)}-${totalPaid.toStringAsFixed(2)}-${items.length}-$itemsSig-$ordersSig';
  }

  /// Genera los bytes del documento PDF A4 corporativo con caché en memoria.
  Future<Uint8List> generatePdfBytes({
    required String businessName,
    required String businessTaxId,
    required String businessAddress,
    required String titularName,
    required bool isSupplier,
    required String currencySymbol,
    required double currentBalance,
    required double totalCharged,
    required double totalPaid,
    required List<StatementItem> items,
    CustomerCreditReportEntity? customerReport,
  }) async {
    final signature = _buildSignature(
      businessName: businessName,
      titularName: titularName,
      isSupplier: isSupplier,
      currencySymbol: currencySymbol,
      currentBalance: currentBalance,
      totalCharged: totalCharged,
      totalPaid: totalPaid,
      items: items,
      customerReport: customerReport,
    );

    if (_cachedPdfBytes != null && _cachedSignature == signature) {
      return _cachedPdfBytes!;
    }

    final theme = await PdfFontHelper.loadUnicodeTheme();
    final pdf = pw.Document(theme: theme);
    final nowStr = DateFormat('dd/MM/yyyy HH:mm', 'es').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(30, 30, 30, 36),
        footer:
            (ctx) => pw.Container(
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
                    'Documento administrativo · Emitido el $nowStr',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey600,
                    ),
                  ),
                  pw.Text(
                    'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
                    style: const pw.TextStyle(
                      fontSize: 7.5,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
        build: (context) {
          return [
            _buildDocumentHeader(
              businessName: businessName,
              businessTaxId: businessTaxId,
              businessAddress: businessAddress,
              isSupplier: isSupplier,
              isDetailedCustomerReport: customerReport != null,
              nowStr: nowStr,
            ),
            pw.SizedBox(height: 12),
            _buildAccountSummaryCard(
              titularName: titularName,
              isSupplier: isSupplier,
              currencySymbol: currencySymbol,
              currentBalance: currentBalance,
              totalCharged: totalCharged,
              totalPaid: totalPaid,
              customerReport: customerReport,
            ),
            pw.SizedBox(height: 14),
            if (customerReport != null) ...[
              ..._buildCustomerOrdersAndProductsSections(
                customerReport: customerReport,
                currencySymbol: currencySymbol,
              ),
              if (customerReport.productSummary.isNotEmpty) ...[
                _buildProductSummarySection(
                  products: customerReport.productSummary,
                  currencySymbol: currencySymbol,
                ),
                pw.SizedBox(height: 14),
              ],
            ],
            _buildSectionTitle(
              'HISTORIAL DE MOVIMIENTOS DE CRÉDITO',
              trailing: '${items.length} registros',
            ),
            pw.SizedBox(height: 6),
            _buildMovementsTable(
              items: items,
              currencySymbol: currencySymbol,
              showOrderRef:
                  customerReport != null ||
                  items.any(
                    (it) =>
                        it.orderNumber != null && it.orderNumber!.isNotEmpty,
                  ),
            ),
          ];
        },
      ),
    );

    final bytes = await pdf.save();
    _cachedPdfBytes = bytes;
    _cachedSignature = signature;
    return bytes;
  }

  /// Imprime el estado de cuenta a través del spooler del sistema operativo.
  Future<void> printStatement({
    required Uint8List bytes,
    required String titularName,
  }) async {
    final cleanName = titularName.trim().replaceAll(RegExp(r'\s+'), '_');
    await Printing.layoutPdf(
      name: 'Estado_Cuenta_$cleanName',
      onLayout: (_) async => bytes,
    );
  }

  /// Guarda el estado de cuenta como archivo PDF en disco.
  Future<FileExportResult> savePdfFile({
    required Uint8List bytes,
    required String titularName,
  }) async {
    try {
      final cleanName = titularName.trim().replaceAll(RegExp(r'\s+'), '_');
      return await FileExportService.save(
        fileName: 'Estado_Cuenta_$cleanName',
        bytes: bytes,
        extension: 'pdf',
        mimeType: MimeType.pdf,
      );
    } catch (e, st) {
      LoggerService.e(
        'Error al exportar PDF de estado de cuenta',
        tag: 'STATEMENT_PDF_SERVICE',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }
}
