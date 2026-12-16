import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_order_formatters.dart';

class PurchaseOrdersTableView extends StatefulWidget {
  final List<PurchaseOrderModel> orders;
  final PurchaseOrderModel? selectedOrder;
  final ValueChanged<PurchaseOrderModel> onSelectOrder;
  final VoidCallback? onRefresh;
  final AdminTablePaginationConfig? paginationConfig;
  final String? sortColumnId;
  final bool isSortAscending;
  final void Function(String columnId, bool isAscending)? onSort;

  const PurchaseOrdersTableView({
    super.key,
    required this.orders,
    required this.selectedOrder,
    required this.onSelectOrder,
    this.onRefresh,
    this.paginationConfig,
    this.sortColumnId,
    this.isSortAscending = false,
    this.onSort,
  });

  @override
  State<PurchaseOrdersTableView> createState() =>
      _PurchaseOrdersTableViewState();
}

class _PurchaseOrdersTableViewState extends State<PurchaseOrdersTableView> {
  final Set<Object> _selectedIds = {};

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.show(
      context,
      message: '$label copiado al portapapeles',
      type: SnackbarType.success,
    );
  }

  Widget _buildStatusBadge(String status) {
    final Color bg;
    final Color border;
    final Color text;
    final String label;
    final IconData icon;

    switch (status.toUpperCase()) {
      case 'RECEIVED':
        bg = const Color(0xFFECFDF5);
        border = const Color(0xFFA7F3D0);
        text = const Color(0xFF047857);
        label = 'Recibido';
        icon = Icons.task_alt_rounded;
      case 'SENT':
        bg = const Color(0xFFEFF6FF);
        border = const Color(0xFFBFDBFE);
        text = const Color(0xFF1D4ED8);
        label = 'Enviado';
        icon = Icons.local_shipping_rounded;
      case 'PARTIAL':
        bg = const Color(0xFFFEF3C7);
        border = const Color(0xFFFDE68A);
        text = const Color(0xFFB45309);
        label = 'Parcial';
        icon = Icons.pie_chart_outline_rounded;
      case 'PENDING':
        bg = const Color(0xFFFFFBEB);
        border = const Color(0xFFFDE68A);
        text = const Color(0xFFD97706);
        label = 'Pendiente';
        icon = Icons.schedule_rounded;
      case 'CANCELLED':
        bg = const Color(0xFFFFF1F2);
        border = const Color(0xFFFECDD3);
        text = const Color(0xFFBE123C);
        label = 'Cancelado';
        icon = Icons.cancel_rounded;
      default:
        bg = const Color(0xFFF1F5F9);
        border = const Color(0xFFCBD5E1);
        text = const Color(0xFF475569);
        label = status;
        icon = Icons.info_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: text),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBadge(PurchaseOrderModel po) {
    final isCancelled = po.status == 'CANCELLED';
    if (isCancelled) {
      return Text(
        'Anulado',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted.withValues(alpha: 0.8),
        ),
      );
    }

    final isCredit =
        po.paymentMethod.toUpperCase().contains('CREDIT') ||
        po.paymentMethod.toUpperCase().contains('CRÉDIT');
    final debt = (po.totalAmount - po.amountPaid).clamp(0.0, double.infinity);
    final isPaid =
        po.paymentStatus.toUpperCase() == 'PAID' ||
        (!isCredit && po.status == 'RECEIVED') ||
        (po.amountPaid >= po.totalAmount && po.totalAmount > 0);

    Widget badgeWidget;

    if (isPaid) {
      badgeWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFA7F3D0), width: 1),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 11,
              color: Color(0xFF047857),
            ),
            SizedBox(width: 4),
            Text(
              'Pagado',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF047857),
              ),
            ),
          ],
        ),
      );
    } else if (isCredit && debt > 0) {
      badgeWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: Color(0xFFD97706),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'Por Pagar: S/ ${debt.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD97706),
              ),
            ),
          ],
        ),
      );
    } else if (po.status == 'PENDING') {
      badgeWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
        ),
        child: const Text(
          'Pendiente',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFF475569),
          ),
        ),
      );
    } else {
      badgeWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1),
        ),
        child: Text(
          debt > 0 ? 'Por Pagar: S/ ${debt.toStringAsFixed(2)}' : 'Pendiente',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Color(0xFFD97706),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        badgeWidget,
        if (po.paymentMethod.isNotEmpty &&
            po.paymentMethod != 'POR ACORDAR') ...[
          const SizedBox(height: 2),
          Text(
            po.paymentMethod,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminProTable<PurchaseOrderModel>(
      items: widget.orders,
      itemId: (po) => po.id,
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
      onRowTap: widget.onSelectOrder,
      minTableWidth: 920.0,
      margin: EdgeInsets.zero,
      exportConfig: const AdminTableExportConfig<PurchaseOrderModel>(
        title: 'Órdenes de Compra',
        fileNamePrefix: 'ordenes_compra',
        sheetName: 'Órdenes Compra',
      ),
      bulkActions: [
        AdminBulkAction<PurchaseOrderModel>(
          label: 'Copiar IDs',
          icon: Icons.copy_rounded,
          onPressed: (selectedList) {
            final ids = selectedList
                .map((po) => PurchaseOrderFormatters.formatShortId(po.id))
                .join(', ');
            _copyToClipboard(context, ids, '${selectedList.length} IDs');
          },
        ),
        AdminBulkAction<PurchaseOrderModel>(
          label: 'Copiar Resumen de Compras',
          icon: Icons.summarize_rounded,
          customColor: AppColors.teal,
          onPressed: (selectedList) {
            final total = selectedList.fold(
              0.0,
              (sum, po) => sum + po.totalAmount,
            );
            final summary = selectedList
                .map(
                  (po) =>
                      '- ${PurchaseOrderFormatters.formatShortId(po.id)} | ${po.supplierName} | S/ ${po.totalAmount.toStringAsFixed(2)} [${po.status}]',
                )
                .join('\n');
            final fullText =
                'RESUMEN DE ÓRDENES DE COMPRA (${selectedList.length})\n$summary\nTotal acumulado: S/ ${total.toStringAsFixed(2)}';
            _copyToClipboard(context, fullText, 'Resumen de compras');
          },
        ),
      ],
      columns: [
        AdminTableColumn<PurchaseOrderModel>(
          id: 'id',
          label: 'ID ORDEN',
          fixedWidth: 105,
          isSortable: false,
          tooltip: 'Identificador de la orden de compra',
          exportValue: (po) => PurchaseOrderFormatters.formatShortId(po.id),
          cellBuilder: (context, po) {
            final shortId = PurchaseOrderFormatters.formatShortId(po.id);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap:
                      () => _copyToClipboard(
                        context,
                        shortId.replaceFirst('#', ''),
                        'ID',
                      ),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      shortId,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'created_at',
          label: 'FECHA / HORA',
          fixedWidth: 135,
          isSortable: true,
          tooltip: 'Fecha de emisión',
          exportValue:
              (po) => PurchaseOrderFormatters.formatTableDateTime(po.createdAt),
          cellBuilder: (context, po) {
            return Text(
              PurchaseOrderFormatters.formatTableDateTime(po.createdAt),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
            );
          },
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'supplier',
          label: 'PROVEEDOR',
          flex: 2,
          isSortable: true,
          tooltip: 'Proveedor y comprobante asociado',
          exportValue: (po) {
            final name =
                po.supplierName.isNotEmpty ? po.supplierName : 'Sin Proveedor';
            final hasDoc =
                po.documentType.isNotEmpty &&
                po.documentType.toUpperCase() != 'NINGUNO' &&
                po.documentType.toUpperCase() != 'SIN DOCUMENTO';
            if (hasDoc) {
              return '$name (${po.documentType} ${po.documentNumber ?? ""})'
                  .trim();
            }
            return name;
          },
          cellBuilder: (context, po) {
            final hasDocument =
                po.documentType.isNotEmpty &&
                po.documentType.toUpperCase() != 'NINGUNO' &&
                po.documentType.toUpperCase() != 'SIN DOCUMENTO';
            final docSubtitle =
                hasDocument
                    ? '${po.documentType} ${po.documentNumber ?? ""}'.trim()
                    : (po.warehouseName ?? 'Almacén Principal');

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  po.supplierName.isNotEmpty
                      ? po.supplierName
                      : 'Sin Proveedor',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  docSubtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );
          },
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'status',
          label: 'ESTADO',
          flex: 2,
          isSortable: true,
          tooltip: 'Estado logístico de la orden',
          exportValue: (po) => po.status,
          cellBuilder: (context, po) {
            return Align(
              alignment: Alignment.centerLeft,
              child: _buildStatusBadge(po.status),
            );
          },
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'payment',
          label: 'PAGO / ESTADO',
          flex: 2,
          isSortable: false,
          tooltip: 'Estado financiero de la compra',
          exportValue:
              (po) =>
                  '${po.paymentMethod} (${po.paymentStatus}, Pagado: ${po.amountPaid.toStringAsFixed(2)})',
          cellBuilder: (context, po) => _buildPaymentBadge(po),
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'total',
          label: 'TOTAL',
          fixedWidth: 115,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Monto total de la compra',
          exportValue: (po) => po.totalAmount.toStringAsFixed(2),
          cellBuilder: (context, po) {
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
                    text: po.totalAmount.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                      fontFamily: 'Inter',
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        AdminTableColumn<PurchaseOrderModel>(
          id: 'actions',
          label: 'ACCIONES',
          fixedWidth: 110,
          alignment: Alignment.centerRight,
          isSortable: false,
          cellBuilder: (context, po) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.receipt_long_rounded,
                    size: 19,
                    color: Color(0xFF64748B),
                  ),
                  tooltip: 'Ver detalle',
                  hoverColor: const Color(0xFFF1F5F9),
                  onPressed: () => widget.onSelectOrder(po),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    size: 21,
                    color: Color(0xFF94A3B8),
                  ),
                  tooltip: 'Abrir orden',
                  onPressed: () => widget.onSelectOrder(po),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
