import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/services/treasury_sync_service.dart';
import 'package:danilore_one_app/core/utils/app_back_handler.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory/inventory_cubit.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_state.dart';
import 'package:danilore_one_app/features/pos/presentation/services/pos_barcode_scanner_service.dart';
import 'package:danilore_one_app/features/pos/presentation/services/pos_quick_add_handler.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_checkout_fab.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_exit_dialog.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_hardware_keyboard_listener.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_navigation_shell.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_tabs_workspace.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/desktop_pos_panel.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/pos_processing_overlay.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/quick_create_customer_dialog.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_sidebar_rail.dart';

class AdminPosScreen extends StatefulWidget {
  final String? initialWarehouseId;

  const AdminPosScreen({super.key, this.initialWarehouseId});

  /// Determina si una transición de [CartState] debe notificar feedback en UI.
  ///
  /// Suprime vibraciones durante hidratación/sincronización inicial para evitar
  /// `[Intervention] Blocked call to navigator.vibrate` en navegadores Web.
  @visibleForTesting
  static bool shouldListenCartChange(CartState previous, CartState current) {
    final hasNewError =
        current.errorMessage != null &&
        current.errorMessage != previous.errorMessage;
    final addedInteractively =
        !previous.isLoading &&
        !previous.isSyncing &&
        !current.isLoading &&
        !current.isSyncing &&
        current.items.length > previous.items.length;
    return hasNewError || addedInteractively;
  }

  @override
  State<AdminPosScreen> createState() => _AdminPosScreenState();
}

class _AdminPosScreenState extends State<AdminPosScreen>
    with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _desktopPanelKey = GlobalKey<DesktopPosPanelState>();

  late final AdminCatalogCubit _catalogCubit;
  late final PosHardwareKeyHandler _hardwareKeyHandler;

  int _selectedSidebarIndex = 0;
  InventoryCubit? _inventoryCubit;
  OrdersCubit? _ordersCubit;
  bool _visitedTab1 = false;
  bool _visitedTab2 = false;
  bool _visitedTab3 = false;
  bool _isPosActive = false;
  int _lastSyncedTreasuryVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastSyncedTreasuryVersion = TreasurySyncService.instance.version.value;
    TreasurySyncService.instance.version.addListener(_onTreasuryChanged);
    _catalogCubit = context.read<AdminCatalogCubit>();

    _hardwareKeyHandler = PosHardwareKeyHandler(
      getSelectedTab: () => _selectedSidebarIndex,
      onBarcodeScanned: _processScannedBarcode,
      onTabSelected: _onSidebarTabSelected,
      onFocusSearch: _focusSearch,
      onTriggerDraft: () => _desktopPanelKey.currentState?.triggerDraft(),
      onOpenClientSearch:
          () => _desktopPanelKey.currentState?.openClientSearch(),
      onQuickCreateCustomer: _openQuickCreateCustomer,
      onToggleIngredientSearch: () {
        _catalogCubit.toggleSearchByIngredient(
          !_catalogCubit.state.searchByIngredient,
        );
      },
      onRefreshTab: _refreshActiveTab,
      onTriggerCheckout: () => _desktopPanelKey.currentState?.triggerCheckout(),
      onCameraScanner: _openCameraScanner,
      onUnfocusSearch: () {
        if (_searchFocusNode.hasFocus) {
          _searchFocusNode.unfocus();
        }
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _catalogCubit.ensurePosActiveCatalog();
      context.read<CartCubit>().initCartIfNeeded(cartType: 'pos');

      if (_searchCtrl.text != _catalogCubit.state.searchTerm) {
        _searchCtrl.text = _catalogCubit.state.searchTerm;
      }

      final posCubit = context.read<PosCubit>();
      final authUser = context.read<AuthCubit>().state.currentUser;
      final targetWarehouseId =
          widget.initialWarehouseId ?? authUser?.warehouseId;

      if (posCubit.state.warehouses.isEmpty ||
          posCubit.state.accounts.isEmpty) {
        posCubit.initPosData(preferredWarehouseId: targetWarehouseId);
      } else {
        if (widget.initialWarehouseId != null &&
            widget.initialWarehouseId != posCubit.state.selectedWarehouseId) {
          posCubit.setWarehouse(widget.initialWarehouseId);
        }
        // Sincronizar saldos y turno desde servidor al volver al POS para evitar caché obsoleta.
        _lastSyncedTreasuryVersion = TreasurySyncService.instance.version.value;
        posCubit.refreshAccountsAndShift();
      }

      final appConfigCubit = context.read<AppConfigCubit>();
      if (appConfigCubit.businessInfo == null) {
        appConfigCubit.loadBusinessInfo();
      }
      if (appConfigCubit.currencies.isEmpty) {
        appConfigCubit.loadCurrencies();
      }
    });
  }

  void _onTreasuryChanged() {
    if (!mounted || !_isPosActive) return;
    final currentVersion = TreasurySyncService.instance.version.value;
    if (_lastSyncedTreasuryVersion == currentVersion) return;
    _lastSyncedTreasuryVersion = currentVersion;
    context.read<PosCubit>().refreshAccountsAndShift();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isNowActive = ModalRoute.of(context)?.isActive ?? false;
    if (_isPosActive != isNowActive) {
      _isPosActive = isNowActive;
      if (_isPosActive) {
        _hardwareKeyHandler.attach();
        final currentVersion = TreasurySyncService.instance.version.value;
        if (_lastSyncedTreasuryVersion != currentVersion) {
          _lastSyncedTreasuryVersion = currentVersion;
          context.read<PosCubit>().refreshAccountsAndShift();
        }
      } else {
        _hardwareKeyHandler.detach();
      }
    }
  }

  @override
  void didUpdateWidget(covariant AdminPosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialWarehouseId != null &&
        widget.initialWarehouseId != oldWidget.initialWarehouseId) {
      final posCubit = context.read<PosCubit>();
      if (posCubit.state.selectedWarehouseId != widget.initialWarehouseId) {
        posCubit.setWarehouse(widget.initialWarehouseId);
      }
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    if (!mounted) return;
    context.read<PosCubit>().trimMemoryCache();
    PaintingBinding.instance.imageCache.clear();
  }

  @override
  void dispose() {
    TreasurySyncService.instance.version.removeListener(_onTreasuryChanged);
    WidgetsBinding.instance.removeObserver(this);
    _hardwareKeyHandler.detach();
    _inventoryCubit?.close();
    _ordersCubit?.close();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool get _isCashierOnly {
    final user = context.read<AuthCubit>().state.currentUser;
    return user?.isPosOnly ?? false;
  }

  Future<void> _onExitPos() async {
    await PosExitDialog.handleExit(context, isCashierOnly: _isCashierOnly);
  }

  void _onSidebarTabSelected(int index) {
    if (index == 1) {
      _visitedTab1 = true;
      _inventoryCubit ??= sl<InventoryCubit>()..initStockTab();
    }
    if (index == 2) {
      _visitedTab2 = true;
      _ordersCubit ??= sl<OrdersCubit>();
    }
    if (index == 3) {
      _visitedTab3 = true;
    }
    setState(() {
      _selectedSidebarIndex = index;
    });
  }

  void _refreshActiveTab() {
    switch (_selectedSidebarIndex) {
      case 0:
        _catalogCubit.refreshProducts();
        context.read<PosCubit>().refreshAccountsAndShift();
        break;
      case 1:
        _inventoryCubit?.initStockTab();
        break;
      case 2:
        _ordersCubit?.loadOrders(background: true);
        context.read<PosCubit>().fetchRecentOrders(forceRefresh: true);
        context.read<PosCubit>().fetchDailySalesSummary();
        break;
      case 3:
        context.read<CashShiftsCubit>().fetchShifts();
        break;
    }
    AppSnackbar.show(
      context,
      message: 'Datos actualizados',
      type: SnackbarType.info,
    );
  }

  void _onSearchChanged(String val) {
    _catalogCubit.submitSearch(val, force: true);
  }

  void _focusSearch() {
    _searchFocusNode.requestFocus();
    _searchCtrl.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _searchCtrl.text.length,
    );
  }

  Future<void> _openCameraScanner() async {
    final warehouseId = context.read<PosCubit>().state.selectedWarehouseId;
    final cartCubit = context.read<CartCubit>();
    await PosBarcodeScannerService.openCameraScanner(
      context: context,
      cartCubit: cartCubit,
      warehouseId: warehouseId,
    );
  }

  Future<void> _processScannedBarcode(String code) async {
    final warehouseId = context.read<PosCubit>().state.selectedWarehouseId;
    final cartCubit = context.read<CartCubit>();

    AppFeedbackService.triggerFeedback();
    AppSnackbar.show(
      context,
      message: 'Escaneado: "$code"',
      type: SnackbarType.info,
    );

    final scanResult = await PosBarcodeScannerService.resolveCode(
      code,
      warehouseId: warehouseId,
    );

    if (!mounted) return;

    if (scanResult != null) {
      await PosBarcodeScannerService.addScanResultToCart(
        context: context,
        scanResult: scanResult,
        cartCubit: cartCubit,
        warehouseId: warehouseId,
      );
    } else {
      AppSnackbar.show(
        context,
        message: 'No se encontró producto con el código "$code"',
        type: SnackbarType.warning,
      );
    }
  }

  Future<void> _openQuickCreateCustomer() async {
    final customer = await QuickCreateCustomerDialog.show(context);
    if (customer != null && mounted) {
      final posCubit = context.read<PosCubit>();
      posCubit.setClient(
        customer.id,
        customer.fullName,
        customer.walletBalance.toInt(),
      );
      posCubit.fetchClientCredit(customer.id);
      AppSnackbar.show(
        context,
        message: 'Cliente "${customer.fullName}" seleccionado',
        type: SnackbarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = viewportWidth >= 800;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => AppFeedbackService.markWebUserInteraction(),
      child: AppPopScope(
        onCustomBack: _onExitPos,
        child: BlocListener<CartCubit, CartState>(
          listenWhen: AdminPosScreen.shouldListenCartChange,
          listener: (context, state) {
            if (state.errorMessage != null) {
              AppSnackbar.show(
                context,
                message: state.errorMessage!,
                type: SnackbarType.warning,
              );
            } else if (state.items.isNotEmpty) {
              AppFeedbackService.lightImpact();
            }
          },
          child: FocusScope(
            autofocus: true,
            child: Scaffold(
              key: _scaffoldKey,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              bottomNavigationBar:
                  isDesktop
                      ? null
                      : PosMobileBottomBar(
                        selectedIndex: _selectedSidebarIndex,
                        onDestinationSelected: _onSidebarTabSelected,
                      ),
              body: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDesktop)
                        RepaintBoundary(
                          child: PosSidebarRail(
                            selectedIndex: _selectedSidebarIndex,
                            onDestinationSelected: _onSidebarTabSelected,
                            onExitPos: _onExitPos,
                            isCashierOnly: _isCashierOnly,
                          ),
                        ),
                      Expanded(
                        child: PosTabsWorkspace(
                          selectedIndex: _selectedSidebarIndex,
                          isDesktop: isDesktop,
                          viewportWidth: viewportWidth,
                          searchController: _searchCtrl,
                          searchFocusNode: _searchFocusNode,
                          desktopPanelKey: _desktopPanelKey,
                          onSearchChanged: _onSearchChanged,
                          onScanBarcode: _openCameraScanner,
                          onExitPos: _onExitPos,
                          isCashierOnly: _isCashierOnly,
                          onSale:
                              (product) => PosQuickAddHandler.handleProductTap(
                                context,
                                product,
                              ),
                          visitedTab1: _visitedTab1,
                          visitedTab2: _visitedTab2,
                          visitedTab3: _visitedTab3,
                          inventoryCubit: _inventoryCubit,
                          ordersCubit: _ordersCubit,
                          onSelectTab: _onSidebarTabSelected,
                        ),
                      ),
                    ],
                  ),
                  BlocSelector<PosCubit, PosState, bool>(
                    selector: (s) => s.status == PosStatus.loading,
                    builder:
                        (ctx, isLoading) =>
                            isLoading
                                ? const PosProcessingOverlay(isVisible: true)
                                : const SizedBox.shrink(),
                  ),
                ],
              ),
              floatingActionButton:
                  isDesktop || _selectedSidebarIndex != 0
                      ? null
                      : const PosCheckoutFab(),
            ),
          ),
        ),
      ),
    );
  }
}
