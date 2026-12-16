import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:danilore_one_app/core/services/file_export_service.dart';
import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:danilore_one_app/core/utils/pdf_font_helper.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/models/admin_table_column.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/models/admin_table_export_config.dart';

/// Descriptor serializable de columna resuelta para generación en Isolate / PDF.
class ResolvedExportColumn<T> {
  final String header;
  final String Function(T item) extractor;
  final bool rightAligned;

  const ResolvedExportColumn({
    required this.header,
    required this.extractor,
    this.rightAligned = false,
  });
}

/// Motor genérico y reutilizable de exportación Excel (`.xlsx`) y PDF (`.pdf`)
/// para cualquier tabla [AdminProTable<T>].
class AdminTableExportService {
  const AdminTableExportService._();

  static const Set<String> _defaultExcludedIds = {
    'actions',
    'acciones',
    'action',
    'ver',
    'options',
  };

  /// Determina si la tabla cuenta con columnas exportables.
  static bool hasExportableColumns<T>({
    required List<AdminTableColumn<T>> tableColumns,
    AdminTableExportConfig<T>? config,
  }) {
    if (config?.customColumns != null) {
      return config!.customColumns!.isNotEmpty;
    }
    return tableColumns.any((col) => !_isExcludedColumn(col));
  }

  static bool _isExcludedColumn<T>(AdminTableColumn<T> col) {
    if (col.excludeFromExport) return true;
    final idLower = col.id.trim().toLowerCase();
    final labelLower = col.label.trim().toLowerCase();
    if (col.exportValue == null &&
        (_defaultExcludedIds.contains(idLower) ||
            _defaultExcludedIds.contains(labelLower))) {
      return true;
    }
    return col.label.trim().isEmpty && col.exportValue == null;
  }

  /// Resuelve encabezados y datos tabulares para un conjunto de filas seleccionadas.
  static ({
    List<String> headers,
    List<List<String>> rows,
    List<bool> numericCols,
  })
  extractTabularData<T>({
    required BuildContext context,
    required List<T> selectedItems,
    required List<AdminTableColumn<T>> tableColumns,
    AdminTableExportConfig<T>? config,
  }) {
    final resolvedCols = <ResolvedExportColumn<T>>[];

    final customCols = config?.customColumns;
    if (customCols != null && customCols.isNotEmpty) {
      for (final c in customCols) {
        resolvedCols.add(
          ResolvedExportColumn<T>(
            header: c.header,
            extractor: c.valueBuilder,
            rightAligned: c.numeric,
          ),
        );
      }
    } else {
      for (final col in tableColumns) {
        if (_isExcludedColumn(col)) continue;
        resolvedCols.add(
          ResolvedExportColumn<T>(
            header: col.label.trim(),
            extractor: (item) {
              if (col.exportValue != null) {
                return (col.exportValue!(item) ?? '').trim();
              }
              final widget = col.cellBuilder(context, item);
              return extractTextFromWidget(widget);
            },
            rightAligned:
                col.alignment == Alignment.centerRight ||
                col.alignment == AlignmentDirectional.centerEnd,
          ),
        );
      }
    }

    final headers = resolvedCols.map((c) => c.header).toList(growable: false);
    final numericCols = resolvedCols
        .map((c) => c.rightAligned)
        .toList(growable: false);
    final rows = selectedItems
        .map(
          (item) => resolvedCols
              .map((c) {
                final val = c.extractor(item).trim();
                return val.isEmpty ? '-' : val;
              })
              .toList(growable: false),
        )
        .toList(growable: false);

    return (headers: headers, rows: rows, numericCols: numericCols);
  }

  /// Extractor recursivo ligero de respaldo para columnas sin [exportValue].
  static String extractTextFromWidget(Widget widget) {
    final parts = <String>[];
    _collectTexts(widget, parts, 0);
    return parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static void _collectTexts(Widget widget, List<String> out, int depth) {
    if (depth > 8) return;
    if (widget is Text) {
      final data = widget.data;
      if (data != null && data.trim().isNotEmpty) {
        out.add(data.trim());
      } else if (widget.textSpan != null) {
        final plain = widget.textSpan!.toPlainText().trim();
        if (plain.isNotEmpty) out.add(plain);
      }
      return;
    }
    if (widget is RichText) {
      final plain = widget.text.toPlainText().trim();
      if (plain.isNotEmpty) out.add(plain);
      return;
    }
    if (widget is SelectableText) {
      final data = widget.data;
      if (data != null && data.trim().isNotEmpty) {
        out.add(data.trim());
      } else if (widget.textSpan != null) {
        final plain = widget.textSpan!.toPlainText().trim();
        if (plain.isNotEmpty) out.add(plain);
      }
      return;
    }
    if (widget is MultiChildRenderObjectWidget) {
      for (final child in widget.children) {
        _collectTexts(child, out, depth + 1);
      }
      return;
    }
    if (widget is SingleChildRenderObjectWidget) {
      if (widget.child != null) _collectTexts(widget.child!, out, depth + 1);
      return;
    }
    if (widget is ParentDataWidget) {
      _collectTexts(widget.child, out, depth + 1);
      return;
    }
    if (widget is InheritedWidget) {
      _collectTexts(widget.child, out, depth + 1);
      return;
    }
    if (widget is Tooltip) {
      if (widget.child != null) _collectTexts(widget.child!, out, depth + 1);
      return;
    }
  }

  /// Construye bytes `.xlsx` listos para guardar o validar en pruebas.
  static Future<Uint8List> buildExcelBytes({
    required String title,
    required String sheetName,
    required List<String> headers,
    required List<List<String>> rows,
    DateTime? generatedAt,
  }) async {
    final safeSheetName = _sanitizeSheetName(sheetName);
    final timestampStr = DateFormat(
      'dd/MM/yyyy HH:mm',
      'es',
    ).format(generatedAt ?? DateTime.now());

    return IsolateUtils.run<Uint8List>(() {
      final excel = Excel.createExcel();
      final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
      if (defaultSheet != safeSheetName) {
        excel.rename(defaultSheet, safeSheetName);
      }
      final sheet = excel[safeSheetName];

      sheet.appendRow([TextCellValue(title)]);
      sheet.appendRow([
        TextCellValue(
          'Generado: $timestampStr · ${rows.length} ${rows.length == 1 ? 'registro seleccionado' : 'registros seleccionados'}',
        ),
      ]);
      sheet.appendRow([TextCellValue('')]);
      sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

      for (final row in rows) {
        sheet.appendRow(row.map(_toExcelCell).toList());
      }

      final fileBytes = excel.encode();
      if (fileBytes == null) {
        throw Exception('No se pudo codificar el archivo Excel.');
      }
      return Uint8List.fromList(fileBytes);
    });
  }

  /// Construye bytes `.pdf` A4 multipágina listos para guardar/imprimir o validar en pruebas.
  static Future<Uint8List> buildPdfBytes({
    required String title,
    required List<String> headers,
    required List<List<String>> rows,
    List<bool>? numericCols,
    String businessName = '',
    String businessTaxId = '',
    DateTime? generatedAt,
  }) async {
    final theme = await PdfFontHelper.loadUnicodeTheme();
    final pdf = pw.Document(theme: theme);
    final nowStr = DateFormat(
      'dd/MM/yyyy HH:mm',
      'es',
    ).format(generatedAt ?? DateTime.now());
    final pageFormat =
        headers.length >= 6 ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

    final colCount = headers.length;
    final headerStyle = pw.TextStyle(
      fontSize: colCount >= 7 ? 7.5 : 8.5,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    );
    final cellStyle = pw.TextStyle(
      fontSize: colCount >= 7 ? 7.5 : 8.2,
      color: PdfColors.blueGrey900,
    );

    final alignments = <int, pw.Alignment>{};
    for (int i = 0; i < headers.length; i++) {
      final isRight =
          numericCols != null && i < numericCols.length && numericCols[i];
      alignments[i] =
          isRight ? pw.Alignment.centerRight : pw.Alignment.centerLeft;
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 32),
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
                    'Exportación de selección · $nowStr',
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
        build:
            (context) => [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (businessName.trim().isNotEmpty)
                          pw.Text(
                            businessName.trim(),
                            style: const pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blueGrey700,
                            ),
                          ),
                        if (businessTaxId.trim().isNotEmpty)
                          pw.Text(
                            'RUC: ${businessTaxId.trim()}',
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          title,
                          style: const pw.TextStyle(
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(5),
                      border: pw.Border.all(color: PdfColors.grey300),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          '${rows.length} ${rows.length == 1 ? 'registro' : 'registros'}',
                          style: const pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey900,
                          ),
                        ),
                        pw.Text(
                          nowStr,
                          style: const pw.TextStyle(
                            fontSize: 7.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(
                headers: headers,
                data: rows,
                headerStyle: headerStyle,
                cellStyle: cellStyle,
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey800,
                ),
                oddRowDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey100,
                ),
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.45,
                ),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 4.5,
                ),
                headerPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 6,
                ),
                cellAlignments: alignments,
              ),
            ],
      ),
    );

    return pdf.save();
  }

  /// Exporta y guarda archivo Excel (`.xlsx`) mediante [FileExportService].
  static Future<FileExportResult> exportToExcel<T>({
    required BuildContext context,
    required List<T> selectedItems,
    required List<AdminTableColumn<T>> tableColumns,
    AdminTableExportConfig<T>? config,
  }) async {
    final extracted = extractTabularData<T>(
      context: context,
      selectedItems: selectedItems,
      tableColumns: tableColumns,
      config: config,
    );
    if (extracted.headers.isEmpty) {
      return const FileExportResult.failed(
        'No hay columnas disponibles para exportar.',
      );
    }

    final title =
        config?.title.trim().isNotEmpty == true
            ? config!.title.trim()
            : 'Registros Seleccionados';
    final sheetName = config?.sheetName ?? title;
    final prefix = _sanitizeFilePrefix(
      config?.fileNamePrefix ?? 'reporte_tabla',
    );
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

    final bytes = await buildExcelBytes(
      title: title,
      sheetName: sheetName,
      headers: extracted.headers,
      rows: extracted.rows,
    );

    return FileExportService.save(
      fileName: '${prefix}_$stamp',
      bytes: bytes,
      extension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  /// Exporta y guarda archivo PDF (`.pdf`) mediante [FileExportService].
  static Future<FileExportResult> exportToPdf<T>({
    required BuildContext context,
    required List<T> selectedItems,
    required List<AdminTableColumn<T>> tableColumns,
    AdminTableExportConfig<T>? config,
    String businessName = '',
    String businessTaxId = '',
  }) async {
    final extracted = extractTabularData<T>(
      context: context,
      selectedItems: selectedItems,
      tableColumns: tableColumns,
      config: config,
    );
    if (extracted.headers.isEmpty) {
      return const FileExportResult.failed(
        'No hay columnas disponibles para exportar.',
      );
    }

    final title =
        config?.title.trim().isNotEmpty == true
            ? config!.title.trim()
            : 'Registros Seleccionados';
    final prefix = _sanitizeFilePrefix(
      config?.fileNamePrefix ?? 'reporte_tabla',
    );
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

    final bytes = await buildPdfBytes(
      title: title,
      headers: extracted.headers,
      rows: extracted.rows,
      numericCols: extracted.numericCols,
      businessName: businessName,
      businessTaxId: businessTaxId,
    );

    return FileExportService.save(
      fileName: '${prefix}_$stamp',
      bytes: bytes,
      extension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  static CellValue _toExcelCell(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-') return TextCellValue(trimmed);
    // Preservar identificadores numéricos con ceros iniciales (DNI, RUC, códigos)
    if (trimmed.startsWith('0') &&
        trimmed.length > 1 &&
        !trimmed.startsWith('0.')) {
      return TextCellValue(trimmed);
    }
    if (RegExp(r'^-?\d+$').hasMatch(trimmed) && trimmed.length <= 9) {
      final intVal = int.tryParse(trimmed);
      if (intVal != null) return IntCellValue(intVal);
    }
    if (RegExp(r'^-?\d+\.\d+$').hasMatch(trimmed)) {
      final dblVal = double.tryParse(trimmed);
      if (dblVal != null) return DoubleCellValue(dblVal);
    }
    return TextCellValue(trimmed);
  }

  static String _sanitizeSheetName(String input) {
    final clean =
        input
            .replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    if (clean.isEmpty) return 'Registros';
    return clean.length > 31 ? clean.substring(0, 31).trim() : clean;
  }

  static String _sanitizeFilePrefix(String input) {
    final clean = input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return clean.isEmpty ? 'reporte_tabla' : clean;
  }
}
