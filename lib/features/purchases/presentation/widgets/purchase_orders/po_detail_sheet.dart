import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_confirm_dialog.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/get_financial_accounts_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/register_order_payment_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/update_order_payment_method_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/po_detail_header_bar.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/po_detail_items_list.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/po_detail_sticky_footer.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/po_detail_supplier_card.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/purchase_order_whatsapp_helper.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/dialogs/order_payment_dialog.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/dialogs/po_edit_payment_method_dialog.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_order_export_sheet.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_order_formatters.dart';

export 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/components/po_detail_sticky_footer.dart';
export 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/dialogs/order_payment_dialog.dart';

class PODetailSheet extends StatefulWidget {
  final PurchaseOrderModel po;
  final List<PurchaseOrderItemEntity>? initialItems;
  final Future<List<PurchaseOrderItemEntity>> Function() loadItems;
  final Future<Either<Failure, List<PurchaseOrderItemEntity>>> Function()?
  loadItemsResult;
  final VoidCallback onReceive;
  final Future<bool> Function(String) onUpdateStatus;
  final VoidCallback? onPaymentSuccess;
  final VoidCallback? onEditOrder;
  final bool isDialog;

  const PODetailSheet({
    super.key,
    required this.po,
    this.initialItems,
    required this.loadItems,
    this.loadItemsResult,
    required this.onReceive,
    required this.onUpdateStatus,
    this.onPaymentSuccess,
    this.onEditOrder,
    this.isDialog = false,
  });

  @override
  State<PODetailSheet> createState() => _PODetailSheetState();
}

class _PODetailSheetState extends State<PODetailSheet> {
  List<PurchaseOrderItemEntity>? _items;
  late bool _isLoadingItems = widget.initialItems == null;
  String? _itemsErrorMessage;
  bool _isProcessingAction = false;

  late String _paymentMethod = widget.po.paymentMethod;
  late String _status = widget.po.status;
  late double _amountPaid = widget.po.amountPaid;

  double get _pending => widget.po.totalAmount - _amountPaid;
  bool get _canEditPaymentMethod =>
      (_status == 'SENT' || _status == 'PENDING') && _amountPaid == 0;

  @override
  void initState() {
    super.initState();
    _items = widget.initialItems;
    _fetchItems();
  }

  @override
  void didUpdateWidget(covariant PODetailSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.po.id != widget.po.id) {
      _paymentMethod = widget.po.paymentMethod;
      _status = widget.po.status;
      _amountPaid = widget.po.amountPaid;
      _items = widget.initialItems;
      _itemsErrorMessage = null;
      _isLoadingItems = widget.initialItems == null;
      _fetchItems();
    } else {
      if (oldWidget.po.status != widget.po.status) {
        _status = widget.po.status;
      }
      if (oldWidget.po.paymentMethod != widget.po.paymentMethod) {
        _paymentMethod = widget.po.paymentMethod;
      }
      if (oldWidget.po.amountPaid != widget.po.amountPaid) {
        _amountPaid = widget.po.amountPaid;
      }
    }
  }

  Future<void> _fetchItems() async {
    if (_items == null) {
      setState(() {
        _isLoadingItems = true;
        _itemsErrorMessage = null;
      });
    } else {
      setState(() => _itemsErrorMessage = null);
    }

    try {
      if (widget.loadItemsResult != null) {
        final res = await widget.loadItemsResult!();
        if (!mounted) return;
        res.fold(
          (failure) {
            setState(() {
              _isLoadingItems = false;
              _itemsErrorMessage = failure.message;
            });
          },
          (items) {
            setState(() {
              _items = items;
              _isLoadingItems = false;
              _itemsErrorMessage = null;
            });
          },
        );
        return;
      }

      final items = await widget.loadItems();
      if (mounted) {
        setState(() {
          _items = items;
          _isLoadingItems = false;
          _itemsErrorMessage = null;
        });
      }
    } catch (e, st) {
      LoggerService.e(
        'Error al cargar detalles de la orden ${widget.po.id}',
        tag: 'PO_DETAIL_SHEET',
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        setState(() {
          _isLoadingItems = false;
          _itemsErrorMessage = 'Error al cargar los productos de la orden.';
        });
      }
    }
  }

  void _openExportSheet() {
    final paymentStatus =
        _amountPaid >= widget.po.totalAmount
            ? 'PAID'
            : (_amountPaid > 0 ? 'PARTIAL' : 'UNPAID');

    final currentPo = PurchaseOrderModel(
      id: widget.po.id,
      createdAt: widget.po.createdAt,
      supplierId: widget.po.supplierId,
      supplierName: widget.po.supplierName,
      warehouseId: widget.po.warehouseId,
      warehouseName: widget.po.warehouseName,
      status: _status,
      totalAmount: widget.po.totalAmount,
      paymentMethod: _paymentMethod,
      paymentStatus: paymentStatus,
      amountPaid: _amountPaid,
      dueDate: widget.po.dueDate,
      discountAmount: widget.po.discountAmount,
      taxAmount: widget.po.taxAmount,
      documentType: widget.po.documentType,
      documentNumber: widget.po.documentNumber,
      notes: widget.po.notes,
      itemCount: widget.po.itemCount,
      currencyCode: widget.po.currencyCode,
      exchangeRate: widget.po.exchangeRate,
      totalAmountBase: widget.po.totalAmountBase,
      subtotalAmountBase: widget.po.subtotalAmountBase,
      taxAmountBase: widget.po.taxAmountBase,
    );

    PurchaseOrderExportSheet.show(
      context,
      po: currentPo,
      initialItems: _items,
      loadItems: widget.loadItems,
    );
  }

  Future<void> _handleUpdateStatus(String newStatus) async {
    if (_isProcessingAction) return;

    setState(() => _isProcessingAction = true);
    try {
      final ok = await widget.onUpdateStatus(newStatus);
      if (mounted && ok) {
        setState(() => _status = newStatus);
        if (newStatus == 'CANCELLED') {
          widget.onPaymentSuccess?.call();
        }
        AppSnackbar.show(
          context,
          message: 'Estado actualizado correctamente.',
          type: SnackbarType.success,
        );
        if (!widget.isDialog) {
          Navigator.pop(context, true);
        }
      }
    } catch (e, st) {
      LoggerService.e(
        'Error al actualizar estado a $newStatus para orden ${widget.po.id}',
        tag: 'PO_DETAIL_SHEET',
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al actualizar: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _confirmMarkSent() async {
    AppFeedbackService.lightImpact();
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Marcar como Enviada',
      message:
          '¿Estás seguro de que deseas marcar esta orden de compra como enviada al proveedor?',
      confirmText: 'Sí, marcar',
      cancelText: 'Cancelar',
      confirmColor: AppColors.primary,
    );
    if (confirmed == true && mounted) {
      await _handleUpdateStatus('SENT');
    }
  }

  Future<void> _confirmCancelOrder() async {
    AppFeedbackService.heavyImpact();
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Anular Orden',
      message:
          '¿Estás seguro de que deseas anular esta orden de compra? Esta acción no se puede deshacer.',
      confirmText: 'Sí, anular',
      cancelText: 'Cancelar',
      confirmColor: AppColors.danger,
    );
    if (confirmed == true && mounted) {
      await _handleUpdateStatus('CANCELLED');
    }
  }

  Future<void> _showPaymentDialog() async {
    if (_isProcessingAction) return;
    setState(() => _isProcessingAction = true);
    List<SupplierFinancialAccountOption> accounts = [];
    String? accountsError;
    try {
      final accountsRes = await sl<GetFinancialAccountsUseCase>().call();
      accountsRes.fold((failure) {
        LoggerService.e(
          'Error al cargar cuentas: ${failure.message}',
          tag: 'PO_DETAIL_SHEET',
        );
        accountsError = failure.message;
      }, (list) => accounts = list);
    } finally {
      if (mounted) {
        setState(() => _isProcessingAction = false);
      }
    }

    if (!mounted) return;
    if (accountsError != null) {
      AppSnackbar.show(
        context,
        message: accountsError!,
        type: SnackbarType.error,
      );
      return;
    }
    if (accounts.isEmpty) {
      AppSnackbar.show(
        context,
        message: 'No hay cuentas financieras activas disponibles.',
        type: SnackbarType.warning,
      );
      return;
    }

    final result = await OrderPaymentDialog.show(
      context,
      supplierName: widget.po.supplierName,
      pending: _pending,
      accounts: accounts,
    );

    if (result != null && mounted) {
      final supplierId = widget.po.supplierId;
      if (supplierId == null) {
        AppSnackbar.show(
          context,
          message: 'Error: La orden no tiene un proveedor asociado.',
          type: SnackbarType.error,
        );
        return;
      }

      context.read<PurchaseOrdersCubit>().registerOrderPayment(
        RegisterOrderPaymentParams(
          orderId: widget.po.id,
          supplierId: supplierId,
          amount: result.amount,
          accountId: result.accountId,
          shiftId: result.shiftId,
        ),
      );
    }
  }

  Future<void> _showEditPaymentMethodDialog() async {
    final newMethod = await POEditPaymentMethodDialog.show(
      context,
      currentMethod: _paymentMethod,
    );

    if (newMethod != null && newMethod != _paymentMethod && mounted) {
      final supplierId = widget.po.supplierId;
      if (supplierId == null) {
        AppSnackbar.show(
          context,
          message: 'Error: La orden no tiene un proveedor asociado.',
          type: SnackbarType.error,
        );
        return;
      }

      context.read<PurchaseOrdersCubit>().updateOrderPaymentMethod(
        UpdateOrderPaymentMethodParams(
          orderId: widget.po.id,
          supplierId: supplierId,
          newMethod: newMethod,
          oldMethod: _paymentMethod,
          orderAmount: widget.po.totalAmount,
        ),
      );
    }
  }

  Future<void> _sendWhatsAppMessage() async {
    final launched = await PurchaseOrderWhatsAppHelper.shareOrder(
      context: context,
      po: widget.po,
      items: _items,
    );

    if (launched && _status == 'PENDING' && mounted) {
      final changeStatus = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('¿Actualizar a ENVIADO?'),
              content: const Text(
                'Has compartido la orden de compra por WhatsApp. ¿Deseas actualizar el estado de la orden a "Enviado"?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Mantener Pendiente'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Sí, cambiar a Enviado'),
                ),
              ],
            ),
      );

      if (changeStatus == true && mounted) {
        await _handleUpdateStatus('SENT');
      }
    }
  }

  Future<void> _handleEditOrder() async {
    if (widget.onEditOrder != null) {
      widget.onEditOrder!();
      return;
    }
    final router = GoRouter.of(context);
    final ordersCubit = context.read<PurchaseOrdersCubit>();
    final onUpdated = widget.onPaymentSuccess;

    if (!widget.isDialog && context.canPop()) {
      Navigator.pop(context);
    }
    final edited = await router.push<bool>(
      '/purchase-orders/form?editOrderId=${widget.po.id}',
    );
    if (edited == true) {
      onUpdated?.call();
      await ordersCubit.markDirtyAndReload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortCode = PurchaseOrderFormatters.formatShortId(widget.po.id);

    return BlocListener<PurchaseOrdersCubit, PurchaseOrdersState>(
      listener: (context, state) {
        if (state is PurchaseOrderActionLoading) {
          setState(() => _isProcessingAction = true);
        } else if (state is PurchaseOrderActionSuccess) {
          setState(() {
            _isProcessingAction = false;
            if (state.orderId == widget.po.id) {
              if (state.newAmountPaid != null) {
                _amountPaid = (_amountPaid + state.newAmountPaid!).clamp(
                  0.0,
                  widget.po.totalAmount,
                );
                if (_status == 'PENDING') {
                  _status = 'SENT';
                }
              }
              if (state.newPaymentMethod != null) {
                _paymentMethod = state.newPaymentMethod!;
              }
            }
          });
          if (state.orderId == widget.po.id) {
            AppSnackbar.show(
              context,
              message: state.message,
              type: SnackbarType.success,
            );
            widget.onPaymentSuccess?.call();
          }
        } else if (state is PurchaseOrderActionError) {
          setState(() => _isProcessingAction = false);
          AppSnackbar.show(
            context,
            message: state.message,
            type: SnackbarType.error,
          );
        }
      },
      child: Material(
        color: AppColors.surf(context),
        borderRadius:
            widget.isDialog
                ? BorderRadius.zero
                : const BorderRadius.vertical(top: Radius.circular(28)),
        child: SizedBox(
          height:
              widget.isDialog
                  ? double.infinity
                  : MediaQuery.sizeOf(context).height * 0.85,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.isDialog) const AppSheetDragHandle(),
              if (_isProcessingAction)
                const LinearProgressIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.border,
                ),
              PODetailHeaderBar(
                shortCode: shortCode,
                fullId: widget.po.id,
                status: _status,
                isDialog: widget.isDialog,
                isProcessing: _isProcessingAction,
                onExport: _openExportSheet,
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      RepaintBoundary(
                        child: PODetailSupplierCard(
                          supplierName: widget.po.supplierName,
                          documentType: widget.po.documentType,
                          documentNumber: widget.po.documentNumber,
                          paymentMethod: _paymentMethod,
                          canEditPaymentMethod: _canEditPaymentMethod,
                          onEditPaymentMethod: _showEditPaymentMethodDialog,
                          createdAt: widget.po.createdAt,
                          totalAmount: widget.po.totalAmount,
                          amountPaid: _amountPaid,
                          status: _status,
                          pending: _pending,
                          isProcessingAction: _isProcessingAction,
                          onShowPaymentDialog: _showPaymentDialog,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Productos Solicitados',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      PODetailItemsList(
                        items: _items,
                        isLoading: _isLoadingItems,
                        errorMessage: _itemsErrorMessage,
                        onRetry: _fetchItems,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              RepaintBoundary(
                child: PODetailStickyFooter(
                  status: _status,
                  isProcessing: _isProcessingAction,
                  isDialog: widget.isDialog,
                  onReceive: widget.onReceive,
                  onMarkSent: _confirmMarkSent,
                  onSendWhatsApp: _sendWhatsAppMessage,
                  onCancel: _confirmCancelOrder,
                  onEdit:
                      (_status == 'PENDING' && _amountPaid == 0)
                          ? _handleEditOrder
                          : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
