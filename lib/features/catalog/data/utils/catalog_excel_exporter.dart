import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/services/file_export_service.dart';
import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';

class CatalogExcelExporter {
  static int _resolveVariantStock(ProductEntity product, String variantId) {
    if (!product.stockControl) return 0;
    if (product.warehouseStockBatches.isNotEmpty) {
      final sum =
          product.warehouseStockBatches
              .where((b) => b.variantId == variantId)
              .fold<double>(0, (acc, b) => acc + b.availableQuantity)
              .toInt();
      if (sum > 0 || product.productVariants.length > 1) {
        return sum;
      }
    }
    return product.productVariants.length == 1 ? product.totalStock : 0;
  }

  /// Exporta el listado de productos a un archivo Excel (.xlsx) ejecutando la
  /// codificación ZIP en un Isolate secundario para no bloquear el hilo UI.
  static Future<FileExportResult> exportToExcel(
    List<ProductEntity> products, {
    String currencySymbol = 'S/',
  }) async {
    final symbol = currencySymbol.trim().isEmpty ? 'S/' : currencySymbol.trim();
    final bytes = await IsolateUtils.run<Uint8List>(() {
      final excel = Excel.createExcel();
      final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
      excel.rename(defaultSheet, 'Catálogo');
      final sheet = excel['Catálogo'];

      sheet.appendRow([
        TextCellValue('Producto / Nombre'),
        TextCellValue('Marca'),
        TextCellValue('Categoría'),
        TextCellValue('Variante / Presentación'),
        TextCellValue('SKU'),
        TextCellValue('Código de Barras'),
        TextCellValue('Costo ($symbol)'),
        TextCellValue('Precio Venta ($symbol)'),
        TextCellValue('Precio Mayorista ($symbol)'),
        TextCellValue('Cant. Mín. Mayorista'),
        TextCellValue('Stock Variante'),
        TextCellValue('Punto Reorden'),
        TextCellValue('Control Stock'),
        TextCellValue('Maneja Lotes'),
        TextCellValue('Estado'),
      ]);

      for (final p in products) {
        if (p.productVariants.isNotEmpty) {
          for (final v in p.productVariants) {
            sheet.appendRow([
              TextCellValue(p.name),
              TextCellValue(p.brandName ?? ''),
              TextCellValue(p.categoryName ?? ''),
              TextCellValue(v.label.isNotEmpty ? v.label : 'Estándar'),
              TextCellValue(v.sku ?? ''),
              TextCellValue(v.barcode ?? ''),
              DoubleCellValue(v.unitCost ?? 0.0),
              DoubleCellValue(v.salePrice ?? 0.0),
              DoubleCellValue(v.wholesalePrice ?? 0.0),
              IntCellValue(v.wholesaleMinQuantity ?? 0),
              IntCellValue(_resolveVariantStock(p, v.id)),
              IntCellValue(v.reorderPoint),
              TextCellValue(p.stockControl ? 'Sí' : 'No'),
              TextCellValue(p.usesBatches ? 'Sí' : 'No'),
              TextCellValue(v.isActive && p.isActive ? 'Activo' : 'Inactivo'),
            ]);
          }
        } else {
          sheet.appendRow([
            TextCellValue(p.name),
            TextCellValue(p.brandName ?? ''),
            TextCellValue(p.categoryName ?? ''),
            TextCellValue('Estándar'),
            TextCellValue(''),
            TextCellValue(''),
            const DoubleCellValue(0.0),
            DoubleCellValue(p.displaySalePrice ?? 0.0),
            const DoubleCellValue(0.0),
            const IntCellValue(0),
            IntCellValue(p.totalStock),
            const IntCellValue(0),
            TextCellValue(p.stockControl ? 'Sí' : 'No'),
            TextCellValue(p.usesBatches ? 'Sí' : 'No'),
            TextCellValue(p.isActive ? 'Activo' : 'Inactivo'),
          ]);
        }
      }

      final fileBytes = excel.encode();
      if (fileBytes == null) {
        throw Exception('No se pudo generar el archivo Excel.');
      }
      return Uint8List.fromList(fileBytes);
    });

    final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'catalogo_productos_$dateStr';

    return FileExportService.save(
      fileName: fileName,
      bytes: bytes,
      extension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  /// Exporta el listado de productos a CSV (con BOM UTF-8) en un Isolate secundario.
  static Future<FileExportResult> exportToCsv(
    List<ProductEntity> products, {
    String currencySymbol = 'S/',
  }) async {
    final symbol = currencySymbol.trim().isEmpty ? 'S/' : currencySymbol.trim();
    final bytes = await IsolateUtils.run<Uint8List>(() {
      final rows = <List<dynamic>>[
        [
          'Producto / Nombre',
          'Marca',
          'Categoría',
          'Variante / Presentación',
          'SKU',
          'Código de Barras',
          'Costo ($symbol)',
          'Precio Venta ($symbol)',
          'Precio Mayorista ($symbol)',
          'Cant. Mín. Mayorista',
          'Stock Variante',
          'Punto Reorden',
          'Control Stock',
          'Maneja Lotes',
          'Estado',
        ],
      ];

      for (final p in products) {
        if (p.productVariants.isNotEmpty) {
          for (final v in p.productVariants) {
            rows.add([
              p.name,
              p.brandName ?? '',
              p.categoryName ?? '',
              v.label.isNotEmpty ? v.label : 'Estándar',
              v.sku ?? '',
              v.barcode ?? '',
              (v.unitCost ?? 0.0).toStringAsFixed(2),
              (v.salePrice ?? 0.0).toStringAsFixed(2),
              (v.wholesalePrice ?? 0.0).toStringAsFixed(2),
              v.wholesaleMinQuantity ?? 0,
              _resolveVariantStock(p, v.id),
              v.reorderPoint,
              p.stockControl ? 'Sí' : 'No',
              p.usesBatches ? 'Sí' : 'No',
              v.isActive && p.isActive ? 'Activo' : 'Inactivo',
            ]);
          }
        } else {
          rows.add([
            p.name,
            p.brandName ?? '',
            p.categoryName ?? '',
            'Estándar',
            '',
            '',
            '0.00',
            (p.displaySalePrice ?? 0.0).toStringAsFixed(2),
            '0.00',
            0,
            p.totalStock,
            0,
            p.stockControl ? 'Sí' : 'No',
            p.usesBatches ? 'Sí' : 'No',
            p.isActive ? 'Activo' : 'Inactivo',
          ]);
        }
      }

      final csvString = Csv().encode(rows);
      return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csvString)]);
    });

    final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'catalogo_productos_$dateStr';

    return FileExportService.save(
      fileName: fileName,
      bytes: bytes,
      extension: 'csv',
      mimeType: MimeType.csv,
    );
  }
}
