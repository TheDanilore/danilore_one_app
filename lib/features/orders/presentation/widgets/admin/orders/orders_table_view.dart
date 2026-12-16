import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/app_date_formats.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/admin_table_action_pill.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_badges.dart';

class OrdersTableView extends StatefulWidget {
  final List<OrderEntity> orders;
  final OrderEntity? selectedOrder;
  final Function(OrderEntity) onSelectOrder;
  final Function(OrderEntity) onPrintTicket;
  final Future<void> Function(OrderEntity, String) onUpdateStatus;
  final bool isProcessing;
  final AdminTablePaginationConfig? paginationConfig;

  const OrdersTableView({
    super.key,
    required this.orders,
    required this.selectedOrder,
    required this.onSelectOrder,
    required this.onPrintTicket,
    required this.onUpdateStatus,
    this.isProcessing = false,
    this.paginationConfig,
  });

  @override
  State<OrdersTableView> createState() => _OrdersTableViewState();
}

class _OrdersTableViewState extends State<OrdersTableView> {
  final Set<Object> _selectedIds = {};
  String? _sortColumnId;
  bool _isSortAscending = true;

  @override
  void didUpdateWidget(covariant OrdersTableView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.orders, widget.orders) &&
        _selectedIds.isNotEmpty) {
      final visibleIds = widget.orders.map((o) => o.id).toSet();
      _selectedIds.removeWhere((id) => !visibleIds.contains(id));
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.show(
      context,
      message: '$label copiado al portapapeles',
      type: SnackbarType.success,
    );
  }

  List<OrderEntity> _getSortedOrders() {
    if (_sortColumnId == null) return widget.orders;
    final list = List<OrderEntity>.from(widget.orders);
    list.sort((a, b) {
      int cmp = 0;
      switch (_sortColumnId) {
        case 'id':
          cmp = a.id.compareTo(b.id);
          break;
        case 'date':
          final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          cmp = dateA.compareTo(dateB);
          break;
        case 'customer':
          cmp = a.displayCustomerName.toLowerCase().compareTo(
            b.displayCustomerName.toLowerCase(),
          );
          break;
        case 'status':
          cmp = a.status.toLowerCase().compareTo(b.status.toLowerCase());
          break;
        case 'total':
          cmp = a.totalAmount.compareTo(b.totalAmount);
          break;
      }
      return _isSortAscending ? cmp : -cmp;
    });
    return list;
  }

  Widget _buildPaymentCell(OrderEntity order, bool isDark) {
    final payment = OrderPaymentInfo.from(order);
    final method = order.paymentMethod.trim();
    final ref = (order.paymentReference ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (payment != null)
          OrderPaymentBadge(info: payment, dense: true)
        else
          OrderStatusBadge(status: order.status, dense: true),
        if (method.isNotEmpty && method.toUpperCase() != 'POR ACORDAR') ...[
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  method,
                  style: TextStyle(
                    fontSize: 10.5,
                    color:
                        isDark
                            ? AppColors.darkTextMuted
                            : const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (ref.isNotEmpty) ...[
                Text(
                  ' · ',
                  style: TextStyle(
                    fontSize: 10,
                    color:
                        isDark ? AppColors.darkBorder : const Color(0xFF94A3B8),
                  ),
                ),
                Flexible(
                  child: Text(
                    'Op: $ref',
                    style: TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      color:
                          isDark
                              ? AppColors.darkTextPrimary
                              : const Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sortedOrders = _getSortedOrders();
    final currentYear = DateTime.now().year;

    return AdminProTable<OrderEntity>(
      items: sortedOrders,
      itemId: (o) => o.id,
      selectedIds: _selectedIds,
      onSelectionChanged: (newSet) {
        setState(() {
          _selectedIds
            ..clear()
            ..addAll(newSet);
        });
      },
      sortColumnId: _sortColumnId,
      isSortAscending: _isSortAscending,
      onSort: (colId, isAsc) {
        setState(() {
          _sortColumnId = colId;
          _isSortAscending = isAsc;
        });
      },
      paginationConfig: widget.paginationConfig,
      onRowTap: widget.onSelectOrder,
      minTableWidth: 920.0,
      margin: EdgeInsets.zero,
      exportConfig: const AdminTableExportConfig<OrderEntity>(
        title: 'Reporte de Pedidos y Ventas',
        fileNamePrefix: 'pedidos_ventas',
        sheetName: 'Pedidos',
      ),
      bulkActions: [
        AdminBulkAction<OrderEntity>(
          label: 'Imprimir Tickets',
          icon: Icons.receipt_long_rounded,
          customColor: AppColors.teal,
          onPressed: (selectedList) {
            for (final order in selectedList) {
              widget.onPrintTicket(order);
            }
          },
        ),
        AdminBulkAction<OrderEntity>(
          label: 'Copiar IDs',
          icon: Icons.copy_rounded,
          onPressed: (selectedList) {
            final ids = selectedList
                .map((o) => '#${orderShortId(o.id)}')
                .join(', ');
            _copyToClipboard(context, ids, '${selectedList.length} IDs');
          },
        ),
        AdminBulkAction<OrderEntity>(
          label: 'Completar Borradores',
          icon: Icons.check_circle_outline_rounded,
          onPressed: (selectedList) async {
            final drafts =
                selectedList.where((o) => isDraftStatus(o.status)).toList();
            if (drafts.isEmpty) {
              AppSnackbar.show(
                context,
                message:
                    'No hay pedidos en estado Borrador o Pendiente seleccionados',
                type: SnackbarType.info,
              );
              return;
            }
            for (final draft in drafts) {
              if (!mounted) return;
              await widget.onUpdateStatus(draft, 'COMPLETED');
            }
          },
        ),
      ],
      columns: [
        // 1. ID Pedido
        AdminTableColumn<OrderEntity>(
          id: 'id',
          label: 'ID PEDIDO',
          fixedWidth: 135,
          isSortable: true,
          tooltip: 'Identificador del pedido y comprobante',
          exportValue: (o) {
            final shortId = '#${orderShortId(o.id)}';
            final doc = o.documentNumber?.trim() ?? '';
            return doc.isNotEmpty ? '$doc ($shortId)' : shortId;
          },
          cellBuilder: (context, order) {
            final shortId = orderShortId(order.id);
            final hasDoc =
                order.documentNumber != null &&
                order.documentNumber!.trim().isNotEmpty;
            final docTypeUpper = order.documentType.toUpperCase();
            final docAccent =
                docTypeUpper == 'FACTURA'
                    ? const Color(0xFF8B5CF6)
                    : (docTypeUpper == 'BOLETA'
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFF10B981));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AdminTableActionPill(
                  text: '#$shortId',
                  icon: Icons.copy_rounded,
                  tooltip: 'Clic para copiar ID del pedido (#$shortId)',
                  isMonospace: true,
                  accentColor: AppColors.teal,
                  onTap: () => _copyToClipboard(context, shortId, 'ID'),
                ),
                if (hasDoc) ...[
                  const SizedBox(height: 3),
                  AdminTableActionPill(
                    text: order.documentNumber!.trim(),
                    icon: Icons.copy_rounded,
                    tooltip:
                        'Clic para copiar comprobante (${order.documentNumber!.trim()})',
                    isMonospace: true,
                    fontSize: 10.5,
                    iconSize: 11.0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2.5,
                    ),
                    accentColor: docAccent,
                    onTap:
                        () => _copyToClipboard(
                          context,
                          order.documentNumber!.trim(),
                          'Comprobante',
                        ),
                  ),
                ],
              ],
            );
          },
        ),

        // 2. Fecha / Hora
        AdminTableColumn<OrderEntity>(
          id: 'date',
          label: 'FECHA / HORA',
          fixedWidth: 135,
          isSortable: true,
          tooltip: 'Fecha y hora de registro',
          exportValue: (o) {
            final date = o.createdAt ?? DateTime.now();
            return AppDateFormats.formatShortDateTime(
              date,
              currentYear: currentYear,
            );
          },
          cellBuilder: (context, order) {
            final date = order.createdAt ?? DateTime.now();
            return Text(
              AppDateFormats.formatShortDateTime(
                date,
                currentYear: currentYear,
              ),
              style: TextStyle(
                fontSize: 12,
                color:
                    isDark
                        ? AppColors.darkTextSecondary
                        : const Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
            );
          },
        ),

        // 3. Cliente / Destino
        AdminTableColumn<OrderEntity>(
          id: 'customer',
          label: 'CLIENTE / DESTINO',
          flex: 2,
          isSortable: true,
          tooltip: 'Cliente asociado o venta rápida',
          exportValue: (o) {
            final wh =
                (o.warehouseName != null && o.warehouseName!.isNotEmpty)
                    ? o.warehouseName!
                    : 'Tienda Principal';
            return '${o.displayCustomerName} ($wh)';
          },
          cellBuilder: (context, order) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  order.displayCustomerName,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color:
                        isDark
                            ? AppColors.darkTextPrimary
                            : const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  (order.warehouseName != null &&
                          order.warehouseName!.isNotEmpty)
                      ? order.warehouseName!
                      : 'Tienda Principal',
                  style: TextStyle(
                    fontSize: 11.5,
                    color:
                        isDark
                            ? AppColors.darkTextMuted
                            : const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );
          },
        ),

        // 4. Estado
        AdminTableColumn<OrderEntity>(
          id: 'status',
          label: 'ESTADO',
          flex: 2,
          isSortable: true,
          tooltip: 'Estado actual del pedido',
          exportValue: (o) {
            switch (o.status.toUpperCase()) {
              case 'COMPLETED':
                return 'Completado';
              case 'PENDING':
                return 'Borrador / Pend.';
              case 'CANCELLED':
                return 'Anulado';
              default:
                return o.status;
            }
          },
          cellBuilder: (context, order) {
            return Align(
              alignment: Alignment.centerLeft,
              child: OrderStatusBadge(status: order.status),
            );
          },
        ),

        // 5. Pago
        AdminTableColumn<OrderEntity>(
          id: 'payment',
          label: 'PAGO',
          flex: 2,
          isSortable: false,
          tooltip: 'Estado de pago y método',
          exportValue: (o) => '${o.paymentMethod} (${o.paymentStatus})',
          cellBuilder: (context, order) => _buildPaymentCell(order, isDark),
        ),

        // 6. Total
        AdminTableColumn<OrderEntity>(
          id: 'total',
          label: 'TOTAL',
          fixedWidth: 115,
          alignment: Alignment.centerRight,
          isSortable: true,
          tooltip: 'Monto total del pedido',
          exportValue: (o) => o.totalAmount.toStringAsFixed(2),
          cellBuilder: (context, order) {
            return RichText(
              textAlign: TextAlign.end,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '${order.currencySymbol} ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color:
                          isDark
                              ? AppColors.darkTextMuted
                              : const Color(0xFF64748B),
                      fontFamily: 'Inter',
                    ),
                  ),
                  TextSpan(
                    text: order.totalAmount.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color:
                          isDark
                              ? AppColors.darkTextPrimary
                              : const Color(0xFF0F172A),
                      fontFamily: 'Inter',
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        // 7. Acciones Rápidas
        AdminTableColumn<OrderEntity>(
          id: 'actions',
          label: 'ACCIONES',
          fixedWidth: 115,
          alignment: Alignment.centerRight,
          isSortable: false,
          cellBuilder: (context, order) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.receipt_long_rounded,
                    size: 19,
                    color:
                        isDark
                            ? AppColors.darkTextSecondary
                            : const Color(0xFF64748B),
                  ),
                  tooltip: 'Imprimir Ticket',
                  hoverColor:
                      isDark
                          ? AppColors.darkSurfaceElevated
                          : const Color(0xFFF1F5F9),
                  onPressed: () => widget.onPrintTicket(order),
                ),
                if (isDraftStatus(order.status))
                  IconButton(
                    icon: const Icon(
                      Icons.payments_rounded,
                      size: 19,
                      color: AppColors.teal,
                    ),
                    tooltip: 'Completar / Cobrar',
                    onPressed: () => widget.onUpdateStatus(order, 'COMPLETED'),
                  )
                else
                  IconButton(
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      size: 21,
                      color:
                          isDark
                              ? AppColors.darkTextMuted
                              : const Color(0xFF94A3B8),
                    ),
                    tooltip: 'Ver detalle',
                    onPressed: () => widget.onSelectOrder(order),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
