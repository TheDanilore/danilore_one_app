import 'package:intl/intl.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';

/// Construye la cadena QR estándar SUNAT sin depender de `package:pdf` ni `printing`.
String buildOrderQrData(OrderEntity order, {String taxId = ''}) {
  final peruTime = (order.createdAt ?? DateTime.now()).toUtc().subtract(
    const Duration(hours: 5),
  );
  final dateStr = DateFormat('yyyy-MM-dd').format(peruTime);
  final opGravada =
      order.subtotalAmount > 0
          ? order.subtotalAmount
          : double.parse((order.totalAmount / 1.18).toStringAsFixed(2));
  final igv =
      order.taxAmount > 0
          ? order.taxAmount
          : double.parse((order.totalAmount - opGravada).toStringAsFixed(2));

  return [
    taxId,
    order.documentType,
    order.documentSeries ?? '',
    order.documentNumber ?? order.displayReceiptNumber,
    igv.toStringAsFixed(2),
    order.totalAmount.toStringAsFixed(2),
    dateStr,
    order.customerDocumentType ?? '',
    order.customerDocumentNumber ?? '',
    order.id,
  ].join('|');
}
