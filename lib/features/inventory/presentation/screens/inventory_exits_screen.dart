import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';
import 'package:danilore_one_app/core/widgets/admin_page_header.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/app_table_shimmer.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/features/inventory/data/utils/inventory_exits_pdf_generator.dart'
    deferred as pdf;
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exits/inventory_exits_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exits/inventory_exits_state.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_card.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_detail_sheet.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exit_draft_banner.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exits_bento_kpi_bar.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exits_error_view.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exits_keyboard_handler.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_exits/inventory_exits_table_view.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/kardex/kardex_skeleton.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';

class InventoryExitsScreen extends StatefulWidget {
  final String? targetExitId;

  const InventoryExitsScreen({super.key, this.targetExitId});

  @override
  State<InventoryExitsScreen> createState() => _InventoryExitsScreenState();
}

class _InventoryExitsScreenState extends State<InventoryExitsScreen> {
  final _scrollController = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _screenFocusNode = FocusNode();
  Timer? _searchDebounce;

  bool _hasDraft = false;
  bool _isTableView = true;
  bool _isSideSheetOpen = false;
  InventoryExitEntity? _selectedExit;
  String? _pendingTargetExitId;
  bool _isFetchingTargetExit = false;

  @override
  void initState() {
    super.initState();
    _pendingTargetExitId = widget.targetExitId;
    _checkDraft();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _screenFocusNode.requestFocus();
      final cubit = context.read<InventoryExitsCubit>();
      _searchCtrl.text = cubit.state.searchQuery;
      cubit.initLoad(forceRefresh: cubit.state.exits.isEmpty);
    });
  }

  @override
  void didUpdateWidget(covariant InventoryExitsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetExitId != oldWidget.targetExitId) {
      if (widget.targetExitId == null) {
        if (_selectedExit != null) {
          setState(() => _selectedExit = null);
        }
        return;
      }
      if (widget.targetExitId == _selectedExit?.id) {
        return;
      }
      _pendingTargetExitId = widget.targetExitId;
      final exits = context.read<InventoryExitsCubit>().state.exits;
      final isTablet = MediaQuery.sizeOf(context).width >= 640;
      _resolveTargetExit(exits, isTablet);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _screenFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkDraft() async {
    final has = await context.read<InventoryExitsCubit>().hasDraft();
    if (mounted && has != _hasDraft) {
      setState(() => _hasDraft = has);
    }
  }

  void _selectExit(InventoryExitEntity? exit, {bool updateUrl = true}) {
    setState(() => _selectedExit = exit);

    if (updateUrl && mounted) {
      final isTablet = MediaQuery.sizeOf(context).width >= 640;
      if (isTablet) {
        if (exit != null) {
          context.replace('/inventory-exits?selectedId=${exit.id}');
        } else {
          context.replace('/inventory-exits');
        }
      }
    }
  }

  void _resolveTargetExit(List<InventoryExitEntity> exits, bool isTablet) {
    final targetId = _pendingTargetExitId;
    if (targetId == null) return;

    final foundIndex = exits.indexWhere((e) => e.id == targetId);
    if (foundIndex != -1) {
      _pendingTargetExitId = null;
      _selectExit(exits[foundIndex], updateUrl: isTablet);
      if (!isTablet || _isTableView) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedExit != null) {
            _openDetailSheet(_selectedExit!);
          }
        });
      }
    } else {
      _pendingTargetExitId = null;
      _fetchAndSelectExit(targetId, isTablet);
    }
  }

  Future<void> _fetchAndSelectExit(String targetId, bool isTablet) async {
    if (_isFetchingTargetExit) return;
    _isFetchingTargetExit = true;

    final result = await context.read<InventoryExitsCubit>().fetchExitById(
      targetId,
    );
    if (!mounted) {
      _isFetchingTargetExit = false;
      return;
    }

    setState(() => _isFetchingTargetExit = false);

    result.fold(
      (failure) {
        AppSnackbar.show(
          context,
          message: failure.message,
          type: SnackbarType.error,
        );
      },
      (exit) {
        if (exit == null) {
          AppSnackbar.show(
            context,
            message: 'No se pudo encontrar la salida de inventario asociada.',
            type: SnackbarType.error,
          );
          return;
        }
        _selectExit(exit, updateUrl: isTablet);
        if (!isTablet || _isTableView) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedExit != null) {
              _openDetailSheet(_selectedExit!);
            }
          });
        }
      },
    );
  }

  Future<void> _onNewExit() async {
    final result = await context.push('/inventory-exits/form');
    if (!mounted) return;
    await _checkDraft();
    if (result == true && mounted) {
      await context.read<InventoryExitsCubit>().markDirtyAndReload();
    }
  }

  Future<void> _openDetailSheet(InventoryExitEntity exit) async {
    if (!mounted || _isSideSheetOpen) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _isSideSheetOpen = true;
    _selectExit(exit, updateUrl: true);

    final cubit = context.read<InventoryExitsCubit>();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = screenWidth >= 1440 ? 660.0 : 610.0;

    await AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: drawerWidth,
      barrierLabel: 'Cerrar detalle de salida',
      builder: (dialogContext) {
        return InventoryExitDetailSheet(
          exitData: exit,
          isBottomSheet: !AdaptiveDetailSheet.isSideSheet(dialogContext),
          loadItems: () => cubit.loadExitItems(exit.id),
        );
      },
    );

    _isSideSheetOpen = false;
    if (mounted && _isTableView) {
      _selectExit(null, updateUrl: true);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final cubit = context.read<InventoryExitsCubit>();
    return InventoryExitsKeyboardHandler.handle(
      event: event,
      searchFocusNode: _searchFocusNode,
      screenFocusNode: _screenFocusNode,
      searchController: _searchCtrl,
      exits: cubit.state.exits,
      selectedExit: _selectedExit,
      onNewExit: _onNewExit,
      onRefresh: () {
        cubit.loadExits(isRefresh: true);
        AppSnackbar.show(
          context,
          message: 'Actualizando historial de salidas...',
          type: SnackbarType.info,
        );
      },
      onToggleView: () => setState(() => _isTableView = !_isTableView),
      onClearSelection: () => setState(() => _selectedExit = null),
      onSelectExit: (e) => _selectExit(e, updateUrl: true),
      onOpenExit: _openDetailSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopOrTablet = MediaQuery.sizeOf(context).width >= 640;
    final cubit = context.read<InventoryExitsCubit>();

    return BlocListener<InventoryExitsCubit, InventoryExitsState>(
      listener: (context, state) {
        if (state.errorMessage != null &&
            !state.isLoading &&
            state.exits.isNotEmpty) {
          AppSnackbar.show(
            context,
            message: state.errorMessage!,
            type: SnackbarType.error,
          );
        }
        if (_pendingTargetExitId != null && !state.isLoading) {
          _resolveTargetExit(state.exits, isDesktopOrTablet);
        }
      },
      child: AdminLayout(
        title: 'Salidas de Inventario',
        onSettingsSelected: (val) async {
          if (val != 'pdf') return;
          final state = cubit.state;
          if (state.exits.isNotEmpty) {
            final startDate = state.startDate;
            final endDate = state.endDate;
            final selectedRange =
                (startDate != null && endDate != null)
                    ? DateTimeRange(start: startDate, end: endDate)
                    : null;
            await pdf.loadLibrary();
            await pdf.InventoryExitsPdfGenerator.shareReport(
              exits: state.exits,
              dateRange: selectedRange,
            );
          }
        },
        actions:
            isDesktopOrTablet
                ? null
                : [
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Actualizar salidas',
                    onPressed: () => cubit.loadExits(isRefresh: true),
                  ),
                ],
        floatingActionButton:
            !isDesktopOrTablet
                ? FloatingActionButton.extended(
                  onPressed: _onNewExit,
                  icon: Icon(
                    _hasDraft
                        ? Icons.edit_note_rounded
                        : Icons.remove_circle_outline_rounded,
                  ),
                  label: Text(
                    _hasDraft ? 'Borrador' : 'Nueva Salida',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  backgroundColor:
                      _hasDraft ? const Color(0xFFF59E0B) : AppColors.primary,
                  foregroundColor: Colors.white,
                )
                : null,
        body: Focus(
          focusNode: _screenFocusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTablet = constraints.maxWidth >= 640;

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => cubit.loadExits(isRefresh: true),
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: AdminPageHeader(
                        title: 'Salidas de Inventario',
                        subtitle:
                            'Gestiona las salidas de inventario, mermas, consumo interno y ajustes',
                        isDesktop: isDesktopOrTablet,
                        actions: [
                          AdminHeaderButton.primary(
                            label:
                                _hasDraft
                                    ? 'Continuar Borrador'
                                    : 'Nueva Salida',
                            icon:
                                _hasDraft
                                    ? Icons.edit_note_rounded
                                    : Icons.remove_circle_outline_rounded,
                            tooltip:
                                _hasDraft
                                    ? 'Continuar salida (Atajo: N)'
                                    : 'Nueva salida (Atajo: N)',
                            onPressed: _onNewExit,
                          ),
                        ],
                      ),
                    ),
                    if (_hasDraft)
                      SliverToBoxAdapter(
                        child: InventoryExitDraftBanner(onContinue: _onNewExit),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: BlocSelector<
                          InventoryExitsCubit,
                          InventoryExitsState,
                          ({
                            int count,
                            int totalCount,
                            double totalCost,
                            int totalUnits,
                            String warehouseName,
                          })
                        >(
                          selector:
                              (s) => (
                                count: s.exits.length,
                                totalCount: s.totalRecords,
                                totalCost: s.totalCost,
                                totalUnits: s.totalUnits,
                                warehouseName: s.warehouseFilter,
                              ),
                          builder: (context, data) {
                            return InventoryExitsBentoKpiBar(
                              count: data.count,
                              totalCount: data.totalCount,
                              totalCost: data.totalCost,
                              totalUnits: data.totalUnits,
                              warehouseName: data.warehouseName,
                              isDesktop: isTablet,
                            );
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: BlocSelector<
                        InventoryExitsCubit,
                        InventoryExitsState,
                        ({
                          String warehouseFilter,
                          List<String> availableWarehouses,
                          DateTime? startDate,
                          DateTime? endDate,
                        })
                      >(
                        selector:
                            (s) => (
                              warehouseFilter: s.warehouseFilter,
                              availableWarehouses: s.availableWarehouses,
                              startDate: s.startDate,
                              endDate: s.endDate,
                            ),
                        builder: (context, filters) {
                          return AdminProToolbar(
                            isDesktop: isTablet,
                            searchController: _searchCtrl,
                            searchFocusNode: _searchFocusNode,
                            searchHint: 'Buscar motivo, almacén o notas...',
                            onSearchChanged: (v) {
                              _searchDebounce?.cancel();
                              _searchDebounce = Timer(
                                const Duration(milliseconds: 300),
                                () {
                                  if (mounted) {
                                    cubit.updateSearch(v);
                                  }
                                },
                              );
                            },
                            onClearSearch: () {
                              _searchDebounce?.cancel();
                              _searchCtrl.clear();
                              cubit.updateSearch('');
                            },
                            filterGroups: [
                              AdminFilterGroup<String>(
                                title: 'Almacén',
                                icon: Icons.storefront_rounded,
                                selected: filters.warehouseFilter,
                                defaultValue: 'Todos',
                                onSelected: cubit.updateWarehouse,
                                options: [
                                  for (final w in filters.availableWarehouses)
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
                                dateRange:
                                    filters.startDate != null &&
                                            filters.endDate != null
                                        ? DateTimeRange(
                                          start: filters.startDate!,
                                          end: filters.endDate!,
                                        )
                                        : null,
                                onDateRangeSelected: (picked) {
                                  cubit.updateDateRange(
                                    picked.start,
                                    picked.end,
                                  );
                                },
                                onClear:
                                    () => cubit.updateDateRange(null, null),
                              ),
                            ],
                            activeFiltersCount:
                                (filters.startDate != null &&
                                        filters.endDate != null
                                    ? 1
                                    : 0) +
                                (filters.warehouseFilter != 'Todos' &&
                                        filters.warehouseFilter != 'TODOS'
                                    ? 1
                                    : 0),
                            onClearFilters: cubit.clearFilters,
                            viewToggleConfig: AdminProViewToggleConfig(
                              isTableView: _isTableView,
                              onToggleTableView:
                                  (val) => setState(() => _isTableView = val),
                            ),
                            onRefresh: () => cubit.loadExits(isRefresh: true),
                          );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: BlocSelector<
                        InventoryExitsCubit,
                        InventoryExitsState,
                        ({
                          List<InventoryExitEntity> exits,
                          bool isLoading,
                          String? errorMessage,
                          String sortBy,
                          bool sortAscending,
                          bool hasFilters,
                        })
                      >(
                        selector:
                            (s) => (
                              exits: s.exits,
                              isLoading: s.isLoading,
                              errorMessage: s.errorMessage,
                              sortBy: s.sortBy,
                              sortAscending: s.sortAscending,
                              hasFilters:
                                  s.searchQuery.isNotEmpty ||
                                  s.startDate != null ||
                                  s.endDate != null ||
                                  (s.warehouseFilter != 'Todos' &&
                                      s.warehouseFilter != 'TODOS'),
                            ),
                        builder: (context, data) {
                          return _buildMainContentSliver(
                            context: context,
                            cubit: cubit,
                            exits: data.exits,
                            isLoading: data.isLoading,
                            errorMessage: data.errorMessage,
                            sortBy: data.sortBy,
                            sortAscending: data.sortAscending,
                            hasFilters: data.hasFilters,
                            isTablet: isTablet,
                          );
                        },
                      ),
                    ),
                    BlocSelector<
                      InventoryExitsCubit,
                      InventoryExitsState,
                      ({
                        int currentPage,
                        int totalPages,
                        int totalRecords,
                        bool hasExits,
                      })
                    >(
                      selector:
                          (s) => (
                            currentPage: s.currentPage,
                            totalPages: s.totalPages,
                            totalRecords: s.totalRecords,
                            hasExits: s.exits.isNotEmpty,
                          ),
                      builder: (context, pData) {
                        if (!pData.hasExits) {
                          return const SliverToBoxAdapter(
                            child: SizedBox(height: 24),
                          );
                        }
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppColors.cardShadow(opacity: 0.03),
                              ),
                              child: AdminPageBlocks(
                                currentPage: pData.currentPage,
                                totalPages: pData.totalPages,
                                onPageChanged: cubit.changePage,
                                totalItems: pData.totalRecords,
                                itemName: 'salidas',
                              ),
                            ),
                          ),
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

  Widget _buildMainContentSliver({
    required BuildContext context,
    required InventoryExitsCubit cubit,
    required List<InventoryExitEntity> exits,
    required bool isLoading,
    required String? errorMessage,
    required String sortBy,
    required bool sortAscending,
    required bool hasFilters,
    required bool isTablet,
  }) {
    if (isLoading && exits.isEmpty) {
      if (_isTableView && isTablet) {
        return const SliverToBoxAdapter(child: AppTableShimmer());
      }
      return const SliverToBoxAdapter(child: KardexSkeleton());
    }

    if (errorMessage != null && exits.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: InventoryExitsErrorView(
          message: errorMessage,
          onRetry: () => cubit.loadExits(isRefresh: true),
        ),
      );
    }

    if (exits.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          key: const ValueKey('empty_state'),
          icon: Icons.inventory_2_outlined,
          title: 'Sin Resultados',
          message:
              hasFilters
                  ? 'Sin resultados para los filtros aplicados'
                  : 'No hay salidas registradas',
        ),
      );
    }

    if (_isTableView && isTablet) {
      return SliverToBoxAdapter(
        child: InventoryExitsTableView(
          exits: exits,
          selectedExit: _selectedExit,
          onSelectExit: _openDetailSheet,
          onRefresh: () => cubit.loadExits(isRefresh: true),
          sortColumnId: sortBy,
          isSortAscending: sortAscending,
          onSort: (colId, isAsc) => cubit.setSort(colId, isAsc),
        ),
      );
    }

    if (isTablet) {
      return SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 440,
          mainAxisExtent: 170,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        delegate: SliverChildBuilderDelegate((context, i) {
          final exit = exits[i];
          return InventoryExitCard(
            exitData: exit,
            isSelected: _selectedExit?.id == exit.id,
            onTap: () => _openDetailSheet(exit),
          );
        }, childCount: exits.length),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, i) {
        final exit = exits[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InventoryExitCard(
            exitData: exit,
            isSelected: false,
            onTap: () => _openDetailSheet(exit),
          ),
        );
      }, childCount: exits.length),
    );
  }
}
