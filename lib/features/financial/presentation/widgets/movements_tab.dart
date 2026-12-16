import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_brand_helper.dart';
import 'package:danilore_one_app/features/financial/domain/utils/financial_currency_utils.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movement_detail_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_dashboard_summary.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_filter_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements/movements_skeleton.dart';

class MovementsTab extends StatefulWidget {
  final bool showFab;
  final VoidCallback? onClearAccountFilter;
  final FocusNode? searchFocusNode;
  final String? initialMovementId;
  final ValueChanged<String>? onMovementOpened;
  final VoidCallback? onMovementClosed;

  const MovementsTab({
    super.key,
    this.showFab = true,
    this.onClearAccountFilter,
    this.searchFocusNode,
    this.initialMovementId,
    this.onMovementOpened,
    this.onMovementClosed,
  });

  @override
  State<MovementsTab> createState() => _MovementsTabState();
}

class _MovementsTabState extends State<MovementsTab>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isFabExtended = ValueNotifier<bool>(true);
  late final TextEditingController _searchCtrl;
  bool _isTableView = true;
  final Set<Object> _selectedIds = {};

  int _lastCurrentPage = 0;
  int _lastTotalPages = 1;
  int? _lastTotalCount;
  String? _pendingMovementId;
  bool _isResolvingPendingMovement = false;

  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pendingMovementId = widget.initialMovementId;
    final initialSearch =
        context.read<AccountMovementsCubit>().filters.searchText;
    _searchCtrl = TextEditingController(text: initialSearch);
    _scrollController.addListener(_onScroll);
  }

  Future<void> _openMovementDetail(
    BuildContext context,
    AccountMovementEntity movement,
  ) async {
    widget.onMovementOpened?.call(movement.id);
    await MovementDetailSheet.show(context, movement: movement);
    if (mounted) widget.onMovementClosed?.call();
  }

  void _resolvePendingMovement(
    BuildContext context,
    List<AccountMovementEntity> movements,
    AccountMovementsState movState,
  ) {
    final pendingId = _pendingMovementId;
    if (pendingId == null || pendingId.isEmpty || _isResolvingPendingMovement) {
      return;
    }

    final match = movements.where((m) => m.id == pendingId).firstOrNull;
    if (match != null) {
      _pendingMovementId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openMovementDetail(context, match);
      });
      return;
    }

    if (movState is AccountMovementsLoaded) {
      _pendingMovementId = null;
      _isResolvingPendingMovement = true;
      final cubit = context.read<AccountMovementsCubit>();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final fetched = await cubit.getMovementById(pendingId);
          if (!mounted || fetched == null) return;
          await _openMovementDetail(this.context, fetched);
        } finally {
          _isResolvingPendingMovement = false;
        }
      });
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
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  MovementFilters _extractFilters(
    AccountMovementsState state,
    AccountMovementsCubit cubit,
  ) {
    return switch (state) {
      AccountMovementsLoaded(:final filters) => filters,
      AccountMovementsLoading(:final filters) => filters ?? cubit.filters,
      AccountMovementSaving(:final filters) => filters ?? cubit.filters,
      AccountMovementSaved(:final filters) => filters ?? cubit.filters,
      AccountMovementsError(:final filters) => filters ?? cubit.filters,
      AccountMovementSaveError(:final filters) => filters ?? cubit.filters,
      _ => cubit.filters,
    };
  }

  List<AdminTableColumn<AccountMovementEntity>> _buildColumns(
    BuildContext context,
  ) {
    return [
      AdminTableColumn<AccountMovementEntity>(
        id: 'date',
        label: 'FECHA Y HORA',
        fixedWidth: 148,
        exportValue: (m) => _dateFormat.format(m.createdAt.toLocal()),
        cellBuilder: (ctx, m) {
          return Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 13,
                color: AppColors.txtMuted(ctx),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _dateFormat.format(m.createdAt.toLocal()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.txtSecondary(ctx),
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      AdminTableColumn<AccountMovementEntity>(
        id: 'description',
        label: 'DESCRIPCIÓN / MOTIVO',
        flex: 3,
        exportValue: (m) => m.description,
        cellBuilder: (ctx, m) {
          return Text(
            m.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.txtPrimary(ctx),
            ),
          );
        },
      ),
      AdminTableColumn<AccountMovementEntity>(
        id: 'account',
        label: 'CUENTA',
        flex: 2,
        exportValue: (m) => m.accountName ?? 'Sin cuenta',
        cellBuilder: (ctx, m) {
          final accName = m.accountName ?? 'Sin cuenta';
          final brand = FinancialBrandHelper.getBrand(
            name: accName,
            type: m.accountType ?? 'CAJA',
          );
          return Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: brand.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  accName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.txtPrimary(ctx),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      AdminTableColumn<AccountMovementEntity>(
        id: 'type',
        label: 'TIPO',
        fixedWidth: 108,
        exportValue: (m) {
          if (m.movementType == 'INCOME') return 'Ingreso';
          if (m.movementType == 'EXPENSE') return 'Egreso';
          return 'Transferencia';
        },
        cellBuilder: (ctx, m) {
          final isIncome = m.movementType == 'INCOME';
          final isExpense = m.movementType == 'EXPENSE';
          final fg =
              isIncome
                  ? AppColors.tealText(ctx)
                  : (isExpense
                      ? AppColors.dangerText(ctx)
                      : AppColors.infoText(ctx));
          final bg =
              isIncome
                  ? AppColors.tealBg(ctx)
                  : (isExpense
                      ? AppColors.dangerBg(ctx)
                      : AppColors.infoText(ctx).withValues(alpha: 0.12));
          final label =
              isIncome ? 'Ingreso' : (isExpense ? 'Egreso' : 'Transfer.');

          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          );
        },
      ),
      AdminTableColumn<AccountMovementEntity>(
        id: 'user',
        label: 'USUARIO',
        fixedWidth: 112,
        exportValue: (m) => m.createdByName ?? 'Sistema',
        cellBuilder: (ctx, m) {
          return Text(
            m.createdByName?.split(' ').first ?? 'Sistema',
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
      AdminTableColumn<AccountMovementEntity>(
        id: 'amount',
        label: 'MONTO',
        fixedWidth: 138,
        alignment: Alignment.centerRight,
        exportValue: (m) {
          final isIncome = m.movementType == 'INCOME';
          final symbol = FinancialCurrencyUtils.formatSymbol(m.currencyCode);
          final formatted = FinancialCurrencyUtils.formatPlainNumber(
            m.amount.abs(),
          );
          if (m.amount == 0.0) return '$symbol 0.00';
          return '${isIncome ? '+' : '-'} $symbol $formatted';
        },
        cellBuilder: (ctx, m) {
          final isIncome = m.movementType == 'INCOME';
          final isZero = m.amount == 0.0;
          final symbol = FinancialCurrencyUtils.formatSymbol(m.currencyCode);
          final formatted = FinancialCurrencyUtils.formatPlainNumber(
            m.amount.abs(),
          );
          final label =
              isZero
                  ? '$symbol 0.00'
                  : '${isIncome ? '+' : '-'} $symbol $formatted';
          final color =
              isZero
                  ? AppColors.txtSecondary(ctx)
                  : (isIncome
                      ? AppColors.tealText(ctx)
                      : AppColors.dangerText(ctx));

          return Text(
            label,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: AppColors.tabularFigures,
            ),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final movCubit = context.read<AccountMovementsCubit>();
    final tealAccent = AppColors.tealText(context);

    final canCreateMovements = context.select<AuthCubit, bool>((cubit) {
      final user = cubit.state.currentUser;
      return user?.isAdmin == true ||
          (user?.hasPermission(AppPermissions.financialMovementsCreate) ??
              false);
    });

    final accounts = context
        .select<FinancialAccountsCubit, List<FinancialAccountEntity>>(
          (cubit) =>
              cubit.state is FinancialAccountsLoaded
                  ? (cubit.state as FinancialAccountsLoaded).accounts
                  : <FinancialAccountEntity>[],
        );

    return Stack(
      children: [
        Column(
          children: [
            // KPIs (rebuild aislado)
            BlocSelector<
              AccountMovementsCubit,
              AccountMovementsState,
              ({double income, double expense, String currency, bool isMixed})
            >(
              selector:
                  (s) => switch (s) {
                    AccountMovementsLoaded(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    AccountMovementsLoading(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    AccountMovementSaving(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    AccountMovementSaved(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    AccountMovementsError(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    AccountMovementSaveError(
                      :final totalIncome,
                      :final totalExpense,
                      :final currencyCode,
                      :final isMixedCurrency,
                    ) =>
                      (
                        income: totalIncome,
                        expense: totalExpense,
                        currency: currencyCode,
                        isMixed: isMixedCurrency,
                      ),
                    _ => (
                      income: 0.0,
                      expense: 0.0,
                      currency: 'PEN',
                      isMixed: false,
                    ),
                  },
              builder:
                  (context, kpi) => MovementsDashboardSummary(
                    totalIncome: kpi.income,
                    totalExpense: kpi.expense,
                    currencyCode: kpi.currency,
                    isMixedCurrency: kpi.isMixed,
                  ),
            ),

            // Toolbar Pro Unificado (Buscador + Filtro Tipo + Fechas + Toggle Tabla/Tarjetas)
            BlocSelector<
              AccountMovementsCubit,
              AccountMovementsState,
              MovementFilters
            >(
              selector: (s) => _extractFilters(s, movCubit),
              builder: (context, filters) {
                final effectiveType =
                    (filters.filterType == 'INCOME' ||
                            filters.filterType == 'EXPENSE')
                        ? filters.filterType
                        : 'Todos';

                final activeFiltersCount =
                    (effectiveType != 'Todos' ? 1 : 0) +
                    (filters.filterAccountId != 'Todas' ? 1 : 0) +
                    (filters.dateFrom != null ? 1 : 0);

                return AdminProToolbar(
                  searchController: _searchCtrl,
                  searchFocusNode: widget.searchFocusNode,
                  searchHint: 'Buscar movimientos...',
                  searchKeyHint: '/',
                  searchOnSubmitOnly: false,
                  enableKeyboardShortcuts: false,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  onSearchChanged: movCubit.setSearchText,
                  onClearSearch: () {
                    _searchCtrl.clear();
                    movCubit.setSearchText('');
                  },
                  activeFiltersCount: activeFiltersCount,
                  filterGroups: [
                    AdminFilterGroup<String>(
                      title: 'Tipo',
                      icon: Icons.swap_vert_rounded,
                      defaultValue: 'Todos',
                      selected: effectiveType,
                      options: const [
                        AdminFilterOption(
                          value: 'Todos',
                          label: 'Todos los tipos',
                        ),
                        AdminFilterOption(
                          value: 'INCOME',
                          label: 'Ingresos',
                          icon: Icons.arrow_downward_rounded,
                        ),
                        AdminFilterOption(
                          value: 'EXPENSE',
                          label: 'Egresos',
                          icon: Icons.arrow_upward_rounded,
                        ),
                      ],
                      onSelected: (v) {
                        AppFeedbackService.selectionClick();
                        movCubit.setFilterType(v);
                      },
                    ),
                  ],
                  mobileExtraFilters: [
                    DateFilterCalendar(
                      height: 40,
                      borderRadius: BorderRadius.circular(10),
                      dateRange:
                          filters.dateFrom != null && filters.dateTo != null
                              ? DateTimeRange(
                                start: filters.dateFrom!,
                                end: filters.dateTo!,
                              )
                              : null,
                      onDateRangeSelected: (picked) {
                        movCubit.setDateRange(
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
                      onClear: () => movCubit.setDateRange(null, null),
                    ),
                  ],
                  onOpenMobileFilters:
                      () => MovementsFilterSheet.show(
                        context: context,
                        movCubit: movCubit,
                        filters: filters,
                        accounts: accounts,
                      ),
                  viewToggleConfig: AdminProViewToggleConfig(
                    isTableView: _isTableView,
                    activeColor: tealAccent,
                    showOnMobile: false,
                    showOnTablet: true,
                    onToggleTableView: (isTable) {
                      AppFeedbackService.selectionClick();
                      setState(() => _isTableView = isTable);
                    },
                  ),
                );
              },
            ),

            // Chip indicador animado de filtro de cuenta
            BlocSelector<AccountMovementsCubit, AccountMovementsState, String>(
              selector:
                  (s) => switch (s) {
                    AccountMovementsLoaded(:final filters) =>
                      filters.filterAccountId,
                    AccountMovementsLoading(:final filters) =>
                      filters?.filterAccountId ??
                          movCubit.filters.filterAccountId,
                    _ => movCubit.filters.filterAccountId,
                  },
              builder: (context, filterAccountId) {
                final hasAccountFilter = filterAccountId != 'Todas';
                final accName =
                    accounts
                        .where((a) => a.id == filterAccountId)
                        .firstOrNull
                        ?.name ??
                    'Cuenta seleccionada';

                return AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child:
                        !hasAccountFilter
                            ? const SizedBox.shrink()
                            : Padding(
                              key: ValueKey(filterAccountId),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tealBg(context),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.tealBorder(context),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.filter_alt_outlined,
                                      size: 14,
                                      color: tealAccent,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Filtrando por: $accName',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: tealAccent,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () {
                                          AppFeedbackService.selectionClick();
                                          movCubit.setFilterAccount('Todas');
                                          widget.onClearAccountFilter?.call();
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Quitar',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: tealAccent,
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              Icon(
                                                Icons.close_rounded,
                                                size: 13,
                                                color: tealAccent,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                  ),
                );
              },
            ),

            // Tabla Pro Ejecutiva / Tarjetas Camaleónicas / Estados
            Expanded(
              child: BlocBuilder<AccountMovementsCubit, AccountMovementsState>(
                builder: (context, movState) {
                  if (movState is AccountMovementsLoaded) {
                    _lastCurrentPage = movState.currentPage;
                    _lastTotalPages = movState.totalPages;
                    _lastTotalCount = movState.totalCount;
                  }

                  final movements = switch (movState) {
                    AccountMovementsLoaded(:final movements) => movements,
                    AccountMovementsLoading(:final previousMovements) =>
                      previousMovements,
                    AccountMovementSaving(:final previousMovements) =>
                      previousMovements,
                    AccountMovementSaved(:final previousMovements) =>
                      previousMovements,
                    AccountMovementsError(:final previousMovements) =>
                      previousMovements,
                    AccountMovementSaveError(:final previousMovements) =>
                      previousMovements,
                    _ => <AccountMovementEntity>[],
                  };

                  _resolvePendingMovement(context, movements, movState);

                  if (movState is AccountMovementsError && movements.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.dangerText(context),
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              movState.message,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.txtPrimary(context),
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => movCubit.fetchMovements(),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.teal,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final isLoading = movState is AccountMovementsLoading;
                  if (isLoading && movements.isEmpty) {
                    return const MovementsSkeleton();
                  }

                  if (movements.isEmpty) {
                    final activeFilters = _extractFilters(movState, movCubit);
                    final hasAnyFilter =
                        activeFilters.filterType != 'Todos' ||
                        activeFilters.filterAccountId != 'Todas' ||
                        activeFilters.dateFrom != null ||
                        activeFilters.searchText.isNotEmpty;

                    return RefreshIndicator(
                      onRefresh: () => movCubit.fetchMovements(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 52),
                          AppEmptyState(
                            icon: Icons.sync_alt_rounded,
                            color: tealAccent,
                            title: 'Sin movimientos',
                            message:
                                hasAnyFilter
                                    ? 'No hay resultados con los filtros aplicados.'
                                    : 'No se encontraron movimientos financieros.',
                            action:
                                hasAnyFilter
                                    ? OutlinedButton.icon(
                                      onPressed: () {
                                        AppFeedbackService.selectionClick();
                                        _searchCtrl.clear();
                                        movCubit.clearAllFilters();
                                        widget.onClearAccountFilter?.call();
                                      },
                                      icon: const Icon(
                                        Icons.filter_alt_off_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Limpiar filtros'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: tealAccent,
                                        side: BorderSide(
                                          color: AppColors.tealBorder(context),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    )
                                    : null,
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => movCubit.fetchMovements(),
                    child: AdminProTable<AccountMovementEntity>(
                      items: movements,
                      columns: _buildColumns(context),
                      itemId: (m) => m.id,
                      selectedIds: _selectedIds,
                      onSelectionChanged:
                          (newSet) => setState(() {
                            _selectedIds
                              ..clear()
                              ..addAll(newSet);
                          }),
                      exportConfig:
                          const AdminTableExportConfig<AccountMovementEntity>(
                            title: 'Movimientos Financieros',
                            fileNamePrefix: 'movimientos_financieros',
                            sheetName: 'Movimientos',
                          ),
                      isLoading: isLoading,
                      verticalScroll: true,
                      scrollController: _scrollController,
                      minTableWidth: 820,
                      margin: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      forceCardLayout: !_isTableView,
                      onRowTap: (m) => _openMovementDetail(context, m),
                      mobileCardBuilder:
                          (ctx, m, _, _) => MovementsCard(
                            key: ValueKey(m.id),
                            movement: m,
                            onTap: () => _openMovementDetail(ctx, m),
                          ),
                      paginationConfig: AdminTablePaginationConfig(
                        currentPage: _lastCurrentPage + 1,
                        pageSize: movCubit.pageSize,
                        pageSizeOptions: const [15, 24, 50],
                        totalItems: _lastTotalCount,
                        totalPagesOverride: _lastTotalPages,
                        onPageChanged: (oneBasedPage) {
                          movCubit.setPage(oneBasedPage - 1);
                        },
                        onPageSizeChanged: (newSize) {
                          movCubit.setPageSize(newSize);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        if (widget.showFab && canCreateMovements)
          Positioned(
            bottom: 16,
            right: 16,
            child: BlocSelector<
              AccountMovementsCubit,
              AccountMovementsState,
              bool
            >(
              selector: (s) => s is AccountMovementsLoading,
              builder: (context, isLoading) {
                return FloatingActionButton.extended(
                  heroTag: 'fab_movements',
                  onPressed:
                      isLoading
                          ? null
                          : () {
                            AppFeedbackService.mediumImpact();
                            MovementFormSheet.show(context);
                          },
                  backgroundColor: AppColors.primary,
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: ValueListenableBuilder<bool>(
                    valueListenable: _isFabExtended,
                    builder: (context, isExtended, _) {
                      return AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        child:
                            isExtended
                                ? const Text(
                                  'Registrar',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                                : const SizedBox.shrink(),
                      );
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
