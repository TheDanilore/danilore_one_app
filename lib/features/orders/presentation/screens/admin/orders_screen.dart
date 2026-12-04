import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/admin_page_header.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_cubit.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_state.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_confirm_dialog.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_detail_sheet.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_receipt_export_sheet.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_bento_kpi_bar.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_filter_toolbar.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_keyboard_handler.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_pagination_bar.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_sliver_list.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/payment_method_sheet.dart';

class OrdersScreen extends StatefulWidget {
  final String? customTitle;
  final String? targetOrderId;
  final String? customerIdFilter;
  final bool isEmbedded;
  final VoidCallback? onOpenCashShifts;

  const OrdersScreen({
    super.key,
    this.customTitle,
    this.targetOrderId,
    this.customerIdFilter,
    this.isEmbedded = false,
    this.onOpenCashShifts,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _screenFocusNode = FocusNode();
  final _scrollController = ScrollController();
  Timer? _debounce;
  OrderEntity? _selectedOrder;
  String? _pendingTargetOrderId;
  bool _isFetchingTargetOrder = false;
  bool _isTableView = true;
  bool _isSideSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _pendingTargetOrderId = widget.targetOrderId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _screenFocusNode.requestFocus();
      final cubit = context.read<OrdersCubit>();
      final customerChanged =
          widget.customerIdFilter != null &&
          widget.customerIdFilter!.isNotEmpty &&
          cubit.state.customerIdFilter != widget.customerIdFilter;

      if (cubit.state.orders.isEmpty || customerChanged) {
        cubit.init(customerIdFilter: widget.customerIdFilter);
      } else {
        cubit.loadOrders(background: true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.customerIdFilter != oldWidget.customerIdFilter) {
      final cubit = context.read<OrdersCubit>();
      cubit.setCustomerIdFilter(widget.customerIdFilter);
      cubit.loadOrders(reset: true);
    }

    if (widget.targetOrderId != oldWidget.targetOrderId) {
      if (widget.targetOrderId == null) {
        if (_selectedOrder != null) {
          setState(() => _selectedOrder = null);
        }
        return;
      }
      if (widget.targetOrderId == _selectedOrder?.id) {
        return;
      }
      _pendingTargetOrderId = widget.targetOrderId;
      final cubit = context.read<OrdersCubit>();
      final isWide = MediaQuery.sizeOf(context).width >= 640;
      _resolveTargetOrder(cubit.state.orders, isWide);
    }
  }

  void _selectOrder(OrderEntity? order, {bool updateUrl = true}) {
    setState(() => _selectedOrder = order);

    if (updateUrl && !widget.isEmbedded && mounted) {
      final isWide = MediaQuery.sizeOf(context).width >= 640;
      if (isWide) {
        if (order != null) {
          context.replace('/orders?selectedId=${order.id}');
        } else {
          context.replace('/orders');
        }
      }
    }
  }

  void _resolveTargetOrder(List<OrderEntity> orders, bool isWide) {
    final targetId = _pendingTargetOrderId;
    if (targetId == null) return;

    final foundIndex = orders.indexWhere((o) => o.id == targetId);
    if (foundIndex != -1) {
      _pendingTargetOrderId = null;
      final targetOrder = orders[foundIndex];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showOrderDetails(targetOrder, isWide);
      });
    } else {
      _pendingTargetOrderId = null;
      _fetchAndSelectOrder(targetId, isWide);
    }
  }

  Future<void> _fetchAndSelectOrder(String targetId, bool isWide) async {
    if (_isFetchingTargetOrder) return;
    _isFetchingTargetOrder = true;
    try {
      final res = await context.read<OrdersCubit>().getOrderById(targetId);
      if (!mounted) return;
      res.fold(
        (failure) {
          AppSnackbar.show(
            context,
            message: 'No se pudo encontrar el pedido asociado.',
            type: SnackbarType.error,
          );
        },
        (order) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showOrderDetails(order, isWide);
          });
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error al obtener pedido por ID foráneo: $targetId',
        error: e,
        stackTrace: st,
        tag: 'OrdersScreen',
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al cargar el pedido seleccionado.',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isFetchingTargetOrder = false);
      } else {
        _isFetchingTargetOrder = false;
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _screenFocusNode.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<OrdersCubit>().setSearchQuery(value);
      }
    });
  }

  Future<void> _printOrderTicket(OrderEntity order) async {
    try {
      final cachedItems = context.read<OrdersCubit>().getCachedOrderItems(
        order.id,
      );
      await OrderReceiptExportSheet.show(
        context,
        order: order,
        initialItems: cachedItems,
      );
    } catch (e, st) {
      LoggerService.e(
        'Error al generar ticket para pedido ${order.id}',
        error: e,
        stackTrace: st,
        tag: 'OrdersScreen',
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al generar ticket.',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _updateOrderStatus(OrderEntity order, String newStatus) async {
    final cubit = context.read<OrdersCubit>();
    if (cubit.state.isOrderProcessing(order.id)) return;

    if (newStatus == 'COMPLETED' &&
        (order.paymentMethod == 'POR ACORDAR' ||
            order.paymentMethod.trim().isEmpty)) {
      final selectedMethod = await PaymentMethodSheet.show(context, order);
      if (selectedMethod == null) return;
      order = order.copyWith(paymentMethod: selectedMethod);
    }

    if (!mounted) return;

    final confirm = await OrderConfirmDialog.show(
      context,
      order: order,
      newStatus: newStatus,
    );

    if (confirm != true || !mounted) return;

    try {
      final success = await cubit.updateOrderStatus(order, newStatus);
      if (!mounted) return;
      if (success) {
        AppSnackbar.show(
          context,
          message:
              newStatus == 'COMPLETED'
                  ? 'Pedido completado correctamente'
                  : 'Estado actualizado correctamente',
          type: SnackbarType.success,
        );
      } else {
        final state = cubit.state;
        final errorMsg =
            (state.actionError != null && state.actionError!.isNotEmpty)
                ? state.actionError!
                : state.errorMessage;
        AppSnackbar.show(
          context,
          message:
              errorMsg.isNotEmpty
                  ? errorMsg
                  : 'No se pudo actualizar el estado de la orden.',
          type: SnackbarType.error,
        );
      }
    } catch (e, st) {
      LoggerService.e(
        'Error al actualizar estado del pedido ${order.id}',
        error: e,
        stackTrace: st,
        tag: 'OrdersScreen',
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Ocurrió un error al actualizar el pedido.',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _showOrderDetails(OrderEntity order, bool isWide) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted || _isSideSheetOpen) return;
    _isSideSheetOpen = true;
    _selectOrder(order, updateUrl: true);

    final cubit = context.read<OrdersCubit>();
    final configCubit = context.read<AppConfigCubit>();

    final result = await AdaptiveDetailSheet.show<bool>(
      context,
      desktopWidth: 620,
      enableGlassmorphism: false,
      builder: (dialogCtx) {
        return MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider.value(value: configCubit),
          ],
          child: OrderDetailSheet(
            key: ValueKey(order.id),
            order: order,
            isEmbedded: false,
            onOrderUpdated: (updated) {
              if (mounted) cubit.updateOrderInList(updated);
            },
          ),
        );
      },
    );

    _isSideSheetOpen = false;
    if (mounted) {
      _selectOrder(null, updateUrl: true);
      if (result == true) {
        cubit.loadOrders(background: true, forceRefresh: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoyaltyEnabled = context.select<AppConfigCubit, bool>(
      (c) => c.state.businessInfo?.loyaltyGlobalEnabled ?? false,
    );
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 640;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cubit = context.read<OrdersCubit>();

    final ordersBody = MultiBlocListener(
      listeners: [
        BlocListener<OrdersCubit, OrdersState>(
          listenWhen: (p, c) => p.orders != c.orders,
          listener: (context, state) {
            if (_pendingTargetOrderId != null) {
              _resolveTargetOrder(state.orders, isWide);
            }
          },
        ),
        BlocListener<OrdersCubit, OrdersState>(
          listenWhen:
              (p, c) =>
                  c.errorMessage.isNotEmpty &&
                  p.errorMessage != c.errorMessage &&
                  c.orders.isNotEmpty,
          listener: (context, state) {
            AppSnackbar.show(
              context,
              message: state.errorMessage,
              type: SnackbarType.error,
            );
          },
        ),
      ],
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => cubit.refresh(),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            BlocSelector<OrdersCubit, OrdersState, bool>(
              selector: (s) => s.isBackgroundLoading,
              builder:
                  (context, isBgLoading) =>
                      isBgLoading
                          ? const SliverToBoxAdapter(
                            child: LinearProgressIndicator(
                              color: AppColors.teal,
                              minHeight: 2,
                            ),
                          )
                          : const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),

            SliverToBoxAdapter(
              child: AdminPageHeader(
                title:
                    widget.customTitle ??
                    (widget.isEmbedded
                        ? 'Historial de Ventas POS'
                        : 'Gestión de Pedidos'),
                subtitle:
                    widget.isEmbedded
                        ? 'Consulta comprobantes emitidos, audita productos y reimprime tickets'
                        : 'Gestiona los pedidos de tus clientes, su estado y pagos',
                isDesktop: isWide,
                actions: [
                  if (widget.onOpenCashShifts != null)
                    OutlinedButton.icon(
                      onPressed: widget.onOpenCashShifts,
                      icon: const Icon(Icons.point_of_sale_rounded, size: 16),
                      label: const Text('Turnos de Caja'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.white : AppColors.textPrimary,
                        side: BorderSide(
                          color:
                              isDark ? AppColors.darkBorder : AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: BlocSelector<
                  OrdersCubit,
                  OrdersState,
                  ({int totalRecords, OrdersKpis kpis, bool isLoading})
                >(
                  selector:
                      (s) => (
                        totalRecords: s.totalRecords,
                        kpis: s.kpis,
                        isLoading: s.isLoading,
                      ),
                  builder:
                      (context, kpiData) => OrdersBentoKpiBar(
                        totalRecords: kpiData.totalRecords,
                        totalBilled: kpiData.kpis.totalBilled,
                        pendingCount: kpiData.kpis.pendingCount,
                        pendingDebt: kpiData.kpis.pendingDebt,
                        isWide: isWide,
                        isLoading: kpiData.isLoading,
                      ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: BlocSelector<
                OrdersCubit,
                OrdersState,
                ({
                  bool isLoading,
                  String statusFilter,
                  String paymentStatusFilter,
                  String warehouseFilter,
                  List<String> availableWarehouses,
                  DateTime? startDate,
                  DateTime? endDate,
                })
              >(
                selector:
                    (s) => (
                      isLoading: s.isLoading || s.isBackgroundLoading,
                      statusFilter: s.statusFilter,
                      paymentStatusFilter: s.paymentStatusFilter,
                      warehouseFilter: s.warehouseFilter,
                      availableWarehouses: s.availableWarehouses,
                      startDate: s.startDate,
                      endDate: s.endDate,
                    ),
                builder:
                    (context, f) => OrdersFilterToolbar(
                      isDesktop: width >= 1024,
                      isLoading: f.isLoading,
                      searchController: _searchCtrl,
                      searchFocusNode: _searchFocusNode,
                      onSearchChanged: _onSearchChanged,
                      onClearSearch: () {
                        _searchCtrl.clear();
                        cubit.setSearchQuery('');
                      },
                      statusFilter: f.statusFilter,
                      paymentStatusFilter: f.paymentStatusFilter,
                      warehouseFilter: f.warehouseFilter,
                      availableWarehouses: f.availableWarehouses,
                      startDate: f.startDate,
                      endDate: f.endDate,
                      isTableView: _isTableView,
                      onStatusFilterChanged: cubit.setStatusFilter,
                      onPaymentStatusFilterChanged:
                          cubit.setPaymentStatusFilter,
                      onWarehouseFilterChanged: cubit.setWarehouseFilter,
                      onDateRangeChanged: cubit.setDateRange,
                      onToggleTableView:
                          (val) => setState(() => _isTableView = val),
                      onRefresh: cubit.refresh,
                      onClearFilters: () {
                        cubit.setStatusFilter('ALL');
                        cubit.setPaymentStatusFilter('ALL');
                        cubit.setWarehouseFilter('Todos');
                        cubit.setDateRange(null, null);
                      },
                    ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              sliver: BlocSelector<
                OrdersCubit,
                OrdersState,
                ({
                  List<OrderEntity> orders,
                  bool isLoading,
                  bool isBackgroundLoading,
                  String errorMessage,
                  Set<String> processingOrders,
                  String? generatingPdfOrderId,
                })
              >(
                selector:
                    (s) => (
                      orders: s.orders,
                      isLoading: s.isLoading,
                      isBackgroundLoading: s.isBackgroundLoading,
                      errorMessage: s.errorMessage,
                      processingOrders: s.processingOrders,
                      generatingPdfOrderId: s.generatingPdfOrderId,
                    ),
                builder: (context, listState) {
                  final currentSelected = _resolveSelectedOrder(
                    listState.orders,
                  );
                  final displayOrders =
                      (currentSelected != null &&
                              !listState.orders.any(
                                (o) => o.id == currentSelected.id,
                              ))
                          ? [currentSelected, ...listState.orders]
                          : listState.orders;

                  return OrdersSliverList(
                    isLoading: listState.isLoading,
                    isBackgroundLoading: listState.isBackgroundLoading,
                    errorMessage: listState.errorMessage,
                    processingOrders: listState.processingOrders,
                    generatingPdfOrderId: listState.generatingPdfOrderId,
                    isWide: isWide,
                    isTableView: _isTableView,
                    isLoyaltyEnabled: isLoyaltyEnabled,
                    selectedOrder: currentSelected,
                    displayOrders: displayOrders,
                    onRetry: () => cubit.loadOrders(reset: true),
                    onSelectOrder: (o) => _showOrderDetails(o, isWide),
                    onPrintTicket: _printOrderTicket,
                    onUpdateStatus: _updateOrderStatus,
                  );
                },
              ),
            ),

            BlocSelector<
              OrdersCubit,
              OrdersState,
              ({
                bool isVisible,
                int currentPage,
                int totalPages,
                int totalRecords,
                int pageSize,
              })
            >(
              selector:
                  (s) => (
                    isVisible:
                        !s.isLoading &&
                        s.errorMessage.isEmpty &&
                        s.orders.isNotEmpty,
                    currentPage: s.currentPage,
                    totalPages: s.totalPages,
                    totalRecords: s.totalRecords,
                    pageSize: s.pageSize,
                  ),
              builder:
                  (context, p) => OrdersPaginationBar(
                    isVisible: p.isVisible,
                    currentPage: p.currentPage,
                    totalPages: p.totalPages,
                    totalRecords: p.totalRecords,
                    pageSize: p.pageSize,
                    onPageChanged: cubit.goToPage,
                    onPageSizeChanged: cubit.setPageSize,
                    scrollController: _scrollController,
                  ),
            ),
          ],
        ),
      ),
    );

    return Focus(
      focusNode: _screenFocusNode,
      onKeyEvent:
          (node, event) => OrdersKeyboardHandler.handle(
            event: event,
            searchFocusNode: _searchFocusNode,
            screenFocusNode: _screenFocusNode,
            searchCtrl: _searchCtrl,
            selectedOrder: _selectedOrder,
            orders: cubit.state.orders,
            onClearSelection: () => _selectOrder(null, updateUrl: true),
            onClearSearch: () {
              _searchCtrl.clear();
              cubit.setSearchQuery('');
            },
            onPrintTicket: _printOrderTicket,
            onRefresh: () {
              cubit.refresh();
              AppSnackbar.show(
                context,
                message: 'Actualizando pedidos...',
                type: SnackbarType.info,
              );
            },
            onToggleView: () => setState(() => _isTableView = !_isTableView),
            onSetStatusFilter: cubit.setStatusFilter,
            onSelectOrder: (o) => _selectOrder(o, updateUrl: true),
            onOpenOrderDetails: (o) => _showOrderDetails(o, isWide),
          ),
      autofocus: true,
      child:
          widget.isEmbedded
              ? Material(
                color:
                    isDark ? AppColors.darkBackground : const Color(0xFFF8FAFC),
                child: ordersBody,
              )
              : AdminLayout(
                title: widget.customTitle ?? 'Gestión de Pedidos',
                body: ordersBody,
              ),
    );
  }

  OrderEntity? _resolveSelectedOrder(List<OrderEntity> orders) {
    if (_pendingTargetOrderId != null || _selectedOrder == null) {
      return _selectedOrder;
    }
    final index = orders.indexWhere((o) => o.id == _selectedOrder!.id);
    return index != -1 ? orders[index] : _selectedOrder;
  }
}
