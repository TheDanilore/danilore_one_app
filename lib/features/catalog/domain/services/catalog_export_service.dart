import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';

/// Resultado de dominio para una operación de exportación de archivo.
enum CatalogExportOutcome { saved, cancelled }

/// Contrato de dominio para exportar el catálogo sin acoplar Domain/Presentation
/// a generadores concretos de Excel, CSV o PDF.
abstract interface class CatalogExportService {
  Future<Either<Failure, CatalogExportOutcome>> exportCatalog({
    required CatalogExportFormat format,
    required List<ProductEntity> products,
    String currencySymbol = 'S/',
  });
}
