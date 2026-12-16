import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_formatters.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_reason_badge.dart';

class InventoryExitsTableView extends StatefulWidget {
  final List<InventoryExitEntity> exits;
  final InventoryExitEntity? selectedExit;
  final ValueChanged<InventoryExitEntity> onSelectExit;
  final VoidCallback? onRefresh;
  final AdminTablePaginationConfig? paginationConfig;
  final String? sortColumnId;
  final bool isSortAscending;
  final void Function(String columnId, bool isAscending)? onSort;

  const InventoryExitsTableView({
    super.key,
    required this.exits,
    required this.selectedExit,
    required this.onSelectExit,
    this.onRefresh,
    this.paginationConfig,
    this.sortColumnId,
    this.isSortAscending = false,
    this.onSort,
  });

  @override
  State<InventoryExitsTableView> createState() =>
      _InventoryExitsTableViewState();
}

class _InventoryExitsTableViewState extends State<InventoryExitsTableView> {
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
    return AdminProTable<InventoryExitEntity>(
      items: widget.exits,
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
      onRowTap: widget.onSelectExit,
      minTableWidth: 960.0,
      margin: EdgeInsets.zero,
      exportConfig: const AdminTableExportConfig<InventoryExitEntity>(
        title: 'Salidas de Inventario',
        fileNamePrefix: 'salidas_inventario',
        sheetName: 'Salidas',
      ),
      bulkActions: [
        AdminBulkAction<InventoryExitEntity>(
          label: 'Copiar Códigos',
          icon: Icons.copy_rounded,
          onPressed: (selectedList) {
            final codes = selectedList
                .map((e) => InventoryExitFormatters.formatShortId(e.id))
                .join(', ');
            _copyToClipboard(
              context,
              codes,
              '${selectedList.length} códigos de salida',
            );
          },
        ),
        AdminBulkAction<InventoryExitEntity>(
          label: 'Copiar Resumen de Salidas',
          icon: Icons.summarize_rounded,
          customColor: AppColors.teal,
          onPressed: (selectedList) {
            final total = selectedList.fold(0.0, (sum, e) => sum + e.totalCost);
            final summary = selectedList
                .map(
                  (e) =>
                      '- ${InventoryExitFormatters.formatShortId(e.id)} | Motivo: ${e.reason ?? "Ajuste"} | S/ ${e.totalCost.toStringAsFixed(2)}',
                )
                .join('\n');
            final fullText =
                'RESUMEN SALIDAS DE INVENTARIO (${selectedList.length})\n$summary\nCosto total: S/ ${total.toStringAsFixed(2)}';
            _copyToClipboard(context, fullText, 'Resumen de salidas');
          },
        ),
      ],
      columns: [
        AdminTableColumn<InventoryExitEntity>(
          id: 'id',
          label: 'CÓDIGO',
          fixedWidth: 105,
          isSortable: false,
          tooltip: 'Identificador interno de la salida',
          exportValue: (exit) => InventoryExitFormatters.formatShortId(exit.id),
          cellBuilder: (context, exit) {
            final shortId = InventoryExitFormatters.formatShortId(exit.id);

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap:
                      () => _copyToClipboard(
                        context,
                        exit.id,
                        'Código de salida',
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
              ],
            );
          },
        ),
        AdminTableColumn<InventoryExitEntity>(
          id: 'created_at',
          label: 'FECHA / HORA',
          fixedWidth: 135,
          isSortable: true,
          tooltip: 'Fecha de despacho o registro',
          exportValue:
              (exit) =>
                  InventoryExitFormatters.formatLocalDateTime(exit.createdAt),
          cellBuilder: (context, exit) {
            return Text(
              InventoryExitFormatters.formatLocalDateTime(exit.createdAt),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF475569),
                fontWeight: FontWeight.w500,
              ),
            );
          },
        ),
        AdminTableColumn<InventoryExitEntity>(
          id: 'reason',
          label: 'MOTIVO',
          fixedWidth: 165,
          isSortable: true,
          tooltip: 'Causa o destino de la salida',
          exportValue: (exit) => exit.reason ?? 'Ajuste',
          cellBuilder: (context, exit) {
            return Align(
              alignment: Alignment.centerLeft,
              child: InventoryExitReasonBadge(reason: exit.reason),
            );
          },
        ),
        AdminTableColumn<InventoryExitEntity>(
          id: 'warehouse',
          label: 'ALMACÉN ORIGEN',
          flex: 3,
          isSortable: true,
          tooltip: 'Almacén de donde se descontó el stock',
          exportValue: (exit) => exit.warehouseName ?? 'Almacén general',
          cellBuilder: (context, exit) {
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
                    exit.warehouseName ?? 'Almacén general',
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
        AdminTableColumn<InventoryExitEntity>(
          id: 'items',
          label: 'PRODUCTOS',
          fixedWidth: 120,
          isSortable: false,
          tooltip: 'Cantidad de líneas y unidades descontadas',
          exportValue: (exit) {
            final unitsLabel =
                exit.totalUnits > 0
                    ? ' (${InventoryExitFormatters.formatQuantity(exit.totalUnits)} uds.)'
                    : '';
            return '${exit.itemCount} prod.$unitsLabel';
          },
          cellBuilder: (context, exit) {
            final unitsLabel =
                exit.totalUnits > 0
                    ? ' (${InventoryExitFormatters.formatQuantity(exit.totalUnits)} uds.)'
                    : '';
            return Text(
              '${exit.itemCount} prod.$unitsLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            );
          },
        ),
        AdminTableColumn<InventoryExitEntity>(
          id: 'total',
          label: 'COSTO TOTAL',
          fixedWidth: 115,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Valorización del stock retirado',
          exportValue: (exit) => exit.totalCost.toStringAsFixed(2),
          cellBuilder: (context, exit) {
            return RichText(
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
                    text: exit.totalCost.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFBE123C),
                      fontFamily: 'Inter',
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        AdminTableColumn<InventoryExitEntity>(
          id: 'actions',
          label: 'ACCIONES',
          fixedWidth: 100,
          alignment: Alignment.centerRight,
          isSortable: false,
          cellBuilder: (context, exit) {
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
                  onPressed: () => widget.onSelectExit(exit),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Color(0xFF94A3B8),
                  ),
                  tooltip: 'Abrir salida',
                  onPressed: () => widget.onSelectExit(exit),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
