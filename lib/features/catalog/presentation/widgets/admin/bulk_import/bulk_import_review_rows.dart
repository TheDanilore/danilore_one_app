part of 'bulk_import_review_view.dart';

/// Barra que queda fija arriba al hacer scroll (filtros de la revisión).
class BulkImportPinnedBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;
  final double height;
  const BulkImportPinnedBarDelegate({
    required this.child,
    required this.background,
    required this.height,
  });

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: background,
        border:
            overlapsContent
                ? Border(
                  bottom: BorderSide(color: AppColors.brdSubtle(context)),
                )
                : null,
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant BulkImportPinnedBarDelegate old) => true;
}

class BulkImportDetailBlock extends StatelessWidget {
  final ImportRow row;
  final ImportStockMode mode;
  const BulkImportDetailBlock({
    super.key,
    required this.row,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    if (row.issues.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in row.issues)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    i.severity == IssueSeverity.error
                        ? Icons.cancel_outlined
                        : Icons.warning_amber_rounded,
                    size: 14,
                    color:
                        i.severity == IssueSeverity.error
                            ? AppColors.error
                            : AppColors.warning,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${i.column}: ${i.message}',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color:
                            i.severity == IssueSeverity.error
                                ? AppColors.error
                                : (AppColors.isDark(context)
                                    ? AppColors.warning
                                    : AppColors.warningDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    final ex = row.existing;
    if (ex != null && row.stock != null) {
      final cur = ex.currentStock;
      final next = mode == ImportStockMode.add ? cur + row.stock! : row.stock!;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 14,
            color: bulkImportMuted(context),
          ),
          const SizedBox(width: 5),
          Text(
            'Stock: $cur → $next',
            style: TextStyle(fontSize: 12.5, color: bulkImportMuted(context)),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

class BulkImportTableRow extends StatelessWidget {
  final ImportRow row;
  final ImportStockMode mode;
  final double extraDetailWidth;
  const BulkImportTableRow({
    super.key,
    required this.row,
    required this.mode,
    required this.extraDetailWidth,
  });

  @override
  Widget build(BuildContext context) {
    const cols = _BulkImportReviewViewState.cols;
    Text t(String s, {Color? color, FontWeight? w}) => Text(
      s,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, color: color, fontWeight: w),
    );

    final cells = <Widget>[
      t('${row.line}', color: bulkImportMuted(context)),
      bulkImportStatusBadge(row),
      t(row.productName.isEmpty ? '—' : row.productName, w: FontWeight.w600),
      t(row.brand.isEmpty ? '-' : row.brand),
      t(row.variantName.isEmpty ? 'Único' : row.variantName),
      t(row.sku.isEmpty ? '-' : row.sku),
      t(bulkImportMoney(row.cost)),
      t(bulkImportMoney(row.salePrice)),
      t(bulkImportMoney(row.wholesalePrice)),
      t(row.stock?.toString() ?? '-'),
      t(row.effectiveUsesLots && row.lotCode.isNotEmpty ? row.lotCode : '-'),
      t(
        row.effectiveUsesLots && row.expiry != null
            ? bulkImportDate(row.expiry!)
            : '-',
      ),
      BulkImportDetailBlock(row: row, mode: mode),
    ];

    return Container(
      color: row.hasError ? AppColors.error.withValues(alpha: 0.05) : null,
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cells.length; i++)
            SizedBox(
              width:
                  i == cells.length - 1
                      ? cols[i].$2 + extraDetailWidth
                      : cols[i].$2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: cells[i],
              ),
            ),
        ],
      ),
    );
  }
}

/// Tarjeta de fila para pantallas angostas.
class BulkImportRowCard extends StatelessWidget {
  final ImportRow row;
  final ImportStockMode mode;
  const BulkImportRowCard({super.key, required this.row, required this.mode});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (row.brand.isNotEmpty) row.brand,
      row.variantName.isEmpty ? 'Único' : row.variantName,
      if (row.sku.isNotEmpty) row.sku,
    ].join(' · ');

    Widget kv(String k, String v) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          k,
          style: TextStyle(fontSize: 11, color: bulkImportMuted(context)),
        ),
        const SizedBox(height: 1),
        Text(
          v,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
      ],
    );

    final hasDetail =
        row.issues.isNotEmpty || (row.existing != null && row.stock != null);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:
            row.hasError
                ? AppColors.error.withValues(alpha: 0.05)
                : AppColors.surf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              row.hasError
                  ? AppColors.error.withValues(alpha: 0.4)
                  : AppColors.brd(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: bulkImportStatusBadge(row),
                ),
              ),
              Text(
                'Fila ${row.line}',
                style: TextStyle(fontSize: 12, color: bulkImportMuted(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            row.productName.isEmpty ? '—' : row.productName,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12.5, color: bulkImportMuted(context)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              kv('Compra', bulkImportMoney(row.cost)),
              kv('Venta', bulkImportMoney(row.salePrice)),
              if (row.wholesalePrice != null)
                kv('Mayor', bulkImportMoney(row.wholesalePrice)),
              kv('Stock', row.stock?.toString() ?? '-'),
              if (row.effectiveUsesLots && row.lotCode.isNotEmpty)
                kv('Lote', row.lotCode),
              if (row.effectiveUsesLots && row.expiry != null)
                kv('Vence', bulkImportDate(row.expiry!)),
            ],
          ),
          if (hasDetail) ...[
            const SizedBox(height: 10),
            BulkImportDetailBlock(row: row, mode: mode),
          ],
        ],
      ),
    );
  }
}
