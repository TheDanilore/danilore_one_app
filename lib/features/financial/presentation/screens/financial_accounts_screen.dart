import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/browser_url_sync.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_state.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/account_form_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts_tab.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movement_form_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/movements_tab.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/screen/financial_screen_header_actions.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/shifts_tab.dart';

/// Pantalla Principal de Cuentas y Tesorería Financiera (ERP)
///
/// Arquitectura Master-Detail responsiva:
/// - Desktop/Tablet: Panel izquierdo fijo con Cuentas (Master) + Panel derecho con Movimientos y Turnos (Detail).
/// - Móvil: Pestañas segmentadas (Cuentas, Movimientos, Turnos).
class FinancialAccountsScreen extends StatefulWidget {
  final String? initialTab;
  final String? initialAccountId;
  final String? initialMovementId;
  final String? initialShiftId;

  const FinancialAccountsScreen({
    super.key,
    this.initialTab,
    this.initialAccountId,
    this.initialMovementId,
    this.initialShiftId,
  });

  @override
  State<FinancialAccountsScreen> createState() =>
      _FinancialAccountsScreenState();
}

class _FinancialAccountsScreenState extends State<FinancialAccountsScreen>
    with TickerProviderStateMixin {
  late final TabController _mobileTabController;
  late final TabController _tabletTabController;
  final ValueNotifier<int> _mobileTabIndex = ValueNotifier<int>(0);
  final FocusNode _screenFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();

  late String _activeTabSlug;
  String? _activeAccountId;
  String? _openMovementId;
  String? _openShiftId;

  String _resolveInitialTabSlug() {
    if (widget.initialShiftId != null && widget.initialShiftId!.isNotEmpty) {
      return 'shifts';
    }
    if (widget.initialTab == 'shifts' ||
        widget.initialTab == 'accounts' ||
        widget.initialTab == 'movements') {
      return widget.initialTab!;
    }
    return 'movements';
  }

  @override
  void initState() {
    super.initState();
    _activeTabSlug = _resolveInitialTabSlug();
    _activeAccountId =
        (widget.initialAccountId != null && widget.initialAccountId!.isNotEmpty)
            ? widget.initialAccountId
            : null;

    final mobileInitial = switch (_activeTabSlug) {
      'accounts' => 0,
      'shifts' => 2,
      _ => 1,
    };
    final tabletInitial = _activeTabSlug == 'shifts' ? 1 : 0;

    _mobileTabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: mobileInitial,
    );
    _mobileTabIndex.value = mobileInitial;
    _mobileTabController.addListener(_onMobileTabChanged);

    _tabletTabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: tabletInitial,
    );
    _tabletTabController.addListener(_onTabletTabChanged);

    // Carga y revalidación coordinada (Zero-Shimmer, 1 RTT por módulo)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final accountsCubit = context.read<FinancialAccountsCubit>();
      final movementsCubit = context.read<AccountMovementsCubit>();
      final shiftsCubit = context.read<CashShiftsCubit>();
      final profileId = context.read<AuthCubit>().state.currentUser?.id;

      // Revalida respetando TTL corto de 45s (si ya expiró tras ventas POS, trae saldos nuevos)
      accountsCubit.fetchAccounts();
      if (_activeAccountId != null &&
          movementsCubit.filters.filterAccountId != _activeAccountId) {
        movementsCubit.setFilterAccount(_activeAccountId!);
      } else if (movementsCubit.state is AccountMovementsInitial ||
          movementsCubit.state is AccountMovementsError) {
        movementsCubit.fetchMovements(page: 0);
      }
      // Una sola llamada inicial (evita doble fetchShifts)
      shiftsCubit.initWithProfileFilter(profileId);
    });
  }

  void _syncBrowserUrl() {
    if (!mounted) return;
    final params = <String, String>{};
    if (_activeTabSlug != 'movements' ||
        _activeAccountId != null ||
        _openMovementId != null ||
        _openShiftId != null) {
      params['tab'] = _activeTabSlug;
    }
    if (_activeAccountId != null && _activeAccountId!.isNotEmpty) {
      params['accountId'] = _activeAccountId!;
    }
    if (_openMovementId != null && _openMovementId!.isNotEmpty) {
      params['movementId'] = _openMovementId!;
    }
    if (_openShiftId != null && _openShiftId!.isNotEmpty) {
      params['shiftId'] = _openShiftId!;
    }
    final location =
        params.isEmpty
            ? '/financial-accounts'
            : Uri(
              path: '/financial-accounts',
              queryParameters: params,
            ).toString();
    BrowserUrlSync.replace(context, location);
  }

  void _onMobileTabChanged() {
    if (_mobileTabIndex.value != _mobileTabController.index) {
      _mobileTabIndex.value = _mobileTabController.index;
    }
    if (!_mobileTabController.indexIsChanging) {
      final nextSlug = switch (_mobileTabController.index) {
        0 => 'accounts',
        2 => 'shifts',
        _ => 'movements',
      };
      if (nextSlug != _activeTabSlug) {
        _activeTabSlug = nextSlug;
        _syncBrowserUrl();
      }
    }
  }

  void _onTabletTabChanged() {
    if (_tabletTabController.indexIsChanging) return;
    final nextSlug = _tabletTabController.index == 1 ? 'shifts' : 'movements';
    if (nextSlug != _activeTabSlug) {
      _activeTabSlug = nextSlug;
      _syncBrowserUrl();
    }
  }

  @override
  void dispose() {
    _mobileTabController.removeListener(_onMobileTabChanged);
    _tabletTabController.removeListener(_onTabletTabChanged);
    _mobileTabIndex.dispose();
    _searchFocusNode.dispose();
    _screenFocusNode.dispose();
    _mobileTabController.dispose();
    _tabletTabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<FinancialAccountsCubit>().fetchAccounts(force: true),
      context.read<AccountMovementsCubit>().fetchMovements(page: 0),
      context.read<CashShiftsCubit>().fetchShifts(),
    ]);
  }

  String? _currentSelectedAccountId() {
    final filterId =
        context.read<AccountMovementsCubit>().filters.filterAccountId;
    return filterId == 'Todas' ? null : filterId;
  }

  void _onSelectAccount(FinancialAccountEntity account) {
    final movCubit = context.read<AccountMovementsCubit>();
    if (_currentSelectedAccountId() == account.id) {
      _activeAccountId = null;
      movCubit.setFilterAccount('Todas');
    } else {
      _activeAccountId = account.id;
      movCubit.setFilterAccount(account.id);
    }
    _syncBrowserUrl();
  }

  void _clearAccountFilter() {
    if (_currentSelectedAccountId() != null || _activeAccountId != null) {
      _activeAccountId = null;
      context.read<AccountMovementsCubit>().setFilterAccount('Todas');
      _syncBrowserUrl();
    }
  }

  Future<void> _openAccountForm() async {
    final res = await AccountFormSheet.show(context);
    if (res == true && mounted) {
      await context.read<FinancialAccountsCubit>().fetchAccounts(force: true);
    }
  }

  void _navigateToTab(int unifiedIndex) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    if (isMobile) {
      if (unifiedIndex >= 0 && unifiedIndex < _mobileTabController.length) {
        _mobileTabController.animateTo(unifiedIndex);
      }
    } else {
      if (unifiedIndex == 1) {
        _tabletTabController.animateTo(0);
      } else if (unifiedIndex == 2) {
        _tabletTabController.animateTo(1);
      }
    }
  }

  ({bool canManageAccounts, bool canCreateMovements}) _readPermissions() {
    final user = context.read<AuthCubit>().state.currentUser;
    return (
      canManageAccounts:
          user?.isAdmin == true ||
          (user?.hasPermission(AppPermissions.financialAccountsManage) ??
              false),
      canCreateMovements:
          user?.isAdmin == true ||
          (user?.hasPermission(AppPermissions.financialMovementsCreate) ??
              false),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusUtils.hasSystemModifier) return KeyEventResult.ignored;

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final isModifier = isAlt;
    final isTyping = FocusUtils.isInputFieldFocused(_searchFocusNode);

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (isTyping) {
        _searchFocusNode.unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
        _screenFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      if (_currentSelectedAccountId() != null) {
        _clearAccountFilter();
        return KeyEventResult.handled;
      }
    }

    if (isTyping) return KeyEventResult.ignored;

    final perms = _readPermissions();

    if (event.logicalKey == LogicalKeyboardKey.slash &&
        !isModifier &&
        !isShift) {
      _tabletTabController.animateTo(0);
      _mobileTabController.animateTo(1);
      _searchFocusNode.requestFocus();
      return KeyEventResult.handled;
    }

    if (perms.canCreateMovements &&
        ((event.logicalKey == LogicalKeyboardKey.keyN && !isModifier) ||
            (isModifier && event.logicalKey == LogicalKeyboardKey.keyN))) {
      MovementFormSheet.show(
        context,
        preselectedAccountId: _currentSelectedAccountId(),
      );
      return KeyEventResult.handled;
    }

    if (perms.canManageAccounts &&
        ((event.logicalKey == LogicalKeyboardKey.keyC && !isModifier) ||
            (isAlt && event.logicalKey == LogicalKeyboardKey.keyC))) {
      _openAccountForm();
      return KeyEventResult.handled;
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyR && !isModifier) ||
        (isModifier && event.logicalKey == LogicalKeyboardKey.keyR)) {
      _refreshAll();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.digit1 && !isModifier) {
      _navigateToTab(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit2 && !isModifier) {
      _navigateToTab(2);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit3 && !isModifier) {
      _navigateToTab(0);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.select<AuthCubit, ({bool canManage, bool canCreate})>(
      (cubit) {
        final user = cubit.state.currentUser;
        return (
          canManage:
              user?.isAdmin == true ||
              (user?.hasPermission(AppPermissions.financialAccountsManage) ??
                  false),
          canCreate:
              user?.isAdmin == true ||
              (user?.hasPermission(AppPermissions.financialMovementsCreate) ??
                  false),
        );
      },
    );

    return BlocListener<FinancialAccountsCubit, FinancialAccountsState>(
      listenWhen:
          (_, curr) =>
              curr is FinancialAccountsLoaded && curr.refreshError != null,
      listener: (context, state) {
        if (state is FinancialAccountsLoaded && state.refreshError != null) {
          AppSnackbar.show(
            context,
            message: state.refreshError!,
            type: SnackbarType.error,
          );
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isMobile = screenWidth < 768;
          final isDesktop = screenWidth >= 1100;

          return AdminLayout(
            title: 'Cuentas y Bancos',
            actions: FinancialHeaderActionsBuilder.build(
              context: context,
              isMobile: isMobile,
              canCreateMovements: perms.canCreate,
              canManageAccounts: perms.canManage,
              onRefresh: _refreshAll,
              onNewMovement:
                  () => MovementFormSheet.show(
                    context,
                    preselectedAccountId: _currentSelectedAccountId(),
                  ),
              onNewAccount: _openAccountForm,
            ),
            floatingActionButton:
                isMobile
                    ? _buildMobileFab(
                      canManageAccounts: perms.canManage,
                      canCreateMovements: perms.canCreate,
                    )
                    : null,
            body: Focus(
              focusNode: _screenFocusNode,
              autofocus: true,
              onKeyEvent: _handleKeyEvent,
              child:
                  isMobile
                      ? _buildMobileLayout()
                      : _buildDesktopLayout(isDesktop),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileFab({
    required bool canManageAccounts,
    required bool canCreateMovements,
  }) {
    return ValueListenableBuilder<int>(
      valueListenable: _mobileTabIndex,
      builder: (context, index, _) {
        Widget fab = const SizedBox.shrink(key: ValueKey('fab_none'));
        if (index == 0 && canManageAccounts) {
          fab = FloatingActionButton.extended(
            key: const ValueKey('mobile_fab_accounts'),
            heroTag: 'mobile_fab_accounts',
            onPressed: () {
              AppFeedbackService.mediumImpact();
              _openAccountForm();
            },
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text(
              'Nueva Cuenta',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        } else if (index == 1 && canCreateMovements) {
          fab = FloatingActionButton.extended(
            key: const ValueKey('mobile_fab_movements'),
            heroTag: 'mobile_fab_movements',
            onPressed: () {
              AppFeedbackService.mediumImpact();
              MovementFormSheet.show(
                context,
                preselectedAccountId: _currentSelectedAccountId(),
              );
            },
            backgroundColor: AppColors.teal,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text(
              'Registrar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeOutCubic,
          child: fab,
        );
      },
    );
  }

  Widget _buildMobileLayout() {
    final pillBg = AppColors.chipBg(context);
    final indicatorColor = AppColors.surf(context);
    final activeLabelColor = AppColors.tealText(context);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.brd(context)),
          ),
          child: TabBar(
            controller: _mobileTabController,
            onTap: (_) => AppFeedbackService.selectionClick(),
            indicator: BoxDecoration(
              color: indicatorColor,
              borderRadius: BorderRadius.circular(9),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: activeLabelColor,
            unselectedLabelColor: AppColors.txtSecondary(context),
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
            tabs: const [
              Tab(
                icon: Icon(Icons.account_balance_wallet_rounded, size: 16),
                text: 'Cuentas',
                iconMargin: EdgeInsets.only(bottom: 2),
                height: 42,
              ),
              Tab(
                icon: Icon(Icons.swap_horiz_rounded, size: 16),
                text: 'Movimientos',
                iconMargin: EdgeInsets.only(bottom: 2),
                height: 42,
              ),
              Tab(
                icon: Icon(Icons.point_of_sale_rounded, size: 16),
                text: 'Turnos',
                iconMargin: EdgeInsets.only(bottom: 2),
                height: 42,
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _mobileTabController,
            children: [
              BlocSelector<
                AccountMovementsCubit,
                AccountMovementsState,
                String?
              >(
                selector: (s) {
                  final id = switch (s) {
                    AccountMovementsLoaded(:final filters) =>
                      filters.filterAccountId,
                    AccountMovementsLoading(:final filters) =>
                      filters?.filterAccountId ?? 'Todas',
                    _ =>
                      context
                          .read<AccountMovementsCubit>()
                          .filters
                          .filterAccountId,
                  };
                  return id == 'Todas' ? null : id;
                },
                builder:
                    (context, selectedId) => AccountsTab(
                      showFab: false,
                      selectedAccountId: selectedId,
                      onSelectAccount: _onSelectAccount,
                    ),
              ),
              MovementsTab(
                showFab: false,
                onClearAccountFilter: _clearAccountFilter,
                searchFocusNode: _searchFocusNode,
                initialMovementId: widget.initialMovementId,
                onMovementOpened: (id) {
                  _openMovementId = id;
                  _syncBrowserUrl();
                },
                onMovementClosed: () {
                  if (_openMovementId != null) {
                    _openMovementId = null;
                    _syncBrowserUrl();
                  }
                },
              ),
              ShiftsTab(
                showOpenShiftButton: false,
                initialShiftId: widget.initialShiftId,
                onShiftOpened: (id) {
                  _openShiftId = id;
                  _syncBrowserUrl();
                },
                onShiftClosed: () {
                  if (_openShiftId != null) {
                    _openShiftId = null;
                    _syncBrowserUrl();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout(bool isDesktop) {
    final pillBg = AppColors.chipBg(context);
    final indicatorColor = AppColors.surf(context);
    final activeLabelColor = AppColors.tealText(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: isDesktop ? 380 : 340,
          child: BlocSelector<
            AccountMovementsCubit,
            AccountMovementsState,
            String?
          >(
            selector: (s) {
              final id = switch (s) {
                AccountMovementsLoaded(:final filters) =>
                  filters.filterAccountId,
                AccountMovementsLoading(:final filters) =>
                  filters?.filterAccountId ?? 'Todas',
                _ =>
                  context.read<AccountMovementsCubit>().filters.filterAccountId,
              };
              return id == 'Todas' ? null : id;
            },
            builder:
                (context, selectedId) => AccountsTab(
                  showFab: false,
                  selectedAccountId: selectedId,
                  onSelectAccount: _onSelectAccount,
                  onSelectAll: _clearAccountFilter,
                ),
          ),
        ),
        Container(width: 1, color: AppColors.brd(context)),
        Expanded(
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.brd(context)),
                      ),
                      child: TabBar(
                        controller: _tabletTabController,
                        onTap: (_) => AppFeedbackService.selectionClick(),
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        indicator: BoxDecoration(
                          color: indicatorColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: activeLabelColor,
                        unselectedLabelColor: AppColors.txtSecondary(context),
                        labelPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                        tabs: const [
                          Tab(
                            height: 36,
                            child: Tooltip(
                              message: 'Movimientos Recientes (1)',
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.swap_horiz_rounded, size: 16),
                                  SizedBox(width: 8),
                                  Text('Movimientos Recientes'),
                                ],
                              ),
                            ),
                          ),
                          Tab(
                            height: 36,
                            child: Tooltip(
                              message: 'Turnos de Caja (2)',
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.point_of_sale_rounded, size: 16),
                                  SizedBox(width: 8),
                                  Text('Turnos de Caja'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    BlocSelector<
                      AccountMovementsCubit,
                      AccountMovementsState,
                      String?
                    >(
                      selector: (s) {
                        final id = switch (s) {
                          AccountMovementsLoaded(:final filters) =>
                            filters.filterAccountId,
                          AccountMovementsLoading(:final filters) =>
                            filters?.filterAccountId ?? 'Todas',
                          _ =>
                            context
                                .read<AccountMovementsCubit>()
                                .filters
                                .filterAccountId,
                        };
                        return id == 'Todas' ? null : id;
                      },
                      builder: (context, selectedId) {
                        return AnimatedSize(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child:
                                selectedId == null
                                    ? const SizedBox.shrink()
                                    : Container(
                                      key: ValueKey(selectedId),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tealBg(context),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: AppColors.tealBorder(context),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.filter_alt_rounded,
                                            size: 13,
                                            color: activeLabelColor,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Filtro de cuenta activo',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: activeLabelColor,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            child: InkWell(
                                              onTap: () {
                                                AppFeedbackService.selectionClick();
                                                _clearAccountFilter();
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  2,
                                                ),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: 13,
                                                  color: activeLabelColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabletTabController,
                  children: [
                    MovementsTab(
                      showFab: false,
                      onClearAccountFilter: _clearAccountFilter,
                      searchFocusNode: _searchFocusNode,
                      initialMovementId: widget.initialMovementId,
                      onMovementOpened: (id) {
                        _openMovementId = id;
                        _syncBrowserUrl();
                      },
                      onMovementClosed: () {
                        if (_openMovementId != null) {
                          _openMovementId = null;
                          _syncBrowserUrl();
                        }
                      },
                    ),
                    ShiftsTab(
                      showOpenShiftButton: false,
                      initialShiftId: widget.initialShiftId,
                      onShiftOpened: (id) {
                        _openShiftId = id;
                        _syncBrowserUrl();
                      },
                      onShiftClosed: () {
                        if (_openShiftId != null) {
                          _openShiftId = null;
                          _syncBrowserUrl();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
