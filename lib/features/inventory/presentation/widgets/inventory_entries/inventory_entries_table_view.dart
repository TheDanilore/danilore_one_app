import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_formatters.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_payment_badge.dart';

class InventoryEntriesTableView extends StatefulWidget {
  final List<InventoryEntryEntity> entries;
  final InventoryEntryEntity? selectedEntry;
  final ValueChanged<InventoryEntryEntity> onSelectEntry;
  final VoidCallback? onRefresh;
  final AdminTablePaginationConfig? paginationConfig;
  final String? sortColumnId;
  final bool isSortAscending;
  final void Function(String columnId, bool isAscending)? onSort;

  const InventoryEntriesTableView({
    super.key,
    required this.entries,
    required this.selectedEntry,
    required this.onSelectEntry,
    this.onRefresh,
    this.paginationConfig,
    this.sortColumnId,
    this.isSortAscending = false,
    this.onSort,
  });

  @override
  State<InventoryEntriesTableView> createState() =>
      _InventoryEntriesTableViewState();
}

class _InventoryEntriesTableViewState extends State<InventoryEntriesTableView> {
  final Set<Object> _selectedIds = {};

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.show(
      context,
      message: '$label copiado al portapapeles',
      type: SnackbarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminProTable<InventoryEntryEntity>(
      items: widget.entries,
      itemId: (e) => e.id,
      selectedIds: _selectedIds,
      onSelectionChanged: (newSet) {
        setState(() {
          _selectedIds
            ..clear()
            ..addAll(newSet);
        });
      },
      sortColumnId: widget.sortColumnId,
      isSortAscending: widget.isSortAscending,
      onSort: widget.onSort,
      paginationConfig: widget.paginationConfig,
      onRowTap: widget.onSelectEntry,
      minTableWidth: 1000.0,
      margin: EdgeInsets.zero,
      exportConfig: const AdminTableExportConfig<InventoryEntryEntity>(
        title: 'Entradas de Inventario',
        fileNamePrefix: 'entradas_inventario',
        sheetName: 'Entradas',
      ),
      bulkActions: [
        AdminBulkAction<InventoryEntryEntity>(
          label: 'Copiar Códigos',
          icon: Icons.copy_rounded,
          onPressed: (selectedList) {
            final codes = selectedList
                .map((e) => InventoryEntryFormatters.formatShortId(e.id))
                .join(', ');
            _copyToClipboard(
              context,
              codes,
              '${selectedList.length} códigos de entrada',
            );
          },
        ),
        AdminBulkAction<InventoryEntryEntity>(
          label: 'Copiar Resumen de Entradas',
          icon: Icons.summarize_rounded,
          customColor: AppColors.teal,
          onPressed: (selectedList) {
            final total = selectedList.fold(
              0.0,
              (sum, e) => sum + e.totalAmount,
            );
            final summary = selectedList
                .map(
                  (e) =>
                      '- ${InventoryEntryFormatters.formatShortId(e.id)} | ${e.supplierName ?? "Sin prov."} | ${e.documentType}: ${e.documentNumber ?? "-"} | S/ ${e.totalAmount.toStringAsFixed(2)}',
                )
                .join('\n');
            final fullText =
                'RESUMEN ENTRADAS DE INVENTARIO (${selectedList.length})\n$summary\nTotal acumulado: S/ ${total.toStringAsFixed(2)}';
            _copyToClipboard(context, fullText, 'Resumen de entradas');
          },
        ),
      ],
      columns: [
        AdminTableColumn<InventoryEntryEntity>(
          id: 'voucher',
          label: 'COMPROBANTE',
          fixedWidth: 125,
          isSortable: true,
          tooltip: 'Código interno y número de comprobante',
          exportValue: (entry) {
            final shortId = InventoryEntryFormatters.formatShortId(entry.id);
            final doc =
                (entry.documentNumber != null &&
                        entry.documentNumber!.isNotEmpty)
                    ? '${entry.documentType}: ${entry.documentNumber}'
                    : entry.documentType;
            return doc.isNotEmpty && doc.toUpperCase() != 'NINGUNO'
                ? '$shortId ($doc)'
                : shortId;
          },
          cellBuilder: (context, entry) {
            final shortId = InventoryEntryFormatters.formatShortId(entry.id);
            final docInfo =
                (entry.documentNumber != null &&
                        entry.documentNumber!.isNotEmpty)
                    ? '${entry.documentType}: ${entry.documentNumber}'
                    : entry.documentType;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap:
                      () => _copyToClipboard(
                        context,
                        shortId.replaceFirst('#', ''),
                        'Código de entrada',
                      ),
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      shortId,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
                if (docInfo.isNotEmpty &&
                    docInfo.toUpperCase() != 'NINGUNO') ...[
                  const SizedBox(height: 2),
                  Text(
                    docInfo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'date',
          label: 'FECHA / HORA',
          fixedWidth: 135,
          isSortable: true,
          tooltip: 'Fecha de recepción en almacén',
          exportValue:
              (entry) =>
                  entry.createdAt != null
                      ? InventoryEntryFormatters.formatLocalDateTime(
                        entry.createdAt,
                      )
                      : InventoryEntryFormatters.formatDate(entry.documentDate),
          cellBuilder: (context, entry) {
            final formattedDate =
                entry.createdAt != null
                    ? InventoryEntryFormatters.formatLocalDateTime(
                      entry.createdAt,
                    )
                    : InventoryEntryFormatters.formatDate(entry.documentDate);
            return Text(
              formattedDate,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'supplier',
          label: 'PROVEEDOR',
          flex: 3,
          isSortable: true,
          tooltip: 'Proveedor que despachó la mercadería',
          exportValue: (entry) => entry.supplierName ?? 'Sin proveedor',
          cellBuilder: (context, entry) {
            return Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.local_shipping_outlined,
                      size: 15,
                      color: AppColors.tealDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.supplierName ?? 'Sin proveedor',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'warehouse',
          label: 'ALMACÉN',
          flex: 2,
          isSortable: true,
          tooltip: 'Almacén donde ingresó el stock',
          exportValue: (entry) => entry.warehouseName ?? 'Almacén general',
          cellBuilder: (context, entry) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.storefront_rounded,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    entry.warehouseName ?? 'Almacén general',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'purchaseOrder',
          label: 'ORDEN COMPRA',
          fixedWidth: 120,
          isSortable: false,
          tooltip: 'Orden de compra vinculada',
          exportValue:
              (entry) =>
                  (entry.purchaseOrderId != null &&
                          entry.purchaseOrderId!.isNotEmpty)
                      ? InventoryEntryFormatters.formatShortId(
                        entry.purchaseOrderId!,
                      )
                      : '-',
          cellBuilder: (context, entry) {
            if (entry.purchaseOrderId != null &&
                entry.purchaseOrderId!.isNotEmpty) {
              final poShort = InventoryEntryFormatters.formatShortId(
                entry.purchaseOrderId!,
              );
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE9D5FF)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.link_rounded,
                      size: 12,
                      color: Color(0xFF7E22CE),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        poShort,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF7E22CE),
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const Text(
              '—',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'payment',
          label: 'PAGO',
          fixedWidth: 112,
          isSortable: false,
          tooltip: 'Condición de pago o origen de la entrada',
          exportValue: (entry) => entry.paymentMode,
          cellBuilder: (context, entry) {
            return Align(
              alignment: Alignment.centerLeft,
              child: InventoryEntryPaymentBadge(paymentMode: entry.paymentMode),
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'total',
          label: 'TOTAL',
          fixedWidth: 115,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Valor total monetario de la entrada',
          exportValue: (entry) => entry.totalAmount.toStringAsFixed(2),
          cellBuilder: (context, entry) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RichText(
                  textAlign: TextAlign.end,
                  text: TextSpan(
                    children: [
                      const TextSpan(
                        text: 'S/ ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                          fontFamily: 'Inter',
                        ),
                      ),
                      TextSpan(
                        text: entry.totalAmount.toStringAsFixed(2),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          fontFamily: 'Inter',
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.itemCount} prod. (${InventoryEntryFormatters.formatQuantity(entry.totalQuantity)} uds.)',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            );
          },
        ),
        AdminTableColumn<InventoryEntryEntity>(
          id: 'actions',
          label: 'ACCIONES',
          fixedWidth: 100,
          alignment: Alignment.centerRight,
          isSortable: false,
          cellBuilder: (context, entry) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: Color(0xFF64748B),
                  ),
                  tooltip: 'Ver detalle',
                  hoverColor: const Color(0xFFF1F5F9),
                  onPressed: () => widget.onSelectEntry(entry),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Color(0xFF94A3B8),
                  ),
                  tooltip: 'Abrir entrada',
                  onPressed: () => widget.onSelectEntry(entry),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
