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
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_entries/inventory_entries_state.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_error_view.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_keyboard_handler.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_kpi_bar.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_skeleton.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entries_table_view.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_card.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_detail_sheet.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory_entries/inventory_entry_draft_banner.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_layout.dart';

/// Pantalla Ejecutiva y de Alto Rendimiento para el Historial de Entradas de Inventario.
class InventoryEntriesScreen extends StatefulWidget {
  final String? targetEntryId;

  const InventoryEntriesScreen({super.key, this.targetEntryId});

  @override
  State<InventoryEntriesScreen> createState() => _InventoryEntriesScreenState();
}

class _InventoryEntriesScreenState extends State<InventoryEntriesScreen> {
  final _scrollController = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _screenFocusNode = FocusNode();
  Timer? _searchDebounce;
  bool _hasDraft = false;
  bool _isTableView = true;
  bool _isSideSheetOpen = false;
  InventoryEntryEntity? _selectedEntry;
  String? _pendingTargetEntryId;
  bool _isFetchingTargetEntry = false;

  @override
  void initState() {
    super.initState();
    _pendingTargetEntryId = widget.targetEntryId;
    _checkDraft();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _screenFocusNode.requestFocus();
      context.read<InventoryEntriesCubit>().init();
    });
  }

  @override
  void didUpdateWidget(covariant InventoryEntriesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetEntryId != oldWidget.targetEntryId) {
      if (widget.targetEntryId == null) {
        if (_selectedEntry != null) {
          setState(() => _selectedEntry = null);
        }
        return;
      }
      if (widget.targetEntryId == _selectedEntry?.id) {
        return;
      }
      _pendingTargetEntryId = widget.targetEntryId;
      final state = context.read<InventoryEntriesCubit>().state;
      if (state is InventoryEntriesLoaded) {
        final isTablet = MediaQuery.sizeOf(context).width >= 640;
        _resolveTargetEntry(state.entries, isTablet);
      }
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
    final has = await context.read<InventoryEntriesCubit>().hasDraft();
    if (mounted && has != _hasDraft) {
      setState(() => _hasDraft = has);
    }
  }

  void _selectEntry(InventoryEntryEntity? entry, {bool updateUrl = true}) {
    setState(() => _selectedEntry = entry);

    if (updateUrl && mounted) {
      final isTablet = MediaQuery.sizeOf(context).width >= 640;
      if (isTablet) {
        if (entry != null) {
          context.replace('/inventory-entries?selectedId=${entry.id}');
        } else {
          context.replace('/inventory-entries');
        }
      }
    }
  }

  void _resolveTargetEntry(List<InventoryEntryEntity> entries, bool isTablet) {
    final targetId = _pendingTargetEntryId;
    if (targetId == null) return;

    final foundIndex = entries.indexWhere((e) => e.id == targetId);
    if (foundIndex != -1) {
      _pendingTargetEntryId = null;
      _selectEntry(entries[foundIndex], updateUrl: isTablet);
      if (!isTablet || _isTableView) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedEntry != null) {
            _openDetailSheet(_selectedEntry!);
          }
        });
      }
    } else {
      _pendingTargetEntryId = null;
      _fetchAndSelectEntry(targetId, isTablet);
    }
  }

  Future<void> _fetchAndSelectEntry(String targetId, bool isTablet) async {
    if (_isFetchingTargetEntry) return;
    _isFetchingTargetEntry = true;

    final result = await context.read<InventoryEntriesCubit>().fetchEntryById(
      targetId,
    );
    if (!mounted) {
      _isFetchingTargetEntry = false;
      return;
    }

    setState(() => _isFetchingTargetEntry = false);

    result.fold(
      (failure) {
        AppSnackbar.show(
          context,
          message: failure.message,
          type: SnackbarType.error,
        );
      },
      (entry) {
        if (entry == null) {
          AppSnackbar.show(
            context,
            message: 'No se pudo encontrar la entrada de inventario asociada.',
            type: SnackbarType.error,
          );
          return;
        }
        _selectEntry(entry, updateUrl: isTablet);
        if (!isTablet || _isTableView) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedEntry != null) {
              _openDetailSheet(_selectedEntry!);
            }
          });
        }
      },
    );
  }

  Future<void> _onNewEntry() async {
    final result = await context.push('/inventory-entries/form');
    if (!mounted) return;
    await _checkDraft();
    if (result == true && mounted) {
      await context.read<InventoryEntriesCubit>().loadEntries(page: 0);
    }
  }

  Future<void> _openDetailSheet(InventoryEntryEntity entry) async {
    if (!mounted || _isSideSheetOpen) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _isSideSheetOpen = true;
    _selectEntry(entry, updateUrl: true);

    final cubit = context.read<InventoryEntriesCubit>();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = screenWidth >= 1440 ? 660.0 : 610.0;

    await AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: drawerWidth,
      barrierLabel: 'Cerrar detalle de entrada',
      builder: (dialogContext) {
        return InventoryEntryDetailSheet(
          entry: entry,
          isBottomSheet: !AdaptiveDetailSheet.isSideSheet(dialogContext),
          loadItems: () => cubit.fetchEntryItems(entry.id),
        );
      },
    );

    _isSideSheetOpen = false;
    if (mounted && _isTableView) {
      _selectEntry(null, updateUrl: true);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final cubit = context.read<InventoryEntriesCubit>();
    final state = cubit.state;
    final entries =
        state is InventoryEntriesLoaded
            ? state.entries
            : const <InventoryEntryEntity>[];

    return InventoryEntriesKeyboardHandler.handle(
      event: event,
      searchFocusNode: _searchFocusNode,
      screenFocusNode: _screenFocusNode,
      searchController: _searchCtrl,
      entries: entries,
      selectedEntry: _selectedEntry,
      onNewEntry: _onNewEntry,
      onRefresh: () {
        cubit.loadEntries(page: 0);
        AppSnackbar.show(
          context,
          message: 'Actualizando historial de entradas...',
          type: SnackbarType.info,
        );
      },
      onToggleView: () => setState(() => _isTableView = !_isTableView),
      onClearSelection: () => setState(() => _selectedEntry = null),
      onSelectEntry: (e) => _selectEntry(e, updateUrl: true),
      onOpenEntry: _openDetailSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopOrTablet = MediaQuery.sizeOf(context).width >= 640;
    final cubit = context.read<InventoryEntriesCubit>();

    return BlocListener<InventoryEntriesCubit, InventoryEntriesState>(
      listener: (context, state) {
        if (state is InventoryEntriesError) {
          AppSnackbar.show(
            context,
            message: state.message,
            type: SnackbarType.error,
          );
        } else if (state is InventoryEntriesLoaded) {
          if (state.backgroundErrorMessage != null &&
              state.backgroundErrorMessage!.isNotEmpty) {
            AppSnackbar.show(
              context,
              message: state.backgroundErrorMessage!,
              type: SnackbarType.error,
            );
          }
          if (_pendingTargetEntryId != null) {
            _resolveTargetEntry(state.entries, isDesktopOrTablet);
          }
        }
      },
      child: AdminLayout(
        title: 'Historial de Entradas',
        actions:
            isDesktopOrTablet
                ? null
                : [
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Actualizar entradas',
                    onPressed: () => cubit.loadEntries(page: 0),
                  ),
                ],
        floatingActionButton:
            !isDesktopOrTablet
                ? FloatingActionButton.extended(
                  onPressed: _onNewEntry,
                  icon: Icon(
                    _hasDraft ? Icons.edit_note_rounded : Icons.add_rounded,
                  ),
                  label: Text(
                    _hasDraft ? 'Borrador' : 'Nueva Entrada',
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
                onRefresh: () => cubit.loadEntries(page: 0),
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: AdminPageHeader(
                        title: 'Entradas de Inventario',
                        subtitle:
                            'Gestiona las entradas de inventario, recepción de mercancía y ajuste de inventario',
                        isDesktop: isDesktopOrTablet,
                        actions: [
                          AdminHeaderButton.primary(
                            label:
                                _hasDraft
                                    ? 'Continuar Borrador'
                                    : 'Nueva Entrada',
                            icon:
                                _hasDraft
                                    ? Icons.edit_note_rounded
                                    : Icons.add_box_rounded,
                            tooltip:
                                _hasDraft
                                    ? 'Continuar entrada (Atajo: N)'
                                    : 'Nueva entrada (Atajo: N)',
                            onPressed: _onNewEntry,
                          ),
                        ],
                      ),
                    ),
                    if (_hasDraft)
                      SliverToBoxAdapter(
                        child: InventoryEntryDraftBanner(
                          onContinue: _onNewEntry,
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: BlocSelector<
                          InventoryEntriesCubit,
                          InventoryEntriesState,
                          ({
                            int count,
                            int totalCount,
                            double totalAmount,
                            String warehouse,
                          })
                        >(
                          selector: (state) {
                            if (state is InventoryEntriesLoaded) {
                              return (
                                count: state.entries.length,
                                totalCount: state.totalCount,
                                totalAmount: state.totalInvestment,
                                warehouse: state.warehouseFilter,
                              );
                            }
                            return (
                              count: 0,
                              totalCount: 0,
                              totalAmount: 0.0,
                              warehouse: 'Todos',
                            );
                          },
                          builder: (context, data) {
                            return InventoryEntriesBentoKpiBar(
                              count: data.count,
                              totalCount: data.totalCount,
                              totalAmount: data.totalAmount,
                              warehouseName: data.warehouse,
                              isDesktop: isTablet,
                            );
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: BlocSelector<
                        InventoryEntriesCubit,
                        InventoryEntriesState,
                        ({
                          String warehouse,
                          List<String> availableWarehouses,
                          DateTimeRange? dateRange,
                        })
                      >(
                        selector: (state) {
                          if (state is InventoryEntriesLoaded) {
                            return (
                              warehouse: state.warehouseFilter,
                              availableWarehouses: state.availableWarehouses,
                              dateRange: state.dateRange,
                            );
                          }
                          return (
                            warehouse: 'Todos',
                            availableWarehouses: const ['Todos'],
                            dateRange: null,
                          );
                        },
                        builder: (context, filterData) {
                          return AdminProToolbar(
                            searchController: _searchCtrl,
                            searchFocusNode: _searchFocusNode,
                            searchHint: 'Buscar proveedor o comprobante...',
                            onSearchChanged: (v) {
                              _searchDebounce?.cancel();
                              _searchDebounce = Timer(
                                const Duration(milliseconds: 300),
                                () {
                                  if (mounted) cubit.setSearchQuery(v);
                                },
                              );
                            },
                            onClearSearch: () {
                              _searchDebounce?.cancel();
                              _searchCtrl.clear();
                              cubit.setSearchQuery('');
                            },
                            filterGroups: [
                              AdminFilterGroup<String>(
                                title: 'Almacén',
                                icon: Icons.storefront_rounded,
                                selected: filterData.warehouse,
                                defaultValue: 'Todos',
                                onSelected: cubit.setWarehouseFilter,
                                options: [
                                  for (final w
                                      in filterData.availableWarehouses)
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
                                dateRange: filterData.dateRange,
                                onDateRangeSelected: cubit.setDateRange,
                                onClear: () => cubit.setDateRange(null),
                              ),
                            ],
                            activeFiltersCount:
                                ((filterData.warehouse != 'Todos' &&
                                        filterData.warehouse != 'TODOS')
                                    ? 1
                                    : 0) +
                                (filterData.dateRange != null ? 1 : 0),
                            onClearFilters: () {
                              cubit.setWarehouseFilter('Todos');
                              cubit.setDateRange(null);
                            },
                            viewToggleConfig: AdminProViewToggleConfig(
                              isTableView: _isTableView,
                              onToggleTableView:
                                  (val) => setState(() => _isTableView = val),
                            ),
                            onRefresh: () => cubit.loadEntries(page: 0),
                            isDesktop: isTablet,
                          );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: BlocSelector<
                        InventoryEntriesCubit,
                        InventoryEntriesState,
                        ({
                          List<InventoryEntryEntity> entries,
                          bool isLoading,
                          String? errorMessage,
                          String? sortBy,
                          bool sortAscending,
                        })
                      >(
                        selector: (state) {
                          if (state is InventoryEntriesLoaded) {
                            return (
                              entries: state.entries,
                              isLoading: false,
                              errorMessage: null,
                              sortBy: state.sortBy,
                              sortAscending: state.sortAscending,
                            );
                          }
                          if (state is InventoryEntriesLoading ||
                              state is InventoryEntriesInitial) {
                            return (
                              entries: const <InventoryEntryEntity>[],
                              isLoading: true,
                              errorMessage: null,
                              sortBy: 'date',
                              sortAscending: false,
                            );
                          }
                          if (state is InventoryEntriesError) {
                            return (
                              entries: const <InventoryEntryEntity>[],
                              isLoading: false,
                              errorMessage: state.message,
                              sortBy: 'date',
                              sortAscending: false,
                            );
                          }
                          return (
                            entries: const <InventoryEntryEntity>[],
                            isLoading: false,
                            errorMessage: null,
                            sortBy: 'date',
                            sortAscending: false,
                          );
                        },
                        builder: (context, data) {
                          return _buildMainContentSliver(
                            context: context,
                            cubit: cubit,
                            entries: data.entries,
                            isLoading: data.isLoading,
                            errorMessage: data.errorMessage,
                            sortBy: data.sortBy,
                            sortAscending: data.sortAscending,
                            isTablet: isTablet,
                          );
                        },
                      ),
                    ),
                    BlocSelector<
                      InventoryEntriesCubit,
                      InventoryEntriesState,
                      ({
                        int currentPage,
                        int totalPages,
                        int totalCount,
                        bool hasEntries,
                      })
                    >(
                      selector: (state) {
                        if (state is InventoryEntriesLoaded) {
                          return (
                            currentPage: state.currentPage,
                            totalPages: state.totalPages,
                            totalCount: state.totalCount,
                            hasEntries: state.entries.isNotEmpty,
                          );
                        }
                        return (
                          currentPage: 0,
                          totalPages: 1,
                          totalCount: 0,
                          hasEntries: false,
                        );
                      },
                      builder: (context, pageData) {
                        if (!pageData.hasEntries) {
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
                                currentPage: pageData.currentPage,
                                totalPages: pageData.totalPages,
                                onPageChanged: cubit.goToPage,
                                totalItems: pageData.totalCount,
                                itemName: 'entradas',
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
    required InventoryEntriesCubit cubit,
    required List<InventoryEntryEntity> entries,
    required bool isLoading,
    required String? errorMessage,
    required String? sortBy,
    required bool sortAscending,
    required bool isTablet,
  }) {
    if (isLoading && entries.isEmpty) {
      if (_isTableView && isTablet) {
        return const SliverToBoxAdapter(child: AppTableShimmer());
      }
      return const SliverToBoxAdapter(child: InventoryEntriesSkeleton());
    }

    if (errorMessage != null && entries.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: InventoryEntriesErrorView(
          message: errorMessage,
          onRetry: () => cubit.loadEntries(page: 0),
        ),
      );
    }

    if (entries.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          key: ValueKey('empty'),
          icon: Icons.inbox_outlined,
          title: 'Sin Resultados',
          message: 'Sin resultados para los filtros aplicados',
        ),
      );
    }

    if (_isTableView && isTablet) {
      return SliverToBoxAdapter(
        child: InventoryEntriesTableView(
          entries: entries,
          selectedEntry: _selectedEntry,
          onSelectEntry: _openDetailSheet,
          sortColumnId: sortBy,
          isSortAscending: sortAscending,
          onSort: cubit.setSort,
          onRefresh: () => cubit.loadEntries(page: 0),
        ),
      );
    }

    if (isTablet) {
      return SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 440,
          mainAxisExtent: 180,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        delegate: SliverChildBuilderDelegate((context, i) {
          final entry = entries[i];
          return InventoryEntryCard(
            key: ValueKey(entry.id),
            entry: entry,
            isSelected: _selectedEntry?.id == entry.id,
            onTap: () => _openDetailSheet(entry),
          );
        }, childCount: entries.length),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, i) {
        final entry = entries[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InventoryEntryCard(
            key: ValueKey(entry.id),
            entry: entry,
            isSelected: false,
            onTap: () => _openDetailSheet(entry),
          ),
        );
      }, childCount: entries.length),
    );
  }
}
