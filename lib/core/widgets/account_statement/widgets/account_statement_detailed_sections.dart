part of 'account_statement_document_preview.dart';

class _DetailedOrdersSection extends StatelessWidget {
  final List<CustomerCreditOrderReport> orders;
  final String currencySymbol;

  const _DetailedOrdersSection({
    required this.orders,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'PEDIDOS, BOLETAS Y PRODUCTOS',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF64748B),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              '${orders.length} comprobantes',
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (orders.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'No hay pedidos ni boletas registrados para este filtro.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          )
        else
          ...orders.map((order) {
            final oSym = order.currencySymbol;
            final oDate =
                order.effectiveDate != null
                    ? dateFmt.format(order.effectiveDate!)
                    : '-';
            final badgeColor =
                order.isCancelled
                    ? const Color(0xFFDC2626)
                    : (order.pendingAmount > 0
                        ? const Color(0xFFD97706)
                        : const Color(0xFF16A34A));
            final badgeBg =
                order.isCancelled
                    ? const Color(0xFFFEF2F2)
                    : (order.pendingAmount > 0
                        ? const Color(0xFFFFFBEB)
                        : const Color(0xFFF0FDF4));

            final orderPayments = order.linkedMovements
                .where((m) => m.movementType.toUpperCase() != 'CHARGE')
                .toList(growable: false);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFCBD5E1)),
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.displayDocumentTitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  oDate,
                                  order.paymentMethod,
                                  if (order.warehouseName != null &&
                                      order.warehouseName!.isNotEmpty)
                                    order.warehouseName!,
                                ].join(' · '),
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            order.paymentStatusLabel.toUpperCase(),
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Cabecera productos
                  Container(
                    color: const Color(0xFF1E293B),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 38,
                          child: Text(
                            'CANT.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'PRODUCTO / VARIANTE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 58,
                          child: Text(
                            'P. UNIT.',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text(
                            'SUBTOTAL',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (order.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'Sin ítems de productos registrados.',
                        style: TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    )
                  else
                    ...order.items.map(
                      (item) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFF1F5F9)),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 38,
                              child: Text(
                                item.formattedQuantity,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                item.fullDescription,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 58,
                              child: Text(
                                '$oSym ${item.unitPrice.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 64,
                              child: Text(
                                '$oSym ${item.subtotal.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Totales y abonos vinculados
                  Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total: $oSym ${order.totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Pagado: $oSym ${order.amountPaid.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                            Text(
                              'Pendiente: $oSym ${order.pendingAmount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color:
                                    order.pendingAmount > 0
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ),
                        if (orderPayments.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Abonos al pedido: ${orderPayments.map((m) {
                              final d = m.createdAt != null ? DateFormat('dd/MM/yy', 'es').format(m.createdAt!) : '-';
                              return '$d $currencySymbol ${m.amount.toStringAsFixed(2)} (${m.paymentMethod ?? m.orderPaymentMethod ?? 'Caja'})';
                            }).join(' · ')}',
                            style: const TextStyle(
                              fontSize: 8.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _ConsolidatedProductsSection extends StatelessWidget {
  final List<CustomerCreditProductSummary> products;
  final String currencySymbol;

  const _ConsolidatedProductsSection({
    required this.products,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'CONSOLIDADO DE PRODUCTOS',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF64748B),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              '${products.length} productos',
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: const Color(0xFF1E293B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'PRODUCTO / VARIANTE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: Text(
                        'PED.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: Text(
                        'CANT.',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Text(
                        'IMPORTE',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...products.map(
                (p) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFF1F5F9)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.fullDescription,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 50,
                        child: Text(
                          '${p.orderCount}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 50,
                        child: Text(
                          p.formattedQuantity,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 72,
                        child: Text(
                          '$currencySymbol ${p.totalAmount.toStringAsFixed(2)}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MovementsLedgerPreviewSection extends StatelessWidget {
  final List<StatementItem> items;
  final String currencySymbol;

  const _MovementsLedgerPreviewSection({
    required this.items,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'MOVIMIENTOS REGISTRADOS',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF64748B),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              '${items.length} total',
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: const Color(0xFF1E293B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 66,
                      child: Text(
                        'FECHA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 64,
                      child: Text(
                        'TIPO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'BOLETA / MÉTODO / NOTA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      'MONTO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No hay movimientos para mostrar.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                ...items.map((it) {
                  final dateStr =
                      it.date != null
                          ? DateFormat('dd/MM/yy', 'es').format(it.date!)
                          : '-';
                  final badgeBg =
                      it.isCharge
                          ? const Color(0xFFFEF2F2)
                          : (it.isRefund
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFF0FDF4));
                  final badgeFg =
                      it.isCharge
                          ? const Color(0xFFDC2626)
                          : (it.isRefund
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFF16A34A));
                  final refText = [
                    if (it.orderNumber != null &&
                        it.orderNumber!.trim().isNotEmpty)
                      it.orderNumber!.trim(),
                    if (it.notes != null && it.notes!.trim().isNotEmpty)
                      it.notes!.trim()
                    else if (it.method != null && it.method!.trim().isNotEmpty)
                      it.method!.trim(),
                  ].join(' · ');

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 66,
                          child: Text(
                            dateStr,
                            style: const TextStyle(
                              fontSize: 9,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              it.typeBadgeLabel,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                color: badgeFg,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              refText.isNotEmpty ? refText : '-',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          '$currencySymbol ${it.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}
