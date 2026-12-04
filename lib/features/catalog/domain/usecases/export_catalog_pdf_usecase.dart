import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/domain/services/catalog_export_service.dart';

/// Caso de uso unificado para exportar el catálogo en formato PDF, Excel o CSV
/// respetando Clean Architecture (depende únicamente de [CatalogExportService]).
@injectable
class ExportCatalogPdfUseCase {
  final CatalogExportService _exportService;

  ExportCatalogPdfUseCase(this._exportService);

  Future<Either<Failure, CatalogExportOutcome>> call({
    required List<ProductEntity> products,
    CatalogExportFormat format = CatalogExportFormat.pdf,
    String currencySymbol = 'S/',
  }) {
    return _exportService.exportCatalog(
      format: format,
      products: products,
      currencySymbol: currencySymbol,
    );
  }
}
