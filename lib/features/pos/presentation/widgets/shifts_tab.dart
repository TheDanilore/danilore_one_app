import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_state.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/close_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/open_shift_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shift_detail_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shifts/shift_card.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shifts/shifts_skeleton.dart';

export 'package:danilore_one_app/features/pos/presentation/widgets/shifts/shift_card.dart';

class ShiftsTab extends StatefulWidget {
  final bool showOpenShiftButton;
  final String? initialShiftId;
  final ValueChanged<String>? onShiftOpened;
  final VoidCallback? onShiftClosed;

  const ShiftsTab({
    super.key,
    this.showOpenShiftButton = true,
    this.initialShiftId,
    this.onShiftOpened,
    this.onShiftClosed,
  });

  @override
  State<ShiftsTab> createState() => _ShiftsTabState();
}

class _ShiftsTabState extends State<ShiftsTab> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isFabExtended = ValueNotifier<bool>(true);
  bool _isTableView = true;
  String? _closingShiftId;
  String? _pendingShiftId;
  final Set<Object> _selectedIds = {};

  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');

  @override
  void initState() {
    super.initState();
    _pendingShiftId = widget.initialShiftId;
    _scrollController.addListener(_onScroll);
  }

  Future<void> _openShiftDetail(
    BuildContext context,
    CashShiftsCubit cubit,
    CashShiftEntity shift, {
    bool watchUser = false,
  }) async {
    final canClose = _canCloseShift(
      _tryReadUser(context, watch: watchUser),
      shift,
    );
    widget.onShiftOpened?.call(shift.id);
    await ShiftDetailSheet.show(
      context,
      shift: shift,
      onRequestCloseShift:
          canClose ? () => _handleCloseShift(context, cubit, shift) : null,
    );
    if (mounted) widget.onShiftClosed?.call();
  }

  void _resolvePendingShift(
    BuildContext context,
    CashShiftsCubit cubit,
    CashShiftsState state,
  ) {
    final pendingId = _pendingShiftId;
    if (pendingId == null || pendingId.isEmpty) return;

    final match = state.shifts.where((s) => s.id == pendingId).firstOrNull;
    if (match != null) {
      _pendingShiftId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openShiftDetail(context, cubit, match);
      });
    } else if (!state.isLoading && state.shifts.isNotEmpty) {
      _pendingShiftId = null;
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset > 10 && _isFabExtended.value) {
      _isFabExtended.value = false;
    } else if (_scrollController.offset <= 10 && !_isFabExtended.value) {
      _isFabExtended.value = true;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _isFabExtended.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  AuthUserEntity? _tryReadUser(BuildContext context, {bool watch = false}) {
    try {
      return watch
          ? context.select((AuthCubit c) => c.state.currentUser)
          : context.read<AuthCubit>().state.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool _canCloseShift(AuthUserEntity? user, CashShiftEntity shift) {
    if (!shift.isOpen) return false;
    if (user == null) return true;
    if (!user.hasPermission(AppPermissions.posCashShiftClose) &&
        !user.hasPermission(AppPermissions.financialAccountsManage)) {
      return false;
    }
    if (user.isAdmin ||
        user.hasPermission(AppPermissions.financialAccountsManage) ||
        user.hasPermission(AppPermissions.warehousesViewAll)) {
      return true;
    }
    final shiftWarehouseId = shift.accountWarehouseId;
    if (shiftWarehouseId == null || user.warehouseId == null) return true;
    return shiftWarehouseId == user.warehouseId;
  }

  bool _canOpenShift(AuthUserEntity? user) {
    if (user == null) return true;
    return user.hasAnyPermission([
      AppPermissions.posCashShiftOpen,
      AppPermissions.financialAccountsManage,
    ]);
  }

  Future<void> _refreshFinancialContext(BuildContext context) async {
    if (!context.mounted) return;
    try {
      await context.read<FinancialAccountsCubit>().fetchAccounts(force: true);
    } catch (_) {}
    if (!context.mounted) return;
    try {
      await context.read<AccountMovementsCubit>().fetchMovements();
    } catch (_) {}
  }

  Future<void> _handleCloseShift(
    BuildContext context,
    CashShiftsCubit cubit,
    CashShiftEntity shift,
  ) async {
    if (_closingShiftId != null) return;
    final user = _tryReadUser(context);
    if (!_canCloseShift(user, shift)) return;

    final canViewTreasury =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.reportsFinancial,
          AppPermissions.financialAccountsManage,
        ]);
    final canWithdraw =
        user == null ||
        user.hasAnyPermission([
          AppPermissions.financialMovementsCreate,
          AppPermissions.financialAccountsManage,
        ]);

    setState(() => _closingShiftId = shift.id);
    try {
      final breakdown = await cubit.getShiftBreakdown(shift);
      final expected =
          breakdown?.expectedClosing ??
          await cubit.calcExpected(
            shift.id,
            shift.accountId ?? '',
            shift.openingAmount,
          );
      final destAccounts =
          canWithdraw
              ? await cubit.getTransferDestinationAccounts(
                shift.accountId ?? '',
              )
              : const <Map<String, dynamic>>[];
      if (context.mounted) {
        final closed = await CloseShiftSheet.show(
          context,
          shift: shift,
          expectedAmount: expected,
          breakdown: breakdown,
          destinationAccounts: destAccounts,
          canViewTreasury: canViewTreasury,
          canWithdraw: canWithdraw,
        );
        if (closed == true && context.mounted) {
          await _refreshFinancialContext(context);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _closingShiftId = null);
      }
    }
  }

  List<AdminTableColumn<CashShiftEntity>> _buildColumns(
    BuildContext context,
    CashShiftsCubit cubit,
  ) {
    return [
      AdminTableColumn<CashShiftEntity>(
        id: 'account',
        label: 'CAJA',
        flex: 2,
        exportValue: (s) => s.accountName ?? 'Caja',
        cellBuilder: (ctx, shift) {
          final isOpen = shift.isOpen;
          final dotColor =
              isOpen ? AppColors.successText(ctx) : AppColors.txtMuted(ctx);
          return Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  shift.accountName ?? 'Caja',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.txtPrimary(ctx),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'openedAt',
        label: 'APERTURA',
        fixedWidth: 138,
        exportValue: (s) => _dateFormat.format(s.openedAt.toLocal()),
        cellBuilder: (ctx, shift) {
          return Text(
            _dateFormat.format(shift.openedAt.toLocal()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.txtSecondary(ctx),
              fontFeatures: AppColors.tabularFigures,
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'closedAt',
        label: 'CIERRE',
        fixedWidth: 138,
        exportValue:
            (s) =>
                s.closedAt != null
                    ? _dateFormat.format(s.closedAt!.toLocal())
                    : 'En curso',
        cellBuilder: (ctx, shift) {
          final text =
              shift.closedAt != null
                  ? _dateFormat.format(shift.closedAt!.toLocal())
                  : 'En curso';
          return Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color:
                  shift.closedAt != null
                      ? AppColors.txtSecondary(ctx)
                      : AppColors.successText(ctx),
              fontFeatures:
                  shift.closedAt != null ? AppColors.tabularFigures : null,
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'user',
        label: 'USUARIO',
        fixedWidth: 110,
        exportValue: (s) => s.openedByName ?? 'Sistema',
        cellBuilder: (ctx, shift) {
          return Text(
            (shift.openedByName ?? 'Sistema').split(' ').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.txtSecondary(ctx),
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'status',
        label: 'ESTADO',
        fixedWidth: 96,
        exportValue: (s) => s.isOpen ? 'ABIERTO' : 'CERRADO',
        cellBuilder: (ctx, shift) {
          final isOpen = shift.isOpen;
          final fg =
              isOpen ? AppColors.successText(ctx) : AppColors.txtSecondary(ctx);
          final bg = isOpen ? AppColors.successBg(ctx) : AppColors.chipBg(ctx);
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isOpen ? 'ABIERTO' : 'CERRADO',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'openingAmount',
        label: 'INICIAL',
        fixedWidth: 112,
        alignment: Alignment.centerRight,
        exportValue: (s) => s.openingAmount.toStringAsFixed(2),
        cellBuilder: (ctx, shift) {
          return Text(
            FinancialCurrencyUtils.formatAmount(
              shift.openingAmount,
              currencyCode: 'PEN',
            ),
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.txtPrimary(ctx),
              fontFeatures: AppColors.tabularFigures,
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'actualAmount',
        label: 'CIERRE REAL',
        fixedWidth: 116,
        alignment: Alignment.centerRight,
        exportValue:
            (s) => s.isOpen ? '-' : (s.actualAmount ?? 0.0).toStringAsFixed(2),
        cellBuilder: (ctx, shift) {
          final text =
              shift.isOpen
                  ? '—'
                  : FinancialCurrencyUtils.formatAmount(
                    shift.actualAmount ?? 0.0,
                    currencyCode: 'PEN',
                  );
          return Text(
            text,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color:
                  shift.isOpen
                      ? AppColors.txtMuted(ctx)
                      : AppColors.txtPrimary(ctx),
              fontFeatures: AppColors.tabularFigures,
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'difference',
        label: 'DIFERENCIA',
        fixedWidth: 114,
        alignment: Alignment.centerRight,
        exportValue:
            (s) =>
                s.isOpen ? '-' : (s.differenceAmount ?? 0.0).toStringAsFixed(2),
        cellBuilder: (ctx, shift) {
          if (shift.isOpen) {
            return Text(
              '—',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.txtMuted(ctx),
              ),
            );
          }
          final diff = shift.differenceAmount ?? 0.0;
          final color =
              diff >= 0
                  ? AppColors.successText(ctx)
                  : AppColors.dangerText(ctx);
          return Text(
            FinancialCurrencyUtils.formatAmount(diff, currencyCode: 'PEN'),
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: AppColors.tabularFigures,
            ),
          );
        },
      ),
      AdminTableColumn<CashShiftEntity>(
        id: 'action',
        label: 'ACCIÓN',
        fixedWidth: 98,
        alignment: Alignment.centerRight,
        excludeFromExport: true,
        cellBuilder: (ctx, shift) {
          final user = _tryReadUser(ctx, watch: true);
          if (!shift.isOpen || !_canCloseShift(user, shift)) {
            return Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.txtMuted(ctx),
            );
          }
          final isClosing = _closingShiftId == shift.id;
          return Align(
            alignment: Alignment.centerRight,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: SizedBox(
                height: 28,
                child: FilledButton(
                  onPressed:
                      isClosing
                          ? null
                          : () => _handleCloseShift(ctx, cubit, shift),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child:
                      isClosing
                          ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Text(
                            'Cerrar',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                ),
              ),
            ),
          );
        },
      ),
    ];
  }

  Widget _buildToolbar(
    BuildContext context,
    CashShiftsCubit cubit,
    CashShiftsState state,
  ) {
    final surface = AppColors.surf(context);
    final border = AppColors.brd(context);
    final secondaryText = AppColors.txtSecondary(context);
    final successColor = AppColors.successText(context);
    final tealAccent = AppColors.tealText(context);
    final totalAll = state.totalOpenCount + state.totalClosedCount;
    final showViewToggle = MediaQuery.sizeOf(context).width >= 640;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _StatusChip(
                    label: 'Todos',
                    count: totalAll,
                    color: tealAccent,
                    selected: state.filterStatus == 'Todos',
                    onTap: () {
                      AppFeedbackService.selectionClick();
                      cubit.setFilterStatus('Todos');
                    },
                  ),
                  const SizedBox(width: 6),
                  _StatusChip(
                    label: 'Abiertos',
                    count: state.totalOpenCount,
                    color: successColor,
                    selected: state.filterStatus == 'OPEN',
                    onTap: () {
                      AppFeedbackService.selectionClick();
                      cubit.setFilterStatus(
                        state.filterStatus == 'OPEN' ? 'Todos' : 'OPEN',
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  _StatusChip(
                    label: 'Cerrados',
                    count: state.totalClosedCount,
                    color: secondaryText,
                    selected: state.filterStatus == 'CLOSED',
                    onTap: () {
                      AppFeedbackService.selectionClick();
                      cubit.setFilterStatus(
                        state.filterStatus == 'CLOSED' ? 'Todos' : 'CLOSED',
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Historial global de turnos',
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Material(
                color: AppColors.surfElevated(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: AppColors.brdSubtle(context)),
                ),
                child: InkWell(
                  onTap: () => context.go('/all-cash-shifts'),
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.manage_search_rounded,
                      size: 18,
                      color: secondaryText,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          DateFilterCalendar(
            dateRange:
                state.dateFrom != null && state.dateTo != null
                    ? DateTimeRange(start: state.dateFrom!, end: state.dateTo!)
                    : null,
            onDateRangeSelected: (picked) {
              cubit.setDateRange(
                picked.start,
                DateTime(
                  picked.end.year,
                  picked.end.month,
                  picked.end.day,
                  23,
                  59,
                  59,
                ),
              );
            },
            onClear: () => cubit.setDateRange(null, null),
          ),
          if (showViewToggle) ...[
            const SizedBox(width: 8),
            AdminProViewToggle(
              config: AdminProViewToggleConfig(
                isTableView: _isTableView,
                activeColor: tealAccent,
                showOnMobile: false,
                showOnTablet: true,
                onToggleTableView: (isTable) {
                  AppFeedbackService.selectionClick();
                  setState(() => _isTableView = isTable);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashShiftsCubit>();

    return BlocBuilder<CashShiftsCubit, CashShiftsState>(
      buildWhen:
          (p, c) =>
              p.shifts != c.shifts ||
              p.isLoading != c.isLoading ||
              p.filterStatus != c.filterStatus ||
              p.dateFrom != c.dateFrom ||
              p.dateTo != c.dateTo ||
              p.profileFilter != c.profileFilter ||
              p.totalOpenCount != c.totalOpenCount ||
              p.totalClosedCount != c.totalClosedCount ||
              p.currentPage != c.currentPage ||
              p.totalPages != c.totalPages ||
              p.totalCount != c.totalCount,
      builder: (context, state) {
        final shifts = state.shifts;
        final isLoading = state.isLoading;
        _resolvePendingShift(context, cubit, state);
        final showHiddenOpenNotice =
            state.filterStatus == 'CLOSED' && state.totalOpenCount > 0;
        final hasActiveFilter =
            state.filterStatus != 'Todos' || state.dateFrom != null;

        return Stack(
          children: [
            Column(
              children: [
                _buildToolbar(context, cubit, state),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child:
                      showHiddenOpenNotice
                          ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.successBg(context),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.successBorder(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.point_of_sale_rounded,
                                    size: 15,
                                    color: AppColors.successText(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.totalOpenCount == 1
                                          ? 'Hay 1 turno abierto actualmente'
                                          : 'Hay ${state.totalOpenCount} turnos abiertos actualmente',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.successText(context),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      AppFeedbackService.selectionClick();
                                      cubit.setFilterStatus('OPEN');
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.successText(
                                        context,
                                      ),
                                      minimumSize: const Size(0, 28),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    child: const Text(
                                      'Ver abiertos',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          : const SizedBox.shrink(),
                ),
                Expanded(
                  child:
                      isLoading && shifts.isEmpty
                          ? const ShiftsSkeleton()
                          : shifts.isEmpty
                          ? RefreshIndicator(
                            onRefresh: () async => cubit.fetchShifts(),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 52),
                                AppEmptyState(
                                  icon: Icons.store_rounded,
                                  color: AppColors.tealText(context),
                                  title: 'Sin turnos',
                                  message:
                                      hasActiveFilter
                                          ? 'No hay turnos registrados con los filtros aplicados.'
                                          : 'No hay turnos registrados en este período.',
                                  action:
                                      hasActiveFilter
                                          ? OutlinedButton.icon(
                                            onPressed: () {
                                              AppFeedbackService.selectionClick();
                                              cubit.clearAllFilters();
                                            },
                                            icon: const Icon(
                                              Icons.filter_alt_off_rounded,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Limpiar filtros',
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.tealText(context),
                                              side: BorderSide(
                                                color: AppColors.tealBorder(
                                                  context,
                                                ),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          )
                                          : null,
                                ),
                              ],
                            ),
                          )
                          : RefreshIndicator(
                            onRefresh: () async => cubit.fetchShifts(),
                            child: AdminProTable<CashShiftEntity>(
                              items: shifts,
                              columns: _buildColumns(context, cubit),
                              itemId: (s) => s.id,
                              selectedIds: _selectedIds,
                              onSelectionChanged:
                                  (newSet) => setState(() {
                                    _selectedIds
                                      ..clear()
                                      ..addAll(newSet);
                                  }),
                              exportConfig:
                                  const AdminTableExportConfig<CashShiftEntity>(
                                    title: 'Turnos de Caja',
                                    fileNamePrefix: 'turnos_caja',
                                    sheetName: 'Turnos Caja',
                                  ),
                              isLoading: isLoading,
                              verticalScroll: true,
                              scrollController: _scrollController,
                              minTableWidth: 960,
                              margin: EdgeInsets.fromLTRB(
                                16,
                                6,
                                16,
                                widget.showOpenShiftButton ? 84 : 16,
                              ),
                              forceCardLayout: !_isTableView,
                              onRowTap:
                                  (shift) =>
                                      _openShiftDetail(context, cubit, shift),
                              mobileCardBuilder: (ctx, shift, _, _) {
                                final canClose = _canCloseShift(
                                  _tryReadUser(ctx, watch: true),
                                  shift,
                                );
                                return ShiftCard(
                                  key: ValueKey(shift.id),
                                  shift: shift,
                                  onTap:
                                      () => _openShiftDetail(
                                        ctx,
                                        cubit,
                                        shift,
                                        watchUser: true,
                                      ),
                                  onClose:
                                      canClose
                                          ? () => _handleCloseShift(
                                            ctx,
                                            cubit,
                                            shift,
                                          )
                                          : null,
                                );
                              },
                              paginationConfig: AdminTablePaginationConfig(
                                currentPage: state.currentPage + 1,
                                pageSize: state.pageSize,
                                pageSizeOptions: const [15, 25, 50],
                                totalItems: state.totalCount,
                                totalPagesOverride: state.totalPages,
                                onPageChanged:
                                    (oneBasedPage) =>
                                        cubit.setPage(oneBasedPage - 1),
                                onPageSizeChanged: cubit.setPageSize,
                              ),
                            ),
                          ),
                ),
              ],
            ),
            if (widget.showOpenShiftButton &&
                _canOpenShift(_tryReadUser(context, watch: true)))
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton.extended(
                  heroTag: 'fab_shifts',
                  onPressed:
                      isLoading
                          ? null
                          : () async {
                            AppFeedbackService.mediumImpact();
                            final user = _tryReadUser(context);
                            final canAdjustBalance =
                                user == null ||
                                user.hasPermission(
                                  AppPermissions.financialAccountsManage,
                                );
                            final availableAccounts =
                                await cubit.getAvailableAccounts();
                            if (!context.mounted) return;
                            if (availableAccounts.isEmpty) {
                              AppSnackbar.show(
                                context,
                                message:
                                    'Todas las cajas tienen turnos abiertos',
                                type: SnackbarType.warning,
                              );
                              return;
                            }
                            final opened = await OpenShiftSheet.show(
                              context,
                              accounts: availableAccounts,
                              canAdjustBalance: canAdjustBalance,
                              showAccountBalance: true,
                            );
                            if (opened == true && context.mounted) {
                              await _refreshFinancialContext(context);
                            }
                          },
                  backgroundColor: AppColors.success,
                  icon: const Icon(
                    Icons.lock_open_rounded,
                    color: Colors.white,
                  ),
                  label: ValueListenableBuilder<bool>(
                    valueListenable: _isFabExtended,
                    builder: (context, isExtended, _) {
                      return AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        child:
                            isExtended
                                ? const Text(
                                  'Abrir turno',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                                : const SizedBox.shrink(),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surfElevated(context);
    final border = AppColors.brdSubtle(context);
    final secondaryText = AppColors.txtSecondary(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? color : border),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : secondaryText,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color:
                      selected ? color : secondaryText.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : secondaryText,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
