import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/detail_sheet_header.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_formatters.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_payment_badge.dart';

/// Panel de detalle de entrada virtualizado ([CustomScrollView] + [SliverList.builder])
/// para bajo consumo de RAM/GPU en listas largas de productos.
class InventoryEntryDetailSheet extends StatefulWidget {
  final InventoryEntryEntity entry;
  final Future<Either<Failure, List<InventoryEntryItemEntity>>> Function()
  loadItems;
  final bool isBottomSheet;

  const InventoryEntryDetailSheet({
    super.key,
    required this.entry,
    required this.loadItems,
    this.isBottomSheet = true,
  });

  @override
  State<InventoryEntryDetailSheet> createState() =>
      _InventoryEntryDetailSheetState();
}

class _InventoryEntryDetailSheetState extends State<InventoryEntryDetailSheet> {
  List<InventoryEntryItemEntity>? _items;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  @override
  void didUpdateWidget(covariant InventoryEntryDetailSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.id != widget.entry.id) {
      setState(() {
        _loading = true;
        _errorMessage = null;
        _items = null;
      });
      _fetchItems();
    }
  }

  Future<void> _fetchItems() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await widget.loadItems();
    if (!mounted) return;

    result.fold(
      (failure) {
        setState(() {
          _loading = false;
          _errorMessage = failure.message;
        });
      },
      (items) {
        setState(() {
          _items = items;
          _loading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final shortId = InventoryEntryFormatters.formatShortId(entry.id);

    return Container(
      height:
          widget.isBottomSheet
              ? MediaQuery.sizeOf(context).height * 0.85
              : null,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius:
            widget.isBottomSheet
                ? const BorderRadius.vertical(top: Radius.circular(28))
                : BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isBottomSheet)
            DetailSheetHeader(
              title: 'Detalle de Entrada',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      shortId,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    tooltip: 'Copiar ID completo',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: entry.id));
                      AppSnackbar.show(
                        context,
                        message: 'ID copiado al portapapeles',
                        type: SnackbarType.info,
                      );
                    },
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.move_to_inbox_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Detalle de Entrada $shortId',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    tooltip: 'Copiar ID completo',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: entry.id));
                      AppSnackbar.show(
                        context,
                        message: 'ID copiado al portapapeles',
                        type: SnackbarType.info,
                      );
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _EntryMetadataCard(
                          entry: entry,
                          isBottomSheet: widget.isBottomSheet,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Productos Ingresados',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_loading)
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
                    sliver: SliverToBoxAdapter(child: _ItemsSkeleton()),
                  )
                else if (_errorMessage != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _fetchItems,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (_items == null || _items!.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'No hay productos en esta entrada.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    sliver: SliverList.builder(
                      itemCount: _items!.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: RepaintBoundary(
                            child: _EntryDetailItemTile(item: _items![index]),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryMetadataCard extends StatelessWidget {
  final InventoryEntryEntity entry;
  final bool isBottomSheet;

  const _EntryMetadataCard({required this.entry, required this.isBottomSheet});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PROVEEDOR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  entry.supplierName ?? 'Sin proveedor',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (entry.paymentMode != null)
                InventoryEntryPaymentBadge(
                  paymentMode: entry.paymentMode,
                  detailed: true,
                ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ALMACÉN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.warehouseName ?? 'Sin almacén',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'FECHA INGRESO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    InventoryEntryFormatters.formatLocalDateTime(
                      entry.createdAt,
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (entry.documentNumber != null &&
              entry.documentNumber!.trim().isNotEmpty) ...[
            const Divider(height: 20, color: AppColors.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'COMPROBANTE FÍSICO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.documentType} · ${entry.documentNumber}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (entry.documentDate != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'FECHA EMISIÓN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        InventoryEntryFormatters.formatDate(entry.documentDate),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (entry.purchaseOrderId != null) ...[
            const Divider(height: 20, color: AppColors.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ORDEN DE COMPRA ASOCIADA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.purple.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 14,
                                color: Colors.purple.shade700,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                InventoryEntryFormatters.formatShortId(
                                  entry.purchaseOrderId!,
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.purple.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          tooltip: 'Copiar ID de Orden',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: entry.purchaseOrderId!),
                            );
                            AppSnackbar.show(
                              context,
                              message: 'ID de Orden copiado',
                              type: SnackbarType.info,
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    if (isBottomSheet) {
                      Navigator.of(context).pop();
                    }
                    context.go(
                      '/purchase-orders?selectedId=${entry.purchaseOrderId}',
                    );
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: const Text(
                    'Ver Orden',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.purple.shade700,
                    side: BorderSide(color: Colors.purple.shade300),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (entry.notes != null && entry.notes!.trim().isNotEmpty) ...[
            const Divider(height: 20, color: AppColors.border),
            const Text(
              'NOTAS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              entry.notes!.trim(),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL ENTRADA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.itemCount > 0
                        ? '${entry.itemCount} producto${entry.itemCount != 1 ? 's' : ''} (${InventoryEntryFormatters.formatQuantity(entry.totalQuantity)} uds.)'
                        : '0 productos',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                'S/ ${entry.totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: AppColors.primary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryDetailItemTile extends StatelessWidget {
  final InventoryEntryItemEntity item;

  const _EntryDetailItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (48 * dpr).round().clamp(64, 192);
    final hasVariant =
        item.variantLabel.trim().isNotEmpty &&
        item.variantLabel.trim() != 'Única' &&
        item.variantLabel.trim().toLowerCase() != 'variante estándar' &&
        item.variantLabel.trim().toLowerCase() != 'variante única';

    final subtitleParts = <String>[
      if (hasVariant) item.variantLabel.trim(),
      if (item.usesBatches &&
          item.batchNumber.isNotEmpty &&
          item.batchNumber != 'DEFAULT')
        'Lote: ${item.batchNumber}',
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child:
                  item.imageUrl != null && item.imageUrl!.trim().isNotEmpty
                      ? CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: cachePx,
                        memCacheHeight: cachePx,
                        placeholder: (_, _) => const SizedBox.shrink(),
                        errorWidget:
                            (_, _, _) => const Icon(
                              Icons.inventory_2_outlined,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                      )
                      : const Icon(
                        Icons.inventory_2_outlined,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
                if (item.usesBatches && item.expiryDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Vence: ${InventoryEntryFormatters.formatDate(item.expiryDate)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${InventoryEntryFormatters.formatQuantity(item.quantity)} uds.',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'S/ ${item.unitCost.toStringAsFixed(2)} c/u',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'S/ ${item.subtotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemsSkeleton extends StatelessWidget {
  const _ItemsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(4, (_) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                AppShimmer(width: 48, height: 48, borderRadius: 8),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppShimmer(width: 120, height: 14, borderRadius: 4),
                      SizedBox(height: 6),
                      AppShimmer(width: 80, height: 10, borderRadius: 4),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppShimmer(width: 50, height: 14, borderRadius: 4),
                    SizedBox(height: 6),
                    AppShimmer(width: 70, height: 10, borderRadius: 4),
                    SizedBox(height: 6),
                    AppShimmer(width: 60, height: 14, borderRadius: 4),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
