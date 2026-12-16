import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/browser_url_sync.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_entity.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/credit_movements/customer_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/credit_movements/customer_credit_movements_state.dart';
import 'package:danilore_one_app/features/customers/presentation/utils/customer_credit_report_launcher.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/customer_movements_responsive_views.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_data_table.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_skeleton.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_summary_header.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/customer_credits/customer_credit_payment_sheet.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_detail_sheet.dart';

class CustomerCreditMovementsScreen extends StatelessWidget {
  final String creditId;
  final String customerName;
  final double currentDebt;
  final double creditLimit;
  final String customerId;
  final String? initialOrderId;

  const CustomerCreditMovementsScreen({
    super.key,
    required this.creditId,
    required this.customerName,
    this.currentDebt = 0.0,
    this.creditLimit = 0.0,
    this.customerId = '',
    this.initialOrderId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (_) =>
              sl<CustomerCreditMovementsCubit>()..init(
                creditId: creditId,
                customerName: customerName,
                currentDebt: currentDebt,
                creditLimit: creditLimit,
                customerId: customerId,
              ),
      child: _CustomerCreditMovementsScreenContent(
        creditId: creditId,
        customerName: customerName,
        currentDebt: currentDebt,
        creditLimit: creditLimit,
        customerId: customerId,
        initialOrderId: initialOrderId,
      ),
    );
  }
}

class _CustomerCreditMovementsScreenContent extends StatefulWidget {
  final String creditId;
  final String customerName;
  final double currentDebt;
  final double creditLimit;
  final String customerId;
  final String? initialOrderId;

  const _CustomerCreditMovementsScreenContent({
    required this.creditId,
    required this.customerName,
    required this.currentDebt,
    required this.creditLimit,
    required this.customerId,
    this.initialOrderId,
  });

  @override
  State<_CustomerCreditMovementsScreenContent> createState() =>
      _CustomerCreditMovementsScreenContentState();
}

class _CustomerCreditMovementsScreenContentState
    extends State<_CustomerCreditMovementsScreenContent> {
  bool _isOrderSheetOpen = false;

  @override
  void initState() {
    super.initState();
    final initialOrderId = widget.initialOrderId;
    if (initialOrderId != null && initialOrderId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openOrderDetails(initialOrderId, updateUrl: false);
        }
      });
    }
  }

  void _openPaymentModal() {
    final cubit = context.read<CustomerCreditMovementsCubit>();
    final st = cubit.state;
    if (!st.isAccountActive || st.currentDebt <= 0) return;

    final resolvedCustomerId =
        st.customerId.isNotEmpty ? st.customerId : widget.customerId;
    final resolvedCustomerName =
        st.customerName.trim().isNotEmpty
            ? st.customerName
            : widget.customerName;

    final creditEntity = CustomerCreditEntity(
      id: widget.creditId,
      customerRecordId: resolvedCustomerId,
      profileId: resolvedCustomerId,
      customerName: resolvedCustomerName,
      currentDebt: st.currentDebt,
      creditLimit: st.creditLimit,
      isActive: st.isAccountActive,
    );

    CustomerCreditPaymentSheet.show(
      context,
      account: creditEntity,
      onSaved: () => cubit.loadData(forceRefresh: true),
      onSavePayment: (
        amount,
        accountId,
        orderId,
        notes,
        shiftId,
        idempotencyKey,
      ) async {
        await cubit.registerPayment(
          amount: amount,
          accountId: accountId,
          orderId: orderId,
          notes: notes,
          shiftId: shiftId,
          idempotencyKey: idempotencyKey,
        );
      },
    );
  }

  void _exportToPdf() {
    final state = context.read<CustomerCreditMovementsCubit>().state;
    final resolvedName =
        state.customerName.trim().isNotEmpty
            ? state.customerName
            : (widget.customerName.trim().isNotEmpty
                ? widget.customerName
                : 'Cliente');
    final resolvedCustomerId =
        state.customerId.isNotEmpty ? state.customerId : widget.customerId;
    CustomerCreditReportLauncher.show(
      context,
      creditId: widget.creditId,
      customerId: resolvedCustomerId,
      customerName: resolvedName,
      currentDebt: state.currentDebt,
      totalCharged: state.totalCharged,
      totalPaid: state.totalPaid,
      initialMovements: state.movements,
    );
  }

  void _openOrderDetails(String orderId, {bool updateUrl = true}) async {
    if (_isOrderSheetOpen) return;
    _isOrderSheetOpen = true;
    final result = await sl<OrdersRepository>().getOrderById(orderId);
    if (!mounted) {
      _isOrderSheetOpen = false;
      return;
    }
    final cubit = context.read<CustomerCreditMovementsCubit>();
    final basePath = '/customer-credit-movements/${widget.creditId}';

    await result.fold<Future<void>>(
      (failure) async {
        _isOrderSheetOpen = false;
        AppSnackbar.show(
          context,
          message: 'No se pudo cargar el pedido.',
          type: SnackbarType.error,
        );
      },
      (order) async {
        if (updateUrl) {
          BrowserUrlSync.replace(context, '$basePath?orderId=${order.id}');
        }
        await AdaptiveDetailSheet.show<void>(
          context,
          desktopWidth: 560,
          tabletMaxWidth: 600,
          enableGlassmorphism: true,
          builder:
              (_) => OrderDetailSheet(
                order: order,
                onOrderUpdated: (_) {
                  if (mounted) cubit.loadData(forceRefresh: true);
                },
              ),
        );
        _isOrderSheetOpen = false;
        if (mounted) {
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
    final cubit = context.read<CustomerCreditMovementsCubit>();

    if (!isAlt && key == LogicalKeyboardKey.keyA) {
      _openPaymentModal();
      return KeyEventResult.handled;
    }
    if ((!isAlt && key == LogicalKeyboardKey.keyE) ||
        (isAlt && key == LogicalKeyboardKey.keyP)) {
      _exportToPdf();
      return KeyEventResult.handled;
    }
    if (isAlt) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.keyR && !cubit.state.isRevalidating) {
      cubit.loadData(forceRefresh: true);
      AppSnackbar.show(
        context,
        message: 'Actualizando historial de movimientos...',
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
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandPrimary(context);
    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyShortcuts,
      child: BlocConsumer<
        CustomerCreditMovementsCubit,
        CustomerCreditMovementsState
      >(
        listenWhen:
            (previous, current) =>
                previous.isExporting != current.isExporting ||
                previous.exportSuccess != current.exportSuccess ||
                previous.error != current.error,
        listener: (context, state) {
          if (state.exportSuccess && !state.isExporting) {
            AppSnackbar.show(
              context,
              message: 'Estado de cuenta en PDF generado con éxito',
              type: SnackbarType.success,
            );
          } else if (state.error != null) {
            AppSnackbar.show(
              context,
              message: state.error!,
              type: SnackbarType.error,
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<CustomerCreditMovementsCubit>();

          return AdminLayout(
            title: 'Historial de Crédito',
            showBackButton: true,
            showDrawerButton: false,
            actions: [
              HoverShortcutTooltip(
                message: 'Refrescar datos',
                shortcut: 'R',
                child: IconButton(
                  icon:
                      state.isRevalidating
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
                      state.isRevalidating
                          ? null
                          : () {
                            HapticFeedback.selectionClick();
                            cubit.loadData(forceRefresh: true);
                          },
                ),
              ),
              HoverShortcutTooltip(
                message: 'Exportar PDF',
                shortcut: 'E',
                child: IconButton(
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _exportToPdf();
                  },
                ),
              ),
            ],
            body: Column(
              children: [
                // SWR: Barra de sincronización discreta de 2px en background (cero shimmer)
                if (state.isRevalidating)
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
                        return CustomerMovementsTabletView(
                          state: state,
                          cubit: cubit,
                          onOpenPaymentModal: _openPaymentModal,
                          onExportToPdf: _exportToPdf,
                          onOpenOrderDetails: _openOrderDetails,
                        );
                      }

                      return CustomerMovementsMobileView(
                        state: state,
                        cubit: cubit,
                        onOpenPaymentModal: _openPaymentModal,
                        onExportToPdf: _exportToPdf,
                        onOpenOrderDetails: _openOrderDetails,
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

  // ---------------------------------------------------------------------------
  // DESKTOP LAYOUT (>= 1050px)
  // ---------------------------------------------------------------------------
  Widget _buildDesktopLayout(
    BuildContext context,
    CustomerCreditMovementsState state,
    CustomerCreditMovementsCubit cubit,
  ) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final dangerTone = isDark ? AppColors.darkDangerText : AppColors.danger;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Panel Izquierdo: Active Financial Sidebar (360px)
        SizedBox(
          width: 360,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MovementsSummaryHeader(
                  customerName: state.customerName,
                  currentDebt: state.currentDebt,
                  creditLimit: state.creditLimit,
                  debtPercent: state.debtPercent,
                  totalCharged: state.totalCharged,
                  totalPaid: state.totalPaid,
                  isAccountActive: state.isAccountActive,
                  isLoading: state.isLoading,
                ),
                const SizedBox(height: 14),

                // Centro de Acciones Rápidas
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
                            !state.isAccountActive
                                ? 'Línea suspendida'
                                : (state.currentDebt <= 0
                                    ? 'Sin deuda pendiente'
                                    : 'Registrar pago o abono'),
                        shortcut:
                            state.isAccountActive && state.currentDebt > 0
                                ? 'A'
                                : null,
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed:
                                state.isAccountActive && state.currentDebt > 0
                                    ? _openPaymentModal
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
                              !state.isAccountActive
                                  ? 'Línea suspendida'
                                  : (state.currentDebt <= 0
                                      ? 'Sin deuda pendiente'
                                      : 'Registrar Abono'),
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
                            onPressed: _exportToPdf,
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

        // Panel Derecho: Toolbar + Data Table
        Expanded(
          child: Column(
            children: [
              MovementsFilterToolbar(
                typeFilter: state.typeFilter,
                dateFilter: state.dateFilter,
                totalCount: state.totalCount,
                chargeCount: state.chargeCount,
                paymentCount: state.paymentCount,
                onTypeFilterChanged: cubit.setTypeFilter,
                onDateFilterChanged: cubit.setDateFilter,
              ),

              // Contenedor Principal: Data Table o Estados
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => cubit.loadData(forceRefresh: true),
                  color: brand,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child:
                        // STALE-WHILE-REVALIDATE: Solo muestra esqueleto si no hay absolutamente ningún dato previo
                        state.isLoading && state.movements.isEmpty
                            ? const DesktopLedgerSkeleton(
                              key: ValueKey('ledger_skeleton'),
                            )
                            : state.movements.isEmpty
                            ? Center(
                              key: const ValueKey('ledger_empty'),
                              child: AppEmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'Sin movimientos registrados',
                                message:
                                    state.dateFilter != 'all' ||
                                            state.typeFilter != 'ALL'
                                        ? 'No se encontraron movimientos para los filtros seleccionados.'
                                        : 'Esta cuenta aún no presenta cargos ni abonos.',
                                action:
                                    state.dateFilter != 'all' ||
                                            state.typeFilter != 'ALL'
                                        ? FilledButton.tonal(
                                          onPressed: () {
                                            cubit.setTypeFilter('ALL');
                                            cubit.setDateFilter('all');
                                          },
                                          child: const Text(
                                            'Restablecer filtros',
                                          ),
                                        )
                                        : FilledButton.icon(
                                          onPressed: _openPaymentModal,
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('Registrar Abono'),
                                        ),
                              ),
                            )
                            : SingleChildScrollView(
                              key: ValueKey(
                                'ledger_${state.typeFilter}_${state.dateFilter}_${state.currentPage}',
                              ),
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(12, 4, 16, 16),
                              child: MovementsLedgerDataTable(
                                movements: state.movements,
                                onOpenOrder: _openOrderDetails,
                                onCopy: _copyToClipboard,
                              ),
                            ),
                  ),
                ),
              ),

              // Paginación Inferior
              if (state.totalPages > 1)
                CustomerMovementsPaginationBar(cubit: cubit, state: state),
            ],
          ),
        ),
      ],
    );
  }
}
