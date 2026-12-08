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
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_skeleton.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/purchases/data/models/purchase_order_model.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/purchase_orders_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/register_supplier_payment_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/utils/purchase_cache_sync_helper.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/purchase_orders/po_detail_sheet.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/summary_header.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_ledger_data_table.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_responsive_views.dart';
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
                        return SupplierMovementsTabletView(
                          state: state,
                          cubit: cubit,
                          summaryHeader: _buildSummaryHeader(state),
                          canPay: _canPay(state),
                          payLabel: _payLabel(state),
                          onOpenPaymentModal: () => _openPaymentModal(state),
                          onOpenPurchaseOrder: _openPurchaseOrderDetails,
                        );
                      }
                      return SupplierMovementsMobileView(
                        state: state,
                        cubit: cubit,
                        summaryHeader: _buildSummaryHeader(state),
                        canPay: _canPay(state),
                        resolvedDebt: _resolvedDebt(state),
                        onOpenPaymentModal: () => _openPaymentModal(state),
                        onExportToPdf: () => _exportToPdf(state),
                        onOpenPurchaseOrder: _openPurchaseOrderDetails,
                      );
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
                              child: SupplierMovementsEmptyState(
                                state: state,
                                cubit: cubit,
                                canPay: _canPay(state),
                                onOpenPaymentModal:
                                    () => _openPaymentModal(state),
                              ),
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
                SupplierMovementsPaginationBar(cubit: cubit, state: state),
            ],
          ),
        ),
      ],
    );
  }
}
