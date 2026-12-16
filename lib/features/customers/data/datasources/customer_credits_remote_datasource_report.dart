part of 'customer_credits_remote_datasource.dart';

const String _detailedOrdersSelectColumns = '''
  id,
  customer_id,
  customer_record_id,
  customer_name,
  total_amount,
  discount_amount,
  subtotal_amount,
  tax_amount,
  amount_paid,
  payment_method,
  payment_status,
  status,
  due_date,
  created_at,
  document_type,
  document_series,
  document_number,
  document_date,
  payment_reference,
  currency_code,
  warehouses!orders_store_id_fkey ( id, name )
''';

const String _detailedOrderItemsSelectColumns = '''
  id,
  order_id,
  product_id,
  variant_id,
  quantity,
  applied_price,
  discount_amount,
  unit_code,
  products ( id, name ),
  product_variants (
    id,
    sku,
    variant_attribute_values (
      attribute_values (
        value,
        attributes ( name )
      )
    )
  )
''';

Future<CustomerCreditReportEntity> _buildDetailedCreditReportImpl(
  CustomerCreditsRemoteDataSourceImpl ds, {
  required String creditId,
  String? customerId,
  String? dateFilter,
}) async {
  CustomerCreditEntity? account;
  if (creditId.trim().isNotEmpty) {
    account = await ds.getCreditAccountById(creditId.trim());
  }
  if (account == null && customerId != null && customerId.trim().isNotEmpty) {
    account = await ds.getCreditAccountByCustomer(customerId.trim());
  }

  final resolvedCreditId =
      account?.id ?? (creditId.trim().isNotEmpty ? creditId.trim() : '');
  final resolvedCustomerId =
      account?.effectiveCustomerId ?? (customerId?.trim() ?? '');

  account ??= CustomerCreditEntity(
    id: resolvedCreditId,
    customerRecordId: resolvedCustomerId,
    profileId: resolvedCustomerId,
    customerName: 'Cliente',
  );

  final normalizedFilter =
      (dateFilter == null || dateFilter == 'all' || dateFilter.trim().isEmpty)
          ? null
          : dateFilter.trim();

  // 1. Descargar TODOS los movimientos sin truncar (paginación interna de 500 filas)
  final allMovements = <CreditMovementEntity>[];
  if (resolvedCreditId.isNotEmpty) {
    const batchSize = 500;
    int offset = 0;
    while (true) {
      final page = await ds.getCreditMovements(
        creditId: resolvedCreditId,
        limit: batchSize,
        offset: offset,
        dateFilter: normalizedFilter,
      );
      allMovements.addAll(page.items);
      if (page.items.length < batchSize ||
          allMovements.length >= page.totalCount ||
          offset >= 5000) {
        break;
      }
      offset += batchSize;
    }
  }

  double totalCharged = 0.0;
  double totalPaid = 0.0;
  double totalRefunded = 0.0;
  final linkedOrderIds = <String>{};
  final movementsByOrder = <String, List<CreditMovementEntity>>{};

  for (final mov in allMovements) {
    final type = mov.movementType.toUpperCase();
    if (type == 'CHARGE') {
      totalCharged += mov.amount;
    } else if (type == 'REFUND') {
      totalRefunded += mov.amount;
    } else {
      totalPaid += mov.amount;
    }
    final oid = mov.orderId;
    if (oid != null && oid.trim().isNotEmpty) {
      linkedOrderIds.add(oid);
      movementsByOrder.putIfAbsent(oid, () => []).add(mov);
    }
  }

  // 2. Consultar en batch todos los pedidos vinculados y pedidos a crédito/pendientes del cliente
  final ordersMap = <String, Map<String, dynamic>>{};

  if (linkedOrderIds.isNotEmpty) {
    final idsList = linkedOrderIds.toList(growable: false);
    for (int i = 0; i < idsList.length; i += 100) {
      final chunk = idsList.sublist(
        i,
        (i + 100) > idsList.length ? idsList.length : (i + 100),
      );
      final linkedRows = await ds._supabase
          .from('orders')
          .select(_detailedOrdersSelectColumns)
          .inFilter('id', chunk)
          .timeout(CustomerCreditsRemoteDataSourceImpl._timeout);
      for (final raw in (linkedRows as List<dynamic>)) {
        final row = Map<String, dynamic>.from(raw as Map);
        final oid = row['id'] as String?;
        if (oid != null) ordersMap[oid] = row;
      }
    }
  }

  if (resolvedCustomerId.isNotEmpty) {
    var customerOrdersQuery = ds._supabase
        .from('orders')
        .select(_detailedOrdersSelectColumns)
        .or(
          'customer_record_id.eq.$resolvedCustomerId,customer_id.eq.$resolvedCustomerId',
        )
        .or('payment_method.ilike.%CRED%,payment_status.in.(PENDING,PARTIAL)');

    final startIso = _resolveStartIso(normalizedFilter);
    if (startIso != null) {
      customerOrdersQuery = customerOrdersQuery.gte('created_at', startIso);
    }

    final customerRows = await customerOrdersQuery
        .order('created_at', ascending: false)
        .limit(200)
        .timeout(CustomerCreditsRemoteDataSourceImpl._timeout);

    for (final raw in (customerRows as List<dynamic>)) {
      final row = Map<String, dynamic>.from(raw as Map);
      final oid = row['id'] as String?;
      if (oid != null) ordersMap.putIfAbsent(oid, () => row);
    }
  }

  // 3. Consultar en 1 batch (chunks de 100) TODOS los productos (`order_items`)
  final itemsByOrder = <String, List<CustomerCreditOrderItemDetail>>{};
  final allOrderIds = ordersMap.keys.toList(growable: false);
  for (int i = 0; i < allOrderIds.length; i += 100) {
    final chunk = allOrderIds.sublist(
      i,
      (i + 100) > allOrderIds.length ? allOrderIds.length : (i + 100),
    );
    final rawItems = await ds._supabase
        .from('order_items')
        .select(_detailedOrderItemsSelectColumns)
        .inFilter('order_id', chunk)
        .order('created_at', ascending: true)
        .timeout(CustomerCreditsRemoteDataSourceImpl._timeout);

    for (final raw in (rawItems as List<dynamic>)) {
      final row = Map<String, dynamic>.from(raw as Map);
      final parsed = _mapDetailedOrderItem(row);
      itemsByOrder.putIfAbsent(parsed.orderId, () => []).add(parsed);
    }
  }

  // 4. Construir modelos de pedidos ordenados cronológicamente (más reciente primero)
  final orderReports = ordersMap.values
      .map(
        (row) => _mapDetailedOrderReport(
          row,
          items: itemsByOrder[row['id']] ?? const [],
          linkedMovements: movementsByOrder[row['id']] ?? const [],
        ),
      )
      .toList(growable: false);

  orderReports.sort((a, b) {
    final da = a.effectiveDate ?? DateTime.fromMillisecondsSinceEpoch(0);
    final db = b.effectiveDate ?? DateTime.fromMillisecondsSinceEpoch(0);
    return db.compareTo(da);
  });

  final productSummary = CustomerCreditReportEntity.buildProductSummary(
    orderReports,
  );

  return CustomerCreditReportEntity(
    account: account,
    movements: allMovements,
    orders: orderReports,
    productSummary: productSummary,
    totalCharged: totalCharged,
    totalPaid: totalPaid,
    totalRefunded: totalRefunded,
    generatedAt: DateTime.now(),
    dateFilter: normalizedFilter,
  );
}

String? _resolveStartIso(String? dateFilter) {
  if (dateFilter == null || dateFilter == 'all') return null;
  final now = DateTime.now();
  if (dateFilter == '30_days') {
    return now.subtract(const Duration(days: 30)).toUtc().toIso8601String();
  }
  if (dateFilter == 'this_month') {
    return DateTime(now.year, now.month, 1).toUtc().toIso8601String();
  }
  return null;
}

CustomerCreditOrderReport _mapDetailedOrderReport(
  Map<String, dynamic> row, {
  required List<CustomerCreditOrderItemDetail> items,
  required List<CreditMovementEntity> linkedMovements,
}) {
  final id = row['id'] as String;
  final docType = (row['document_type'] as String? ?? 'NINGUNO').toUpperCase();
  final docSeries = row['document_series'] as String?;
  final docNumber = row['document_number'] as String?;

  final String receiptNumber;
  if (docNumber != null && docNumber.trim().isNotEmpty) {
    receiptNumber = docNumber.trim();
  } else {
    final prefix = switch (docType) {
      'FACTURA' => 'F',
      'BOLETA' => 'B',
      'NOTA_VENTA' => 'NV',
      _ => '',
    };
    final shortCode =
        id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();
    receiptNumber = prefix.isNotEmpty ? '$prefix-$shortCode' : '#$shortCode';
  }

  final warehouseMap =
      row['warehouses'] is Map
          ? Map<String, dynamic>.from(row['warehouses'] as Map)
          : null;

  return CustomerCreditOrderReport(
    orderId: id,
    documentType: docType,
    documentSeries: docSeries,
    documentNumber: docNumber,
    receiptNumber: receiptNumber,
    createdAt:
        row['created_at'] != null
            ? DateTime.tryParse(row['created_at'].toString())?.toLocal()
            : null,
    documentDate:
        row['document_date'] != null
            ? DateTime.tryParse(row['document_date'].toString())?.toLocal()
            : null,
    dueDate:
        row['due_date'] != null
            ? DateTime.tryParse(row['due_date'].toString())?.toLocal()
            : null,
    warehouseName: warehouseMap?['name'] as String?,
    status: (row['status'] as String? ?? 'COMPLETED').toUpperCase(),
    paymentStatus:
        (row['payment_status'] as String? ?? 'PENDING').toUpperCase(),
    paymentMethod: row['payment_method'] as String? ?? 'CRÉDITO',
    paymentReference: row['payment_reference'] as String?,
    currencyCode: (row['currency_code'] as String? ?? 'PEN').toUpperCase(),
    subtotalAmount: (row['subtotal_amount'] as num?)?.toDouble() ?? 0.0,
    taxAmount: (row['tax_amount'] as num?)?.toDouble() ?? 0.0,
    discountAmount: (row['discount_amount'] as num?)?.toDouble() ?? 0.0,
    totalAmount: (row['total_amount'] as num?)?.toDouble() ?? 0.0,
    amountPaid: (row['amount_paid'] as num?)?.toDouble() ?? 0.0,
    items: items,
    linkedMovements: linkedMovements,
  );
}

CustomerCreditOrderItemDetail _mapDetailedOrderItem(Map<String, dynamic> row) {
  final product =
      row['products'] is Map
          ? Map<String, dynamic>.from(row['products'] as Map)
          : null;
  final variant =
      row['product_variants'] is Map
          ? Map<String, dynamic>.from(row['product_variants'] as Map)
          : null;

  final variantParts = <String>[];
  final vavList = variant?['variant_attribute_values'] as List<dynamic>? ?? [];
  for (final vav in vavList) {
    if (vav is! Map) continue;
    final attrValue = vav['attribute_values'] as Map?;
    if (attrValue == null) continue;
    final val = attrValue['value']?.toString().trim() ?? '';
    final attr = attrValue['attributes'] as Map?;
    final key = attr?['name']?.toString().trim() ?? '';
    if (val.isNotEmpty) {
      variantParts.add(key.isNotEmpty ? '$key: $val' : val);
    }
  }

  final rawVariantLabel = variantParts.join(' | ').trim();
  final lowerVariant = rawVariantLabel.toLowerCase();
  final cleanVariantLabel =
      (rawVariantLabel.isEmpty ||
              rawVariantLabel == '()' ||
              lowerVariant == 'variante estándar' ||
              lowerVariant == 'estándar' ||
              lowerVariant == 'única')
          ? null
          : rawVariantLabel;

  final qty = (row['quantity'] as num?)?.toDouble() ?? 1.0;
  final unitPrice = (row['applied_price'] as num?)?.toDouble() ?? 0.0;
  final discount = (row['discount_amount'] as num?)?.toDouble() ?? 0.0;
  final rawSubtotal = (qty * unitPrice) - discount;

  return CustomerCreditOrderItemDetail(
    id: row['id'] as String? ?? '',
    orderId: row['order_id'] as String? ?? '',
    productName:
        (product?['name'] as String?)?.trim().isNotEmpty == true
            ? (product!['name'] as String).trim()
            : 'Producto',
    variantLabel: cleanVariantLabel,
    sku: (variant?['sku'] as String?)?.trim(),
    quantity: qty,
    unitCode: row['unit_code'] as String? ?? 'NIU',
    unitPrice: unitPrice,
    discountAmount: discount,
    subtotal: rawSubtotal > 0 ? rawSubtotal : 0.0,
  );
}
