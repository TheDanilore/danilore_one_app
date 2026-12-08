import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/file_export_service.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/catalog/data/utils/catalog_excel_exporter.dart'
    deferred as catalog_excel;
import 'package:danilore_one_app/features/catalog/data/utils/catalog_pdf_generator.dart'
    deferred as catalog_pdf;
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/services/catalog_export_service.dart';

@LazySingleton(as: CatalogExportService)
class CatalogExportServiceImpl implements CatalogExportService {
  @override
  Future<Either<Failure, CatalogExportOutcome>> exportCatalog({
    required CatalogExportFormat format,
    required List<ProductEntity> products,
    String currencySymbol = 'S/',
  }) async {
    try {
      switch (format) {
        case CatalogExportFormat.pdf:
          final variantsByProduct = {
            for (final p in products) p.id: p.productVariants,
          };
          final stockByVariant = <String, int>{};
          for (final p in products) {
            for (final batch in p.warehouseStockBatches) {
              if (batch.variantId.isNotEmpty) {
                stockByVariant[batch.variantId] =
                    (stockByVariant[batch.variantId] ?? 0) +
                    batch.availableQuantity.toInt();
              }
            }
            if (p.productVariants.length == 1) {
              final singleV = p.productVariants.first;
              if ((stockByVariant[singleV.id] ?? 0) == 0 && p.totalStock > 0) {
                stockByVariant[singleV.id] = p.totalStock;
              }
            }
          }
          await catalog_pdf.loadLibrary();
          await catalog_pdf.CatalogPdfGenerator.shareCatalog(
            products: products,
            variantsByProduct: variantsByProduct,
            stockByVariant: stockByVariant,
            currencySymbol: currencySymbol,
          );
          return right(CatalogExportOutcome.saved);

        case CatalogExportFormat.excel:
          await catalog_excel.loadLibrary();
          final result = await catalog_excel.CatalogExcelExporter.exportToExcel(
            products,
            currencySymbol: currencySymbol,
          );
          return _mapFileExportResult(result);

        case CatalogExportFormat.csv:
          await catalog_excel.loadLibrary();
          final result = await catalog_excel.CatalogExcelExporter.exportToCsv(
            products,
            currencySymbol: currencySymbol,
          );
          return _mapFileExportResult(result);
      }
    } catch (e, st) {
      LoggerService.e(
        'Error al exportar catálogo en formato ${format.name}',
        tag: 'CATALOG_EXPORT_SERVICE',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }

  Either<Failure, CatalogExportOutcome> _mapFileExportResult(
    FileExportResult result,
  ) {
    switch (result.outcome) {
      case FileExportOutcome.saved:
        return right(CatalogExportOutcome.saved);
      case FileExportOutcome.cancelled:
        return right(CatalogExportOutcome.cancelled);
      case FileExportOutcome.failed:
        return left(
          ServerFailure(
            message: 'Error al guardar el archivo: ${result.error}',
          ),
        );
    }
  }
}
