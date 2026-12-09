import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/admin_page_header.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_item_entity.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/utils/purchase_cache_sync_helper.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/po_detail_sheet.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_bento_kpi_bar.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_draft_banner.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_keyboard_handler.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_pagination_bar.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_sliver_list.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/purchase_orders_view_model.dart';

enum _PODetailSheetAction { edit, receive }

class PurchaseOrdersScreen extends StatefulWidget {
  final String? targetOrderId;

  const PurchaseOrdersScreen({super.key, this.targetOrderId});

  @override
  State<PurchaseOrdersScreen> createState() => _PurchaseOrdersScreenState();
}

class _PurchaseOrdersScreenState extends State<PurchaseOrdersScreen> {
  PurchaseOrdersCubit get cubit => context.read<PurchaseOrdersCubit>();

  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _screenFocusNode = FocusNode();
  bool _hasDraft = false;
  bool _isTableView = true;
  Timer? _debounce;
  PurchaseOrderModel? _selectedOrder;
  String? _pendingTargetOrderId;
  bool _isFetchingTargetOrder = false;
  bool _isSideSheetOpen = false;
  bool _isReceivingOrder = false;

  late final ScrollController _listScrollController;
  final ValueNotifier<bool> _fabExtended = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();
    _listScrollController = ScrollController()..addListener(_onListScrolled);
    _pendingTargetOrderId = widget.targetOrderId;
    _checkDraft();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _screenFocusNode.requestFocus();
      cubit.init();
    });
  }

  void _onListScrolled() {
    if (!_listScrollController.hasClients) return;
    final shouldExtend = _listScrollController.offset <= 60;
    if (shouldExtend != _fabExtended.value) {
      _fabExtended.value = shouldExtend;
    }
  }

  @override
  void didUpdateWidget(covariant PurchaseOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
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
      final state = cubit.state;
      if (state is PurchaseOrdersLoaded) {
        final isTablet = MediaQuery.sizeOf(context).width >= 640;
        _resolveTargetOrder(state.orders.cast<PurchaseOrderModel>(), isTablet);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _listScrollController.dispose();
    _fabExtended.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _screenFocusNode.dispose();
    super.dispose();
  }

  void _selectOrder(PurchaseOrderModel? po, {bool updateUrl = true}) {
    setState(() {
      _selectedOrder = po;
    });

    if (updateUrl && mounted) {
      final isTablet = MediaQuery.sizeOf(context).width >= 640;
      if (isTablet) {
        if (po != null) {
          context.replace('/purchase-orders?selectedId=${po.id}');
        } else {
          context.replace('/purchase-orders');
        }
      }
    }
  }

  Future<List<PurchaseOrderItemEntity>> _loadOrderItems(String orderId) async {
    final res = await cubit.fetchOrderItems(orderId);
    return res.fold((_) => <PurchaseOrderItemEntity>[], (r) => r);
  }

  Future<void> _checkDraft() async {
    final has = await cubit.hasDraft();
    if (mounted && has != _hasDraft) {
      setState(() => _hasDraft = has);
    }
  }

  Future<void> _onNewOrder() async {
    final result = await context.push<bool>('/purchase-orders/form');
    if (!mounted) return;
    await _checkDraft();
    if (result == true && mounted) {
      await cubit.markDirtyAndReload();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final viewModel = PurchaseOrdersViewModel(cubit, cubit.state);
    final orders = viewModel.orders.cast<PurchaseOrderModel>();

    return PurchaseOrdersKeyboardHandler.handle(
      event: event,
      searchFocusNode: _searchFocusNode,
      screenFocusNode: _screenFocusNode,
      searchController: _searchCtrl,
      orders: orders,
      selectedOrder: _selectedOrder,
      onNewOrder: _onNewOrder,
      onRefresh: () {
        cubit.refresh();
        AppSnackbar.show(
          context,
          message: 'Actualizando órdenes de compra...',
          type: SnackbarType.info,
        );
      },
      onToggleView: () => setState(() => _isTableView = !_isTableView),
      onClearSelection: () => _selectOrder(null, updateUrl: true),
      onSearchClear: viewModel.setSearchText,
      onStatusFilter: viewModel.setStatusFilter,
      onSelectOrder: (po) => _selectOrder(po, updateUrl: true),
      onOpenOrder: _openDetailSheet,
    );
  }

  Future<void> _openDetailSheet(PurchaseOrderModel po) async {
    if (!mounted || _isSideSheetOpen) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _isSideSheetOpen = true;
    _selectOrder(po, updateUrl: true);

    final cubitInstance = cubit;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = screenWidth >= 1440 ? 660.0 : 610.0;

    _PODetailSheetAction? action;
    try {
      action = await AdaptiveDetailSheet.show<_PODetailSheetAction>(
        context,
        desktopWidth: drawerWidth,
        barrierLabel: 'Cerrar detalle de compra',
        builder: (dialogCtx) {
          return BlocProvider.value(
            value: cubitInstance,
            child: PODetailSheet(
              po: po,
              initialItems: cubitInstance.getCachedOrderItems(po.id),
              isDialog: AdaptiveDetailSheet.isSideSheet(dialogCtx),
              onPaymentSuccess:
                  PurchaseCacheSyncHelper.invalidateCreditsAndDashboard,
              loadItems: () => _loadOrderItems(po.id),
              loadItemsResult: () => cubitInstance.fetchOrderItems(po.id),
              onReceive:
                  () =>
                      Navigator.of(dialogCtx).pop(_PODetailSheetAction.receive),
              onEditOrder:
                  () => Navigator.of(dialogCtx).pop(_PODetailSheetAction.edit),
              onUpdateStatus:
                  (status) => cubitInstance.updateOrderStatus(po.id, status),
            ),
          );
        },
      );
    } finally {
      _isSideSheetOpen = false;
    }

    if (!mounted) return;
    if (action == _PODetailSheetAction.receive) {
      setState(() => _selectedOrder = null);
      await _handleReceiveOrder(po);
    } else if (action == _PODetailSheetAction.edit) {
      setState(() => _selectedOrder = null);
      await _handleEditOrder(po);
    } else {
      _selectOrder(null, updateUrl: true);
    }
  }

  Future<void> _handleEditOrder(PurchaseOrderModel po) async {
    if (!mounted) return;
    final edited = await context.push<bool>(
      '/purchase-orders/form?editOrderId=${po.id}',
    );
    if (edited == true && mounted) {
      PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
      await cubit.markDirtyAndReload();
    }
  }

  void _resolveTargetOrder(List<PurchaseOrderModel> orders, bool isTablet) {
    final targetId = _pendingTargetOrderId;
    if (targetId == null) return;

    final foundIndex = orders.indexWhere((o) => o.id == targetId);
    if (foundIndex != -1) {
      _pendingTargetOrderId = null;
      final targetPo = orders[foundIndex];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openDetailSheet(targetPo);
        }
      });
    } else {
      _pendingTargetOrderId = null;
      _fetchAndSelectOrder(targetId);
    }
  }

  Future<void> _fetchAndSelectOrder(String targetId) async {
    if (_isFetchingTargetOrder) return;
    _isFetchingTargetOrder = true;
    try {
      final res = await cubit.fetchOrderById(targetId);
      if (!mounted) return;
      res.fold(
        (failure) {
          AppSnackbar.show(
            context,
            message: failure.message,
            type: SnackbarType.error,
          );
        },
        (loadedPo) {
          if (loadedPo == null) {
            AppSnackbar.show(
              context,
              message: 'No se pudo encontrar la orden de compra asociada.',
              type: SnackbarType.error,
            );
            return;
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _openDetailSheet(loadedPo);
            }
          });
        },
      );
    } finally {
      if (mounted) {
        setState(() => _isFetchingTargetOrder = false);
      } else {
        _isFetchingTargetOrder = false;
      }
    }
  }

  Future<void> _handleReceiveOrder(PurchaseOrderModel po) async {
    if (_isReceivingOrder || !mounted) return;
    _isReceivingOrder = true;
    try {
      final res = await cubit.fetchOrderItems(po.id);
      if (!mounted) return;

      final items = res.fold((failure) {
        AppSnackbar.show(
          context,
          message: failure.message,
          type: SnackbarType.error,
        );
        return null;
      }, (list) => list);
      if (items == null) return;

      final entryItems =
          items.map((i) {
            final remaining = i.quantityOrdered - i.quantityReceived;
            final qty = remaining > 0 ? remaining : i.quantityOrdered;
            return InventoryEntryItemEntity(
              productId: i.productId,
              productName: i.productName ?? '—',
              variantId: i.variantId,
              variantLabel:
                  i.variantAttrs.isNotEmpty ? i.variantAttrs : 'Única',
              imageUrl: i.imageUrl,
              usesBatches: i.usesBatches,
              quantity: qty,
              unitCost: i.unitCost,
              batchNumber: i.batchNumber.isNotEmpty ? i.batchNumber : 'DEFAULT',
              expiryDate: i.expiryDate,
            );
          }).toList();

      final received = await context.push<bool>(
        '/inventory-entries/form?purchaseOrderId=${po.id}',
        extra: {
          'purchaseOrderId': po.id,
          'prefillSupplierId': po.supplierId,
          'prefillSupplierName': po.supplierName,
          'prefillWarehouseId': po.warehouseId,
          'prefillItems': entryItems,
          'prefillDocumentType': po.documentType,
          'prefillDocumentNumber': po.documentNumber,
          'prefillDocumentDate': po.createdAt,
        },
      );

      if (!mounted) return;

      if (received == true) {
        PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
        await cubit.markDirtyAndReload();
      }
    } finally {
      _isReceivingOrder = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopOrTablet = MediaQuery.sizeOf(context).width >= 640;

    return BlocListener<PurchaseOrdersCubit, PurchaseOrdersState>(
      listenWhen:
          (prev, curr) =>
              curr is PurchaseOrdersError ||
              (curr is PurchaseOrdersLoaded && _pendingTargetOrderId != null),
      listener: (context, state) {
        if (state is PurchaseOrdersError && state.currentOrders.isNotEmpty) {
          AppSnackbar.show(
            context,
            message: state.message,
            type: SnackbarType.error,
          );
          cubit.clearError();
        } else if (state is PurchaseOrdersLoaded &&
            _pendingTargetOrderId != null) {
          _resolveTargetOrder(
            state.orders.cast<PurchaseOrderModel>(),
            isDesktopOrTablet,
          );
        }
      },
      child: AdminLayout(
        title: 'Órdenes de Compra',
        actions:
            isDesktopOrTablet
                ? null
                : [
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Actualizar órdenes',
                    onPressed: cubit.refresh,
                  ),
                ],
        floatingActionButton:
            isDesktopOrTablet
                ? null
                : ValueListenableBuilder<bool>(
                  valueListenable: _fabExtended,
                  builder: (context, isExtended, _) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder:
                          (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                      child:
                          isExtended
                              ? FloatingActionButton.extended(
                                key: const ValueKey('fab_ext'),
                                heroTag: 'po_new_fab',
                                onPressed: _onNewOrder,
                                backgroundColor:
                                    _hasDraft
                                        ? const Color(0xFFF59E0B)
                                        : AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                icon: Icon(
                                  _hasDraft
                                      ? Icons.edit_note_rounded
                                      : Icons.add_shopping_cart_rounded,
                                ),
                                label: Text(
                                  _hasDraft ? 'Borrador' : 'Nueva Orden',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              )
                              : FloatingActionButton(
                                key: const ValueKey('fab_compact'),
                                heroTag: 'po_new_fab',
                                onPressed: _onNewOrder,
                                backgroundColor:
                                    _hasDraft
                                        ? const Color(0xFFF59E0B)
                                        : AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  _hasDraft
                                      ? Icons.edit_note_rounded
                                      : Icons.add_shopping_cart_rounded,
                                ),
                              ),
                    );
                  },
                ),
        body: Focus(
          focusNode: _screenFocusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTablet = constraints.maxWidth >= 640;

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: cubit.refresh,
                child: CustomScrollView(
                  controller: _listScrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // 1. Barra sutil de revalidación en background
                    BlocSelector<
                      PurchaseOrdersCubit,
                      PurchaseOrdersState,
                      bool
                    >(
                      selector:
                          (s) =>
                              s is PurchaseOrdersLoading &&
                              s.currentOrders.isNotEmpty,
                      builder: (context, isBgLoading) {
                        if (!isBgLoading) {
                          return const SliverToBoxAdapter(
                            child: SizedBox.shrink(),
                          );
                        }
                        return const SliverToBoxAdapter(
                          child: LinearProgressIndicator(
                            color: AppColors.teal,
                            minHeight: 2,
                          ),
                        );
                      },
                    ),

                    // 2. Cabecera ejecutiva
                    SliverToBoxAdapter(
                      child: AdminPageHeader(
                        title: 'Órdenes de Compra',
                        subtitle:
                            'Gestiona pedidos a proveedores, recepción de mercancía y cuentas por pagar.',
                        isDesktop: isDesktopOrTablet,
                        actions: [
                          AdminHeaderButton.primary(
                            label:
                                _hasDraft
                                    ? 'Continuar Borrador'
                                    : 'Nueva Orden',
                            icon:
                                _hasDraft
                                    ? Icons.edit_note_rounded
                                    : Icons.add_shopping_cart_rounded,
                            tooltip:
                                _hasDraft
                                    ? 'Continuar orden de compra (Atajo: N)'
                                    : 'Nueva orden de compra (Atajo: N)',
                            onPressed: _onNewOrder,
                          ),
                        ],
                      ),
                    ),

                    // 3. Banner de borrador
                    if (_hasDraft)
                      SliverToBoxAdapter(
                        child: PurchaseOrdersDraftBanner(
                          onContinue: _onNewOrder,
                        ),
                      ),

                    // 4. Bento KPI Bar (aislado)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: BlocSelector<
                          PurchaseOrdersCubit,
                          PurchaseOrdersState,
                          ({
                            int orderCount,
                            int totalRecords,
                            double totalAmount,
                            int pendingCount,
                            double totalDebt,
                          })
                        >(
                          selector: (s) {
                            final vm = PurchaseOrdersViewModel(cubit, s);
                            return (
                              orderCount: vm.orders.length,
                              totalRecords: vm.totalCount,
                              totalAmount: vm.totalAmountFiltered,
                              pendingCount: vm.pendingCountFiltered,
                              totalDebt: vm.totalDebtFiltered,
                            );
                          },
                          builder: (context, kpis) {
                            return PurchaseOrdersBentoKpiBar(
                              orderCount: kpis.orderCount,
                              totalRecords: kpis.totalRecords,
                              totalAmount: kpis.totalAmount,
                              pendingCount: kpis.pendingCount,
                              totalDebt: kpis.totalDebt,
                              isDesktop: isTablet,
                            );
                          },
                        ),
                      ),
                    ),

                    // 5. Toolbar Unificado (aislado)
                    SliverToBoxAdapter(
                      child: BlocSelector<
                        PurchaseOrdersCubit,
                        PurchaseOrdersState,
                        ({
                          bool isLoading,
                          String statusFilter,
                          String warehouseFilter,
                          List<String> availableWarehouses,
                          DateTimeRange? dateRange,
                        })
                      >(
                        selector: (s) {
                          final vm = PurchaseOrdersViewModel(cubit, s);
                          return (
                            isLoading: vm.isLoading || vm.isBackgroundLoading,
                            statusFilter: vm.statusFilter,
                            warehouseFilter: vm.warehouseFilter,
                            availableWarehouses: vm.availableWarehouses,
                            dateRange: vm.dateRange,
                          );
                        },
                        builder: (context, f) {
                          return AdminProToolbar(
                            isDesktop: isTablet,
                            isLoading: f.isLoading,
                            searchController: _searchCtrl,
                            searchFocusNode: _searchFocusNode,
                            searchHint:
                                'Buscar por proveedor, documento o ID...',
                            onSearchChanged: (v) {
                              _debounce?.cancel();
                              _debounce = Timer(
                                const Duration(milliseconds: 300),
                                () {
                                  if (mounted) cubit.setSearchText(v);
                                },
                              );
                            },
                            onClearSearch: () {
                              _debounce?.cancel();
                              _searchCtrl.clear();
                              cubit.setSearchText('');
                            },
                            filterGroups: [
                              AdminFilterGroup<String>(
                                title: 'Estado',
                                icon: Icons.filter_list_rounded,
                                selected: f.statusFilter,
                                defaultValue: 'Todos',
                                displayType: AdminFilterDisplayType.chips,
                                onSelected: cubit.setStatusFilter,
                                options: [
                                  const AdminFilterOption(
                                    value: 'Todos',
                                    label: 'Todos',
                                    icon: Icons.list_alt_rounded,
                                  ),
                                  const AdminFilterOption(
                                    value: 'PENDING',
                                    label: 'Pendientes',
                                    icon: Icons.hourglass_top_rounded,
                                    color: AppColors.warningDark,
                                  ),
                                  const AdminFilterOption(
                                    value: 'SENT',
                                    label: 'Enviados',
                                    icon: Icons.send_rounded,
                                    color: Color(0xFF1D4ED8),
                                  ),
                                  AdminFilterOption(
                                    value: 'PARTIAL',
                                    label: 'Parciales',
                                    icon: Icons.pie_chart_rounded,
                                    color: Colors.amber.shade900,
                                  ),
                                  const AdminFilterOption(
                                    value: 'RECEIVED',
                                    label: 'Recibidos',
                                    icon: Icons.check_circle_rounded,
                                    color: AppColors.tealDark,
                                  ),
                                  const AdminFilterOption(
                                    value: 'CANCELLED',
                                    label: 'Cancelados',
                                    icon: Icons.cancel_rounded,
                                    color: AppColors.error,
                                  ),
                                ],
                              ),
                              AdminFilterGroup<String>(
                                title: 'Almacén',
                                icon: Icons.storefront_rounded,
                                selected: f.warehouseFilter,
                                defaultValue: 'Todos',
                                onSelected: cubit.setWarehouseFilter,
                                options: [
                                  for (final w in f.availableWarehouses)
                                    AdminFilterOption<String>(
                                      value: w,
                                      label:
                                          (w == 'TODOS' || w == 'Todos')
                                              ? 'Todos'
                                              : w,
                                      icon: Icons.storefront_rounded,
                                    ),
                                ],
                              ),
                            ],
                            mobileExtraFilters: [
                              DateFilterCalendar(
                                height: 40,
                                borderRadius: BorderRadius.circular(10),
                                dateRange: f.dateRange,
                                onDateRangeSelected:
                                    (picked) => cubit.setDateRange(
                                      picked.start,
                                      picked.end,
                                    ),
                                onClear: cubit.clearDateRange,
                              ),
                            ],
                            activeFiltersCount:
                                (f.statusFilter != 'Todos' ? 1 : 0) +
                                (f.warehouseFilter != 'Todos' &&
                                        f.warehouseFilter != 'TODOS'
                                    ? 1
                                    : 0) +
                                (f.dateRange != null ? 1 : 0),
                            onClearFilters: cubit.clearFilters,
                            viewToggleConfig: AdminProViewToggleConfig(
                              isTableView: _isTableView,
                              onToggleTableView:
                                  (val) => setState(() => _isTableView = val),
                            ),
                            onRefresh: cubit.refresh,
                          );
                        },
                      ),
                    ),

                    // 6. Lista / Tabla / Error / Empty
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      sliver:
                          BlocBuilder<PurchaseOrdersCubit, PurchaseOrdersState>(
                            buildWhen:
                                (prev, curr) =>
                                    curr is PurchaseOrdersLoaded ||
                                    curr is PurchaseOrdersLoading ||
                                    curr is PurchaseOrdersError,
                            builder: (context, state) {
                              final viewModel = PurchaseOrdersViewModel(
                                cubit,
                                state,
                              );
                              final filtered =
                                  viewModel.orders.cast<PurchaseOrderModel>();

                              if (_pendingTargetOrderId == null) {
                                if (filtered.isNotEmpty) {
                                  if (_selectedOrder != null) {
                                    final index = filtered.indexWhere(
                                      (o) => o.id == _selectedOrder!.id,
                                    );
                                    if (index != -1) {
                                      _selectedOrder = filtered[index];
                                    }
                                  }
                                } else {
                                  _selectedOrder = null;
                                }
                              }

                              final displayOrders =
                                  (_selectedOrder != null &&
                                          !filtered.any(
                                            (o) => o.id == _selectedOrder!.id,
                                          ))
                                      ? [_selectedOrder!, ...filtered]
                                      : filtered;

                              return PurchaseOrdersSliverList(
                                viewModel: viewModel,
                                displayOrders: displayOrders,
                                filteredOrders: filtered,
                                selectedOrder: _selectedOrder,
                                isTablet: isTablet,
                                isTableView: _isTableView,
                                onSelectOrder: _openDetailSheet,
                                onRefresh: cubit.refresh,
                              );
                            },
                          ),
                    ),

                    // 7. Paginación aislada
                    BlocBuilder<PurchaseOrdersCubit, PurchaseOrdersState>(
                      buildWhen:
                          (prev, curr) =>
                              curr is PurchaseOrdersLoaded ||
                              curr is PurchaseOrdersLoading ||
                              curr is PurchaseOrdersError,
                      builder: (context, state) {
                        return PurchaseOrdersPaginationBar(
                          viewModel: PurchaseOrdersViewModel(cubit, state),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
