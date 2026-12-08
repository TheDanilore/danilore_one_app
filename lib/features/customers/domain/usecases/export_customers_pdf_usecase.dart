import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/features/customers/data/utils/customer_pdf_generator.dart'
    deferred as pdf;
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';

/// Caso de uso que delega la generación y compartición del PDF a la utilidad
/// de infraestructura de forma diferida (`deferred as`).
@lazySingleton
class ExportCustomersPdfUseCase {
  Future<void> call(List<CustomerEntity> customers) async {
    await pdf.loadLibrary();
    return pdf.CustomerPdfGenerator.shareOrPrintPdf(customers);
  }
}
