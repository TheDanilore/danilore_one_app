import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/customers/domain/entities/credit_movement_entity.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';

/// Detalle de un producto dentro de un pedido/boleta del reporte de crédito.
class CustomerCreditOrderItemDetail extends Equatable {
  final String id;
  final String orderId;
  final String productName;
  final String? variantLabel;
  final String? sku;
  final double quantity;
  final String unitCode;
  final double unitPrice;
  final double discountAmount;
  final double subtotal;

  const CustomerCreditOrderItemDetail({
    required this.id,
    required this.orderId,
    required this.productName,
    this.variantLabel,
    this.sku,
    required this.quantity,
    this.unitCode = 'NIU',
    required this.unitPrice,
    this.discountAmount = 0.0,
    required this.subtotal,
  });

  /// Formatea cantidad eliminando ceros decimales innecesarios (ej. 12 vs 1.5).
  String get formattedQuantity {
    if (quantity == quantity.roundToDouble()) {
      return quantity.toInt().toString();
    }
    return quantity
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Nombre completo incluyendo variante/presentación y SKU si existen.
  String get fullDescription {
    final buffer = StringBuffer(productName);
    if (variantLabel != null && variantLabel!.trim().isNotEmpty) {
      buffer.write(' (${variantLabel!.trim()})');
    }
    if (sku != null && sku!.trim().isNotEmpty) {
      buffer.write(' [SKU: ${sku!.trim()}]');
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [
    id,
    orderId,
    productName,
    variantLabel,
    sku,
    quantity,
    unitCode,
    unitPrice,
    discountAmount,
    subtotal,
  ];
}

/// Detalle completo de un pedido o boleta/factura asociado a la cuenta de crédito.
class CustomerCreditOrderReport extends Equatable {
  final String orderId;
  final String documentType;
  final String? documentSeries;
  final String? documentNumber;
  final String receiptNumber;
  final DateTime? createdAt;
  final DateTime? documentDate;
  final DateTime? dueDate;
  final String? warehouseName;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final String? paymentReference;
  final String currencyCode;
  final double subtotalAmount;
  final double taxAmount;
  final double discountAmount;
  final double totalAmount;
  final double amountPaid;
  final List<CustomerCreditOrderItemDetail> items;
  final List<CreditMovementEntity> linkedMovements;

  const CustomerCreditOrderReport({
    required this.orderId,
    this.documentType = 'NINGUNO',
    this.documentSeries,
    this.documentNumber,
    required this.receiptNumber,
    this.createdAt,
    this.documentDate,
    this.dueDate,
    this.warehouseName,
    this.status = 'COMPLETED',
    this.paymentStatus = 'PENDING',
    this.paymentMethod = 'CRÉDITO',
    this.paymentReference,
    this.currencyCode = 'PEN',
    this.subtotalAmount = 0.0,
    this.taxAmount = 0.0,
    this.discountAmount = 0.0,
    required this.totalAmount,
    this.amountPaid = 0.0,
    this.items = const [],
    this.linkedMovements = const [],
  });

  bool get isCancelled => status.toUpperCase() == 'CANCELLED';

  double get pendingAmount {
    if (isCancelled) return 0.0;
    final diff = totalAmount - amountPaid;
    return diff > 0.005 ? diff : 0.0;
  }

  String get currencySymbol {
    switch (currencyCode.toUpperCase()) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'PEN':
      default:
        return 'S/';
    }
  }

  String get receiptTypeLabel {
    switch (documentType.toUpperCase()) {
      case 'BOLETA':
        return 'BOLETA';
      case 'FACTURA':
        return 'FACTURA';
      case 'NOTA_VENTA':
        return 'NOTA DE VENTA';
      case 'TICKET':
        return 'TICKET';
      default:
        return 'PEDIDO';
    }
  }

  String get displayDocumentTitle => '$receiptTypeLabel $receiptNumber';

  String get paymentStatusLabel {
    if (isCancelled) return 'Anulado';
    switch (paymentStatus.toUpperCase()) {
      case 'PAID':
        return 'Pagado';
      case 'PARTIAL':
        return 'Pago Parcial';
      case 'PENDING':
        return 'Por Pagar';
      default:
        return paymentStatus;
    }
  }

  DateTime? get effectiveDate => documentDate ?? createdAt;

  @override
  List<Object?> get props => [
    orderId,
    documentType,
    documentSeries,
    documentNumber,
    receiptNumber,
    createdAt,
    documentDate,
    dueDate,
    warehouseName,
    status,
    paymentStatus,
    paymentMethod,
    paymentReference,
    currencyCode,
    subtotalAmount,
    taxAmount,
    discountAmount,
    totalAmount,
    amountPaid,
    items,
    linkedMovements,
  ];
}

/// Resumen consolidado por producto adquirido en los pedidos del reporte.
class CustomerCreditProductSummary extends Equatable {
  final String productName;
  final String? variantLabel;
  final String? sku;
  final double totalQuantity;
  final int orderCount;
  final double totalAmount;

  const CustomerCreditProductSummary({
    required this.productName,
    this.variantLabel,
    this.sku,
    required this.totalQuantity,
    required this.orderCount,
    required this.totalAmount,
  });

  String get formattedQuantity {
    if (totalQuantity == totalQuantity.roundToDouble()) {
      return totalQuantity.toInt().toString();
    }
    return totalQuantity
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  String get fullDescription {
    final buffer = StringBuffer(productName);
    if (variantLabel != null && variantLabel!.trim().isNotEmpty) {
      buffer.write(' (${variantLabel!.trim()})');
    }
    if (sku != null && sku!.trim().isNotEmpty) {
      buffer.write(' [SKU: ${sku!.trim()}]');
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [
    productName,
    variantLabel,
    sku,
    totalQuantity,
    orderCount,
    totalAmount,
  ];
}

/// Reporte integral de crédito del cliente: ficha, pedidos/boletas, productos y libro completo.
class CustomerCreditReportEntity extends Equatable {
  final CustomerCreditEntity account;
  final List<CreditMovementEntity> movements;
  final List<CustomerCreditOrderReport> orders;
  final List<CustomerCreditProductSummary> productSummary;
  final double totalCharged;
  final double totalPaid;
  final double totalRefunded;
  final DateTime generatedAt;
  final String? dateFilter;

  const CustomerCreditReportEntity({
    required this.account,
    this.movements = const [],
    this.orders = const [],
    this.productSummary = const [],
    this.totalCharged = 0.0,
    this.totalPaid = 0.0,
    this.totalRefunded = 0.0,
    required this.generatedAt,
    this.dateFilter,
  });

  double get totalUnitsCount => orders
      .where((o) => !o.isCancelled)
      .fold<double>(
        0.0,
        (acc, o) =>
            acc + o.items.fold<double>(0.0, (sum, item) => sum + item.quantity),
      );

  int get pendingOrdersCount =>
      orders.where((o) => !o.isCancelled && o.pendingAmount > 0).length;

  /// Construye un [CustomerCreditReportEntity] filtrando solo pedidos con saldo
  /// (y opcionalmente sus movimientos vinculados), útil para vistas rápidas.
  CustomerCreditReportEntity onlyPendingOrders() {
    final pendingOrders = orders
        .where((o) => !o.isCancelled && o.pendingAmount > 0)
        .toList(growable: false);
    final pendingIds = pendingOrders.map((o) => o.orderId).toSet();
    final filteredMovements = movements
        .where((m) => m.orderId != null && pendingIds.contains(m.orderId))
        .toList(growable: false);

    return CustomerCreditReportEntity(
      account: account,
      movements: filteredMovements,
      orders: pendingOrders,
      productSummary: buildProductSummary(pendingOrders),
      totalCharged: totalCharged,
      totalPaid: totalPaid,
      totalRefunded: totalRefunded,
      generatedAt: generatedAt,
      dateFilter: dateFilter,
    );
  }

  /// Agrupa el consolidado de productos desde una lista de pedidos no anulados.
  static List<CustomerCreditProductSummary> buildProductSummary(
    List<CustomerCreditOrderReport> orders,
  ) {
    final grouped = <String, _ProductAccumulator>{};
    for (final order in orders) {
      if (order.isCancelled) continue;
      for (final item in order.items) {
        final key =
            '${item.productName.trim().toLowerCase()}|'
            '${(item.variantLabel ?? '').trim().toLowerCase()}|'
            '${(item.sku ?? '').trim().toLowerCase()}';
        final current = grouped.putIfAbsent(
          key,
          () => _ProductAccumulator(
            productName: item.productName,
            variantLabel: item.variantLabel,
            sku: item.sku,
          ),
        );
        current.totalQuantity += item.quantity;
        current.totalAmount += item.subtotal;
        current.orderIds.add(order.orderId);
      }
    }

    final result = grouped.values
        .map(
          (e) => CustomerCreditProductSummary(
            productName: e.productName,
            variantLabel: e.variantLabel,
            sku: e.sku,
            totalQuantity: e.totalQuantity,
            orderCount: e.orderIds.length,
            totalAmount: e.totalAmount,
          ),
        )
        .toList(growable: false);

    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }

  @override
  List<Object?> get props => [
    account,
    movements,
    orders,
    productSummary,
    totalCharged,
    totalPaid,
    totalRefunded,
    generatedAt,
    dateFilter,
  ];
}

class _ProductAccumulator {
  final String productName;
  final String? variantLabel;
  final String? sku;
  double totalQuantity = 0.0;
  double totalAmount = 0.0;
  final Set<String> orderIds = {};

  _ProductAccumulator({required this.productName, this.variantLabel, this.sku});
}
