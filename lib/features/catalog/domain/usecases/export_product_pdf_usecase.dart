import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_variant_entity.dart';
import 'package:danilore_one_app/features/catalog/data/utils/catalog_pdf_generator.dart'
    deferred as catalog_pdf;

@injectable
class ExportProductPdfUseCase {
  ExportProductPdfUseCase();

  Future<Either<Failure, void>> call({
    required ProductEntity product,
    required List<ProductVariantEntity> variants,
    required Map<String, int> stockByVariant,
    String currencySymbol = 'S/',
  }) async {
    try {
      await catalog_pdf.loadLibrary();
      await catalog_pdf.CatalogPdfGenerator.shareProduct(
        product,
        variants: variants,
        stockByVariant: stockByVariant,
        currencySymbol: currencySymbol,
      );
      return right(null);
    } catch (e) {
      return left(Failure.from(e));
    }
  }
}
