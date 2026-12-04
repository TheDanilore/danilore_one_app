import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/browser_url_sync.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/widgets/account_statement_export_sheet.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/date_divider.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_skeleton.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/register_supplier_payment_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/utils/purchase_cache_sync_helper.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/po_detail_sheet.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/movement_card.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/summary_header.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_ledger_data_table.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credits/supplier_payment_sheet.dart';

class SupplierCreditMovementsScreen extends StatefulWidget {
  final String creditId;
  final String supplierName;
  final double currentDebt;
  final double creditLimit;
  final String? initialPoId;

  const SupplierCreditMovementsScreen({
    super.key,
    required this.creditId,
    required this.supplierName,
    this.currentDebt = 0.0,
    this.creditLimit = 0.0,
    this.initialPoId,
  });

  @override
  State<SupplierCreditMovementsScreen> createState() =>
      _SupplierCreditMovementsScreenState();
}

class _SupplierCreditMovementsScreenState
    extends State<SupplierCreditMovementsScreen> {
  bool _didMutate = false;
  bool _isPoSheetOpen = false;

  @override
  void initState() {
    super.initState();
    final initialPoId = widget.initialPoId;
    if (initialPoId != null && initialPoId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPurchaseOrderDetails(initialPoId, updateUrl: false);
        }
      });
    }
  }

  String _resolvedSupplierName(SupplierCreditMovementsState state) {
    if (state.supplierName.trim().isNotEmpty) {
      return state.supplierName.trim();
    }
    if (widget.supplierName.trim().isNotEmpty) {
      return widget.supplierName.trim();
    }
    return 'Proveedor';
  }

  double _resolvedDebt(SupplierCreditMovementsState state) {
    return state.isAccountLoaded || state.currentDebt > 0
        ? state.currentDebt
        : widget.currentDebt;
  }

  double _resolvedLimit(SupplierCreditMovementsState state) {
    return state.isAccountLoaded || state.creditLimit > 0
        ? state.creditLimit
        : widget.creditLimit;
  }

  bool get _isInputFieldFocused {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus == null) return false;
    final ctx = primaryFocus.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null ||
        ctx.findAncestorStateOfType<EditableTextState>() != null;
  }

  KeyEventResult _handleKeyShortcuts(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    if (_isInputFieldFocused) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        FocusManager.instance.primaryFocus?.unfocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final key = event.logicalKey;
    final cubit = context.read<SupplierCreditMovementsCubit>();
    final state = cubit.state;

    if (!isAlt && key == LogicalKeyboardKey.keyA) {
      _openPaymentModal(state);
      return KeyEventResult.handled;
    }
    if ((!isAlt && key == LogicalKeyboardKey.keyE) ||
        (isAlt && key == LogicalKeyboardKey.keyP)) {
      _exportToPdf(state);
      return KeyEventResult.handled;
    }
    if (isAlt) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.keyR &&
        !(state is SupplierCreditMovementsLoading && state.isRevalidating)) {
      cubit.loadMovements(refresh: true);
      AppSnackbar.show(
        context,
        message: 'Actualizando movimientos del proveedor...',
        type: SnackbarType.info,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      cubit.setTypeFilter('ALL');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      cubit.setTypeFilter('PAYMENT');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      cubit.setTypeFilter('CHARGE');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop(_didMutate);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _openPaymentModal(SupplierCreditMovementsState state) {
    final debt = _resolvedDebt(state);
    if (!state.isAccountActive || debt <= 0 || state.supplierId.isEmpty) {
      return;
    }

    HapticFeedback.lightImpact();
    final cubit = context.read<SupplierCreditMovementsCubit>();
    final account = SupplierCreditEntity(
      creditId: widget.creditId,
      supplierId: state.supplierId,
      supplierName: _resolvedSupplierName(state),
      supplierTaxId: state.supplierTaxId,
      supplierPhone: state.supplierPhone,
      creditLimit: _resolvedLimit(state),
      currentDebt: debt,
      isActive: state.isAccountActive,
    );

    SupplierPaymentSheet.show(
      context,
      account: account,
      onSubmitPayment: (params) => sl<RegisterSupplierPaymentUseCase>()(params),
      onPaymentSuccess: (updatedAccount) {
        _didMutate = true;
        PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
        if (!mounted) return;
        if (updatedAccount != null) {
          cubit.applyUpdatedAccount(updatedAccount);
        } else {
          cubit.loadMovements(refresh: true);
        }
      },
    );
  }

  void _exportToPdf(SupplierCreditMovementsState state) {
    HapticFeedback.selectionClick();
    AccountStatementExportSheet.show(
      context,
      titularName: _resolvedSupplierName(state),
      isSupplier: true,
      currentBalance: _resolvedDebt(state),
      totalCharged: state.totalCharged,
      totalPaid: state.totalPaid,
      phone: state.supplierPhone,
      items:
          state.visibleMovements
              .map((m) => StatementItem.fromSupplier(m))
              .toList(),
    );
  }

  Future<void> _openPurchaseOrderDetails(
    String purchaseOrderId, {
    bool updateUrl = true,
  }) async {
    if (_isPoSheetOpen) return;
    _isPoSheetOpen = true;
    final res = await sl<PurchaseOrdersRepository>().getPurchaseOrderById(
      purchaseOrderId,
    );
    if (!mounted) {
      _isPoSheetOpen = false;
      return;
    }

    await res.fold<Future<void>>(
      (failure) async {
        _isPoSheetOpen = false;
        AppSnackbar.show(
          context,
          message: 'No se pudo cargar la orden de compra.',
          type: SnackbarType.error,
        );
      },
      (map) async {
        if (map == null) {
          _isPoSheetOpen = false;
          AppSnackbar.show(
            context,
            message: 'La orden de compra asociada ya no existe.',
            type: SnackbarType.warning,
          );
          return;
        }
        final po = PurchaseOrderModel.fromMap(map);
        final cubit = context.read<SupplierCreditMovementsCubit>();

        if (!sl.isRegistered<PurchaseOrdersCubit>()) {
          _isPoSheetOpen = false;
          await context.push('/purchase-orders?selectedId=${po.id}');
          return;
        }

        final poCubit = sl<PurchaseOrdersCubit>();
        final screenWidth = MediaQuery.sizeOf(context).width;
        final drawerWidth = screenWidth >= 1440 ? 660.0 : 600.0;
        final basePath = '/supplier-credit-movements/${widget.creditId}';
        var navigatedAway = false;

        if (updateUrl) {
          BrowserUrlSync.replace(context, '$basePath?poId=${po.id}');
        }

        await AdaptiveDetailSheet.show<void>(
          context,
          desktopWidth: drawerWidth,
          tabletMaxWidth: 600,
          enableGlassmorphism: true,
          barrierLabel: 'Cerrar detalle de orden de compra',
          builder:
              (dialogCtx) => BlocProvider.value(
                value: poCubit,
                child: PODetailSheet(
                  po: po,
                  initialItems: poCubit.getCachedOrderItems(po.id),
                  isDialog: AdaptiveDetailSheet.isSideSheet(dialogCtx),
                  loadItems: () async {
                    final r = await poCubit.fetchOrderItems(po.id);
                    return r.fold((_) => const [], (items) => items);
                  },
                  loadItemsResult: () => poCubit.fetchOrderItems(po.id),
                  onReceive: () {
                    navigatedAway = true;
                    Navigator.pop(dialogCtx);
                    context.push('/purchase-orders?selectedId=${po.id}');
                  },
                  onUpdateStatus: (status) async {
                    final ok = await poCubit.updateOrderStatus(po.id, status);
                    if (ok) {
                      _didMutate = true;
                      PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
                      if (mounted) cubit.loadMovements(refresh: true);
                    }
                    return ok;
                  },
                  onPaymentSuccess: () {
                    _didMutate = true;
                    PurchaseCacheSyncHelper.invalidateCreditsAndDashboard();
                    if (mounted) cubit.loadMovements(refresh: true);
                  },
                ),
              ),
        );

        _isPoSheetOpen = false;
        if (mounted && !navigatedAway) {
          BrowserUrlSync.replace(context, basePath);
        }
      },
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackbar.show(
      context,
      message: '$label copiado al portapapeles',
      type: SnackbarType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandPrimary(context);

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyShortcuts,
      child: BlocConsumer<
        SupplierCreditMovementsCubit,
        SupplierCreditMovementsState
      >(
        listenWhen:
            (prev, curr) =>
                curr is SupplierCreditMovementsError &&
                (prev is! SupplierCreditMovementsError ||
                    prev.message != curr.message),
        listener: (context, state) {
          if (state is SupplierCreditMovementsError) {
            AppSnackbar.show(
              context,
              message: state.message,
              type: SnackbarType.error,
            );
            context.read<SupplierCreditMovementsCubit>().clearError();
          }
        },
        builder: (context, state) {
          final cubit = context.read<SupplierCreditMovementsCubit>();
          final isRevalidating =
              state is SupplierCreditMovementsLoading && state.isRevalidating;

          // AdminLayout se construye DENTRO del BlocConsumer y sus actions
          // capturan valores planos (nunca un BlocBuilder por encima del provider).
          return AdminLayout(
            title: 'Historial de Cuenta',
            breadcrumb: 'Inicio  ›  Créditos Proveedores  ›  Movimientos',
            showBackButton: true,
            showDrawerButton: false,
            onBack: () => Navigator.of(context).maybePop(_didMutate),
            actions: [
              HoverShortcutTooltip(
                message: 'Refrescar datos',
                shortcut: 'R',
                child: IconButton(
                  icon:
                      isRevalidating
                          ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: brand,
                            ),
                          )
                          : const Icon(Icons.refresh_rounded),
                  onPressed:
                      isRevalidating
                          ? null
                          : () {
                            HapticFeedback.selectionClick();
                            cubit.loadMovements(refresh: true);
                          },
                ),
              ),
              HoverShortcutTooltip(
                message: 'Exportar PDF',
                shortcut: 'E',
                child: IconButton(
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  onPressed: () => _exportToPdf(state),
                ),
              ),
            ],
            body: Column(
              children: [
                if (isRevalidating)
                  LinearProgressIndicator(
                    minHeight: 2.5,
                    color: brand,
                    backgroundColor: Colors.transparent,
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth >= 1050;
                      final isTablet =
                          constraints.maxWidth >= 700 &&
                          constraints.maxWidth < 1050;

                      if (isDesktop) {
                        return _buildDesktopLayout(context, state, cubit);
                      }
                      if (isTablet) {
                        return _buildTabletLayout(context, state, cubit);
                      }
                      return _buildMobileLayout(context, state, cubit);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryHeader(SupplierCreditMovementsState state) {
    final resolvedDebt = _resolvedDebt(state);
    final resolvedLimit = _resolvedLimit(state);
    final resolvedPercent =
        resolvedLimit > 0
            ? (resolvedDebt / resolvedLimit).clamp(0.0, 1.0)
            : 0.0;
    final isInitialLoad =
        state is SupplierCreditMovementsInitial ||
        (state is SupplierCreditMovementsLoading && !state.isAccountLoaded);

    return SupplierCreditMovementsSummaryHeader(
      supplierName: _resolvedSupplierName(state),
      supplierTaxId: state.supplierTaxId,
      currentDebt: resolvedDebt,
      creditLimit: resolvedLimit,
      debtPercent: resolvedPercent,
      totalCharged: state.totalCharged,
      totalPaid: state.totalPaid,
      isAccountActive: state.isAccountActive,
      isLoading: isInitialLoad,
    );
  }

  bool _canPay(SupplierCreditMovementsState state) =>
      state.isAccountActive &&
      _resolvedDebt(state) > 0 &&
      state.supplierId.isNotEmpty;

  String _payLabel(SupplierCreditMovementsState state) {
    if (!state.isAccountActive) return 'Línea suspendida';
    if (_resolvedDebt(state) <= 0) return 'Sin deuda pendiente';
    return 'Registrar Amortización';
  }

  // ---------------------------------------------------------------------------
  // DESKTOP LAYOUT (>= 1050px)
  // ---------------------------------------------------------------------------
  Widget _buildDesktopLayout(
    BuildContext context,
    SupplierCreditMovementsState state,
    SupplierCreditMovementsCubit cubit,
  ) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;
    final movements = state.visibleMovements;
    final isInitialSkeleton =
        (state is SupplierCreditMovementsInitial ||
            state is SupplierCreditMovementsLoading) &&
        movements.isEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 360,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryHeader(state),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surf(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.brd(context)),
                    boxShadow:
                        isDark ? null : AppColors.cardShadow(opacity: 0.025),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ACCIONES RÁPIDAS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.txtMuted(context),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      HoverShortcutTooltip(
                        message:
                            _canPay(state)
                                ? 'Registrar amortización o abono'
                                : _payLabel(state),
                        shortcut: _canPay(state) ? 'A' : null,
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed:
                                _canPay(state)
                                    ? () => _openPaymentModal(state)
                                    : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.success,
                              disabledBackgroundColor: AppColors.surfElevated(
                                context,
                              ),
                              disabledForegroundColor: AppColors.txtMuted(
                                context,
                              ),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(Icons.payments_rounded, size: 18),
                            label: Text(
                              _payLabel(state),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      HoverShortcutTooltip(
                        message: 'Exportar estado de cuenta PDF',
                        shortcut: 'E',
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _exportToPdf(state),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.txtPrimary(context),
                              side: BorderSide(color: AppColors.brd(context)),
                              minimumSize: const Size.fromHeight(44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                              color: dangerTone,
                            ),
                            label: const Text(
                              'Exportar Estado de Cuenta',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              SupplierMovementsFilterToolbar(
                typeFilter: state.typeFilter,
                dateFilter: state.dateFilter,
                totalCount: state.totalCount,
                chargeCount: state.chargeCount,
                paymentCount: state.paymentCount,
                onTypeFilterChanged: cubit.setTypeFilter,
                onDateFilterChanged: cubit.setDateFilter,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => cubit.loadMovements(refresh: true),
                  color: brand,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child:
                        isInitialSkeleton
                            ? const SingleChildScrollView(
                              key: ValueKey('supplier_ledger_skeleton'),
                              physics: AlwaysScrollableScrollPhysics(),
                              child: DesktopLedgerSkeleton(),
                            )
                            : movements.isEmpty
                            ? Center(
                              key: const ValueKey('supplier_ledger_empty'),
                              child: _buildEmptyState(context, state, cubit),
                            )
                            : SingleChildScrollView(
                              key: ValueKey(
                                'supplier_ledger_${state.typeFilter}_${state.dateFilter.name}_${state.currentPage}',
                              ),
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(12, 4, 16, 16),
                              child: SupplierMovementsLedgerDataTable(
                                movements: movements,
                                onOpenOrder: _openPurchaseOrderDetails,
                                onCopy: _copyToClipboard,
                              ),
                            ),
                  ),
                ),
              ),
              if (state.totalPages > 1 || state.totalCount > 15)
                _buildPaginationBar(
                  context: context,
                  cubit: cubit,
                  state: state,
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TABLET LAYOUT (700px - 1049px)
  // ---------------------------------------------------------------------------
  Widget _buildTabletLayout(
    BuildContext context,
    SupplierCreditMovementsState state,
    SupplierCreditMovementsCubit cubit,
  ) {
    final brand = AppColors.brandPrimary(context);
    final movements = state.visibleMovements;
    final isInitialSkeleton =
        (state is SupplierCreditMovementsInitial ||
            state is SupplierCreditMovementsLoading) &&
        movements.isEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 320,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 20),
            child: Column(
              children: [
                _buildSummaryHeader(state),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed:
                      _canPay(state) ? () => _openPaymentModal(state) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    disabledBackgroundColor: AppColors.surfElevated(context),
                    disabledForegroundColor: AppColors.txtMuted(context),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.payments_rounded, size: 18),
                  label: Text(
                    _payLabel(state),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              SupplierMovementsFilterToolbar(
                typeFilter: state.typeFilter,
                dateFilter: state.dateFilter,
                totalCount: state.totalCount,
                chargeCount: state.chargeCount,
                paymentCount: state.paymentCount,
                onTypeFilterChanged: cubit.setTypeFilter,
                onDateFilterChanged: cubit.setDateFilter,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => cubit.loadMovements(refresh: true),
                  color: brand,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child:
                        isInitialSkeleton
                            ? const SingleChildScrollView(
                              key: ValueKey('supplier_tablet_skeleton'),
                              physics: AlwaysScrollableScrollPhysics(),
                              child: DesktopLedgerSkeleton(),
                            )
                            : movements.isEmpty
                            ? Center(
                              key: const ValueKey('supplier_tablet_empty'),
                              child: _buildEmptyState(context, state, cubit),
                            )
                            : ListView.builder(
                              key: ValueKey(
                                'supplier_tablet_${state.typeFilter}_${state.dateFilter.name}_${state.currentPage}',
                              ),
                              padding: const EdgeInsets.fromLTRB(8, 4, 16, 16),
                              itemCount: movements.length,
                              itemBuilder: (context, index) {
                                final movement = movements[index];
                                final showDateLabel =
                                    index == 0 ||
                                    !_sameDay(
                                      movement.createdAt,
                                      movements[index - 1].createdAt,
                                    );
                                return StaggeredReveal(
                                  key: ValueKey('st_mov_${movement.id}'),
                                  index: index,
                                  maxStaggerIndex: 8,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (showDateLabel) ...[
                                        const SizedBox(height: 14),
                                        DateDivider(date: movement.createdAt),
                                        const SizedBox(height: 10),
                                      ],
                                      SupplierCreditMovementCard(
                                        movement: movement,
                                        onOpenPurchaseOrder:
                                            _openPurchaseOrderDetails,
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ),
                                );
                              },
                            ),
                  ),
                ),
              ),
              if (state.totalPages > 1 || state.totalCount > 15)
                _buildPaginationBar(
                  context: context,
                  cubit: cubit,
                  state: state,
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // MOBILE LAYOUT (< 700px)
  // ---------------------------------------------------------------------------
  Widget _buildMobileLayout(
    BuildContext context,
    SupplierCreditMovementsState state,
    SupplierCreditMovementsCubit cubit,
  ) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final successColor = isDark ? AppColors.darkSuccessText : AppColors.success;
    final chargeColor =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;
    final movements = state.visibleMovements;
    final isInitialSkeleton =
        (state is SupplierCreditMovementsInitial ||
            state is SupplierCreditMovementsLoading) &&
        movements.isEmpty;

    final effectiveTotal =
        (state.chargeCount + state.paymentCount) > 0
            ? (state.chargeCount + state.paymentCount)
            : state.totalCount;

    return Column(
      children: [
        Container(
          color: AppColors.surf(context),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                TypePill(
                  label: 'Todos',
                  count: effectiveTotal,
                  isSelected: state.typeFilter == 'ALL',
                  onTap: () => cubit.setTypeFilter('ALL'),
                ),
                const SizedBox(width: 8),
                TypePill(
                  label: 'Abonos (-)',
                  count: state.paymentCount,
                  isSelected: state.typeFilter == 'PAYMENT',
                  color: successColor,
                  onTap: () => cubit.setTypeFilter('PAYMENT'),
                ),
                const SizedBox(width: 8),
                TypePill(
                  label: 'Cargos (+)',
                  count: state.chargeCount,
                  isSelected: state.typeFilter == 'CHARGE',
                  color: chargeColor,
                  onTap: () => cubit.setTypeFilter('CHARGE'),
                ),
                const SizedBox(width: 12),
                Container(width: 1, height: 24, color: AppColors.brd(context)),
                const SizedBox(width: 12),
                DateFilterChip(
                  label: 'Todo',
                  isSelected: state.dateFilter == MovementDateFilter.allTime,
                  onTap: () => cubit.setDateFilter(MovementDateFilter.allTime),
                ),
                const SizedBox(width: 6),
                DateFilterChip(
                  label: 'Este mes',
                  isSelected: state.dateFilter == MovementDateFilter.thisMonth,
                  onTap:
                      () => cubit.setDateFilter(MovementDateFilter.thisMonth),
                ),
                const SizedBox(width: 6),
                DateFilterChip(
                  label: 'Mes pasado',
                  isSelected: state.dateFilter == MovementDateFilter.lastMonth,
                  onTap:
                      () => cubit.setDateFilter(MovementDateFilter.lastMonth),
                ),
                const SizedBox(width: 6),
                DateFilterChip(
                  label: '30 días',
                  isSelected: state.dateFilter == MovementDateFilter.last30Days,
                  onTap:
                      () => cubit.setDateFilter(MovementDateFilter.last30Days),
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: AppColors.brd(context)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => cubit.loadMovements(refresh: true),
            color: brand,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      children: [
                        _buildSummaryHeader(state),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed:
                                    _canPay(state)
                                        ? () => _openPaymentModal(state)
                                        : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  disabledBackgroundColor:
                                      AppColors.surfElevated(context),
                                  disabledForegroundColor: AppColors.txtMuted(
                                    context,
                                  ),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.payments_rounded,
                                  size: 17,
                                ),
                                label: Text(
                                  !state.isAccountActive
                                      ? 'Suspendida'
                                      : (_resolvedDebt(state) <= 0
                                          ? 'Al día'
                                          : 'Amortizar'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filledTonal(
                              onPressed: () => _exportToPdf(state),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(46, 46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.picture_as_pdf_rounded,
                                size: 19,
                              ),
                              tooltip: 'Exportar PDF',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (isInitialSkeleton)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: _MobileMovementsSkeleton(),
                    ),
                  )
                else if (movements.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: _buildEmptyState(context, state, cubit),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final movement = movements[index];
                        final showDateLabel =
                            index == 0 ||
                            !_sameDay(
                              movement.createdAt,
                              movements[index - 1].createdAt,
                            );
                        return StaggeredReveal(
                          key: ValueKey('sm_mov_${movement.id}'),
                          index: index,
                          maxStaggerIndex: 8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showDateLabel) ...[
                                const SizedBox(height: 14),
                                DateDivider(date: movement.createdAt),
                                const SizedBox(height: 10),
                              ],
                              SupplierCreditMovementCard(
                                movement: movement,
                                onOpenPurchaseOrder: _openPurchaseOrderDetails,
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        );
                      }, childCount: movements.length),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (state.totalPages > 1)
          _buildPaginationBar(context: context, cubit: cubit, state: state),
      ],
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    SupplierCreditMovementsState state,
    SupplierCreditMovementsCubit cubit,
  ) {
    final hasFilters =
        state.dateFilter != MovementDateFilter.allTime ||
        state.typeFilter != 'ALL';
    return AppEmptyState(
      icon: Icons.receipt_long_outlined,
      title: 'Sin movimientos registrados',
      message:
          hasFilters
              ? 'No se encontraron movimientos con los filtros seleccionados.'
              : 'Esta línea de crédito aún no registra compras a crédito ni amortizaciones.',
      action:
          hasFilters
              ? FilledButton.tonal(
                onPressed: () {
                  cubit.setTypeFilter('ALL');
                  cubit.setDateFilter(MovementDateFilter.allTime);
                },
                child: const Text('Restablecer filtros'),
              )
              : (_canPay(state)
                  ? FilledButton.icon(
                    onPressed: () => _openPaymentModal(state),
                    icon: const Icon(Icons.payments_rounded, size: 18),
                    label: const Text('Registrar Amortización'),
                  )
                  : null),
    );
  }

  Widget _buildPaginationBar({
    required BuildContext context,
    required SupplierCreditMovementsCubit cubit,
    required SupplierCreditMovementsState state,
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
    final pageBlocks = AdminPageBlocks(
      currentPage: state.currentPage,
      totalPages: state.totalPages,
      totalItems: state.totalCount,
      itemsPerPage: state.pageSize,
      availableItemsPerPage: const [15, 25, 50],
      onItemsPerPageChanged: isWide ? cubit.setPageSize : null,
      itemName: 'movimientos',
      onPageChanged: cubit.setPage,
    );

    if (isWide) {
      return Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.brd(context)),
          boxShadow: AppColors.cardShadow(opacity: 0.025),
        ),
        child: pageBlocks,
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        border: Border(top: BorderSide(color: AppColors.brd(context))),
      ),
      child: SafeArea(top: false, child: pageBlocks),
    );
  }

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _MobileMovementsSkeleton extends StatelessWidget {
  const _MobileMovementsSkeleton();

  @override
  Widget build(BuildContext context) {
    final surf = AppColors.surf(context);
    final elev = AppColors.surfElevated(context);
    final brd = AppColors.brd(context);

    return Column(
      children: List.generate(4, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surf,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: brd),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: elev, shape: BoxShape.circle),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 140,
                      height: 14,
                      decoration: BoxDecoration(
                        color: elev,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 96,
                      height: 11,
                      decoration: BoxDecoration(
                        color: elev,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 68,
                height: 16,
                decoration: BoxDecoration(
                  color: elev,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
