import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/services/file_export_service.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/utils/focus_utils.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_state.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/services/dashboard_export_service.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/add_widget_sheet/catalog/dashboard_widgets_catalog.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/agronomic_greeting_banner.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/birthday_celebration_dialog.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_active_credits_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_add_widget_sheet.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_admin_goal_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_bento_grid.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_best_sellers_table.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_executive_subheader.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_financial_position_strip.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_health_summary_bar.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_kpis_section.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_sales_cards.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_skeleton.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_stagnant_products_table.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_supplier_credits_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/expiring_batches_card.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers_card.dart';
import 'package:danilore_one_app/features/main_navigation/presentation/widgets/admin_command_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<DashboardCubit>(),
      child: const _DashboardScreenContent(),
    );
  }
}

class _DashboardScreenContent extends StatefulWidget {
  const _DashboardScreenContent();

  @override
  State<_DashboardScreenContent> createState() =>
      _DashboardScreenContentState();
}

class _DashboardScreenContentState extends State<_DashboardScreenContent> {
  static const String _prefsKey = 'dashboard_visible_widget_ids';
  static const String _prefsMigratedV2Key = 'dashboard_widgets_v2_migrated';
  static const String _prefsMigratedV3Key = 'dashboard_widgets_v3_migrated';

  Set<String> _visibleWidgets = DashboardWidgetsCatalog.defaultVisibleIds;

  @override
  void initState() {
    super.initState();
    if (sl.isRegistered<SharedPreferences>()) {
      _hydrateVisibleWidgetsSync(sl<SharedPreferences>());
    } else {
      _loadVisibleWidgets();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<DashboardCubit>();
      if (cubit.state is DashboardInitial) {
        cubit.loadDashboardData();
      } else {
        cubit.loadDashboardData(background: true);
      }

      final authUser = context.read<AuthCubit>().state.currentUser;
      BirthdayCelebrationDialog.checkAndShow(context, authUser);
    });
  }

  void _hydrateVisibleWidgetsSync(SharedPreferences prefs) {
    try {
      final list = prefs.getStringList(_prefsKey);
      if (list == null) return;

      final migratedV2 = prefs.getBool(_prefsMigratedV2Key) ?? false;
      final migratedV3 = prefs.getBool(_prefsMigratedV3Key) ?? false;
      final loaded = DashboardWidgetsCatalog.sanitizeVisibleIds(list);

      var changed = false;
      if (!migratedV2) {
        loaded.add('stagnant_products');
        loaded.add('active_credits');
        unawaited(prefs.setBool(_prefsMigratedV2Key, true));
        changed = true;
      }
      if (!migratedV3) {
        loaded.add('financial_position');
        loaded.add('supplier_credits');
        unawaited(prefs.setBool(_prefsMigratedV3Key, true));
        changed = true;
      }
      if (changed) {
        unawaited(prefs.setStringList(_prefsKey, loaded.toList()));
      }

      _visibleWidgets = loaded;
    } catch (e, st) {
      LoggerService.e(
        'Error cargando widgets visibles del dashboard desde preferencias',
        tag: 'DASHBOARD_SCREEN',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> _loadVisibleWidgets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefsKey);
      if (list == null) return;

      final migratedV2 = prefs.getBool(_prefsMigratedV2Key) ?? false;
      final migratedV3 = prefs.getBool(_prefsMigratedV3Key) ?? false;
      final loaded = DashboardWidgetsCatalog.sanitizeVisibleIds(list);

      var changed = false;
      // Migración única v2: añade stagnant_products y active_credits.
      if (!migratedV2) {
        loaded.add('stagnant_products');
        loaded.add('active_credits');
        await prefs.setBool(_prefsMigratedV2Key, true);
        changed = true;
      }
      // Migración única v3: añade financial_position y supplier_credits.
      if (!migratedV3) {
        loaded.add('financial_position');
        loaded.add('supplier_credits');
        await prefs.setBool(_prefsMigratedV3Key, true);
        changed = true;
      }
      if (changed) {
        await prefs.setStringList(_prefsKey, loaded.toList());
      }

      if (mounted) {
        setState(() => _visibleWidgets = loaded);
      }
    } catch (e, st) {
      LoggerService.e(
        'Error cargando widgets visibles del dashboard desde preferencias',
        tag: 'DASHBOARD_SCREEN',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> _saveVisibleWidgets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsMigratedV2Key, true);
      await prefs.setBool(_prefsMigratedV3Key, true);
      await prefs.setStringList(_prefsKey, _visibleWidgets.toList());
    } catch (e, st) {
      LoggerService.e(
        'Error guardando widgets visibles del dashboard en preferencias',
        tag: 'DASHBOARD_SCREEN',
        error: e,
        stackTrace: st,
      );
    }
  }

  void _toggleWidget(String id, bool isVisible) {
    setState(() {
      if (isVisible) {
        _visibleWidgets = {..._visibleWidgets, id};
      } else {
        _visibleWidgets = _visibleWidgets.where((e) => e != id).toSet();
      }
    });
    _saveVisibleWidgets();
  }

  void _resetWidgetsToDefault() {
    setState(() {
      _visibleWidgets = DashboardWidgetsCatalog.defaultVisibleIds;
    });
    _saveVisibleWidgets();
  }

  void _openAddWidgetSheet() {
    DashboardAddWidgetSheet.show(
      context,
      visibleWidgetIds: _visibleWidgets,
      onToggleWidget: _toggleWidget,
      onResetDefaults: _resetWidgetsToDefault,
    );
  }

  Future<void> _handleExportReport() async {
    if (!context.isAdmin &&
        !context.hasPermission(AppPermissions.reportsExport)) {
      AppSnackbar.show(
        context,
        message: 'No cuentas con permiso para exportar reportes.',
        type: SnackbarType.warning,
      );
      return;
    }

    final cubit = context.read<DashboardCubit>();
    final state = cubit.state;
    if (state is! DashboardLoaded) {
      AppSnackbar.show(
        context,
        message: 'Espere a que carguen las métricas para exportar',
        type: SnackbarType.warning,
      );
      return;
    }

    final appConfigState = context.read<AppConfigCubit>().state;
    final currencySymbol = appConfigState.currencySymbol;
    final businessName = appConfigState.businessInfo?.businessName;

    AppSnackbar.show(
      context,
      message: 'Generando reporte consolidado del dashboard...',
      type: SnackbarType.info,
      duration: const Duration(seconds: 2),
    );
    try {
      final result = await DashboardExportService.exportConsolidatedReport(
        state,
        currencySymbol: currencySymbol,
        businessName: businessName,
      );
      if (!mounted) return;
      switch (result.outcome) {
        case FileExportOutcome.saved:
          AppSnackbar.show(
            context,
            message: 'Reporte consolidado descargado exitosamente.',
            type: SnackbarType.success,
            duration: const Duration(seconds: 3),
          );
        case FileExportOutcome.cancelled:
          AppSnackbar.show(
            context,
            message: 'Exportación cancelada.',
            type: SnackbarType.warning,
            duration: const Duration(seconds: 3),
          );
        case FileExportOutcome.failed:
          AppSnackbar.show(
            context,
            message: 'Error al exportar reporte consolidado: ${result.error}',
            type: SnackbarType.error,
            duration: const Duration(seconds: 4),
          );
      }
    } catch (e, st) {
      LoggerService.e(
        'Fallo inesperado al exportar dashboard',
        tag: 'DASHBOARD_SCREEN',
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Error al exportar reporte consolidado: $e',
          type: SnackbarType.error,
          duration: const Duration(seconds: 4),
        );
      }
    }
  }

  void _openGoalModal() {
    final cfg = context.read<AppConfigCubit>();
    AdminGoalHelper.openGoalDialog(
      context,
      cfg.getDouble('admin_goal_current', 0.0),
      cfg.getDouble('admin_goal_target', 2600.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          if (FocusUtils.isInputFieldFocused()) return;
          context.read<DashboardCubit>().refresh();
        },
        const SingleActivator(LogicalKeyboardKey.keyW): () {
          if (FocusUtils.isInputFieldFocused()) return;
          _openAddWidgetSheet();
        },
        const SingleActivator(LogicalKeyboardKey.digit1): () {
          if (FocusUtils.isInputFieldFocused()) return;
          context.read<DashboardCubit>().updateSalesFilter(
            SalesTimeFilter.today,
          );
        },
        const SingleActivator(LogicalKeyboardKey.digit2): () {
          if (FocusUtils.isInputFieldFocused()) return;
          context.read<DashboardCubit>().updateSalesFilter(
            SalesTimeFilter.thisWeek,
          );
        },
        const SingleActivator(LogicalKeyboardKey.digit3): () {
          if (FocusUtils.isInputFieldFocused()) return;
          context.read<DashboardCubit>().updateSalesFilter(
            SalesTimeFilter.thisMonth,
          );
        },
        const SingleActivator(LogicalKeyboardKey.digit4): () {
          if (FocusUtils.isInputFieldFocused()) return;
          context.read<DashboardCubit>().updateSalesFilter(
            SalesTimeFilter.allTime,
          );
        },
        const SingleActivator(LogicalKeyboardKey.keyG): () {
          if (FocusUtils.isInputFieldFocused()) return;
          _openGoalModal();
        },
        const SingleActivator(LogicalKeyboardKey.keyM): () {
          if (FocusUtils.isInputFieldFocused()) return;
          _openGoalModal();
        },
        const SingleActivator(LogicalKeyboardKey.slash): () {
          if (FocusUtils.isInputFieldFocused()) return;
          AdminCommandPaletteDialog.show(context);
        },
      },
      child: Focus(
        autofocus: true,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            AppFeedbackService.mediumImpact();
            await context.read<DashboardCubit>().refresh();
          },
          child: BlocListener<DashboardCubit, DashboardState>(
            listenWhen:
                (prev, curr) =>
                    curr is DashboardLoaded &&
                    curr.backgroundError != null &&
                    (prev is! DashboardLoaded ||
                        prev.backgroundError != curr.backgroundError),
            listener: (context, state) {
              if (state is DashboardLoaded && state.backgroundError != null) {
                AppSnackbar.show(
                  context,
                  message: state.backgroundError!,
                  type: SnackbarType.warning,
                );
              }
            },
            child: Stack(
              children: [
                BlocSelector<AppConfigCubit, AppConfigState, String>(
                  selector: (cfg) => cfg.currencySymbol,
                  builder: (context, currencySymbol) {
                    return BlocBuilder<DashboardCubit, DashboardState>(
                      buildWhen: (prev, curr) {
                        if (prev is DashboardLoaded &&
                            curr is DashboardLoaded) {
                          return prev.inventory != curr.inventory ||
                              prev.sales != curr.sales ||
                              prev.overview != curr.overview ||
                              prev.criticalBatches != curr.criticalBatches ||
                              prev.topCustomers != curr.topCustomers ||
                              prev.topCustomersPeriod !=
                                  curr.topCustomersPeriod ||
                              prev.isTopCustomersLoading !=
                                  curr.isTopCustomersLoading ||
                              prev.stagnantProducts != curr.stagnantProducts ||
                              prev.activeCredits != curr.activeCredits ||
                              prev.supplierCredits != curr.supplierCredits ||
                              prev.financialSummary != curr.financialSummary ||
                              prev.salesFilter != curr.salesFilter ||
                              prev.customStartDate != curr.customStartDate ||
                              prev.customEndDate != curr.customEndDate ||
                              prev.selectedWarehouseId !=
                                  curr.selectedWarehouseId ||
                              prev.selectedWarehouseName !=
                                  curr.selectedWarehouseName ||
                              prev.isSalesLoading != curr.isSalesLoading;
                        }
                        return prev.runtimeType != curr.runtimeType ||
                            prev != curr;
                      },
                      builder: (context, state) {
                        if (state is DashboardInitial ||
                            state is DashboardLoading) {
                          return const SingleChildScrollView(
                            physics: AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(20, 16, 20, 32),
                            child: DashboardSkeleton(),
                          );
                        }

                        if (state is DashboardError) {
                          return _buildErrorState(
                            state.message,
                            isNetworkError: state.isNetworkError,
                          );
                        }

                        if (state is DashboardLoaded) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final isDesktop = constraints.maxWidth >= 1100;
                              final isTablet = constraints.maxWidth >= 720;
                              return _buildVirtualizedDashboard(
                                context,
                                state,
                                currencySymbol: currencySymbol,
                                isDesktop: isDesktop,
                                isTablet: isTablet,
                              );
                            },
                          );
                        }

                        return const SizedBox.shrink();
                      },
                    );
                  },
                ),
                BlocSelector<DashboardCubit, DashboardState, bool>(
                  selector:
                      (s) => s is DashboardLoaded && s.isBackgroundLoading,
                  builder: (context, isBgLoading) {
                    if (!isBgLoading) return const SizedBox.shrink();
                    return Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary.withValues(alpha: 0.85),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message, {required bool isNetworkError}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: (isNetworkError ? AppColors.warning : AppColors.error)
                      .withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isNetworkError
                      ? Icons.wifi_off_rounded
                      : Icons.error_outline_rounded,
                  size: 46,
                  color: isNetworkError ? AppColors.warning : AppColors.error,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isNetworkError
                    ? 'Sin conexión al servidor'
                    : 'No se pudo cargar el Dashboard',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color:
                      isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed:
                    () => context.read<DashboardCubit>().loadDashboardData(
                      forceRefresh: true,
                    ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar conexión'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Layout unificado basado en `SliverList` con virtualización perezosa y
  /// `RepaintBoundary` por sección para mantener RAM y GPU mínimos en gama baja.
  Widget _buildVirtualizedDashboard(
    BuildContext context,
    DashboardLoaded state, {
    required String currencySymbol,
    required bool isDesktop,
    required bool isTablet,
  }) {
    final canViewInventory = context.hasAnyPermission(const [
      AppPermissions.inventoryView,
      AppPermissions.reportsInventory,
    ]);
    final canViewSales = context.hasAnyPermission(const [
      AppPermissions.reportsSales,
      AppPermissions.reportsFinancial,
      AppPermissions.reportsView,
    ]);

    final horizontalPad = isDesktop ? 24.0 : (isTablet ? 20.0 : 16.0);
    final verticalPad = isDesktop ? 20.0 : 14.0;
    final sectionGap = isDesktop ? 20.0 : 14.0;

    final sections = <Widget>[
      const AgronomicGreetingBanner(),
      if (canViewInventory &&
          (state.inventory.lowStockProducts > 0 ||
              state.criticalBatches.isNotEmpty))
        DashboardHealthSummaryBar(
          lowStockCount: state.inventory.lowStockProducts,
          criticalBatchesCount: state.criticalBatches.length,
        ),
      DashboardExecutiveSubheader(
        state: state,
        isDesktop: isDesktop,
        visibleWidgetsCount: _visibleWidgets.length,
        onOpenAddWidgetSheet: _openAddWidgetSheet,
        onExportReport: _handleExportReport,
      ),
      if (_visibleWidgets.contains('kpi_strip'))
        DashboardKpisSection(
          state: state,
          isTabletOrMobile: !isDesktop,
          currencySymbol: currencySymbol,
        ),
      if (_visibleWidgets.contains('financial_position'))
        DashboardFinancialPositionStrip(
          state: state,
          isTabletOrMobile: !isDesktop,
          currencySymbol: currencySymbol,
        ),
      if (isDesktop)
        DashboardBentoGrid(
          state: state,
          visibleWidgets: _visibleWidgets,
          currencySymbol: currencySymbol,
          onToggleWidget: _toggleWidget,
          onOpenAddWidgetSheet: _openAddWidgetSheet,
        )
      else ...[
        if (_visibleWidgets.contains('profit_spline') &&
            state.overview != null &&
            canViewSales)
          SalesTrendCard(
            overview: state.overview!,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('weekly_activity') &&
            state.overview != null &&
            canViewSales)
          WeeklyActivityCard(
            overview: state.overview!,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('radial_goal') &&
            (context.isAdmin || canViewSales))
          const DashboardAdminGoalCard(),
        if (_visibleWidgets.contains('best_sellers') && canViewSales)
          DashboardBestSellersTable(
            bestSellers: state.sales.bestSellers,
            criticalBatches: state.criticalBatches,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('stagnant_products') && canViewInventory)
          DashboardStagnantProductsTable(
            stagnantProducts: state.stagnantProducts,
            totalCapitalGlobal: state.financialSummary.stagnantTotalCapital,
            totalCountGlobal: state.financialSummary.stagnantTotalCount,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('customer_segments') &&
            state.topCustomers.isNotEmpty &&
            canViewSales)
          TopCustomersCard(
            customers: state.topCustomers,
            displayMode:
                isTablet
                    ? TopCustomersDisplayMode.tablet
                    : TopCustomersDisplayMode.mobile,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('active_credits') &&
            (canViewSales || canViewInventory))
          DashboardActiveCreditsCard(
            activeCredits: state.activeCredits,
            totalReceivablesGlobal: state.financialSummary.receivablesTotal,
            totalReceivablesCount: state.financialSummary.receivablesCount,
            currencySymbol: currencySymbol,
          ),
        if (_visibleWidgets.contains('supplier_credits') &&
            context.hasAnyPermission(const [
              AppPermissions.purchasesView,
              AppPermissions.suppliersView,
              AppPermissions.reportsFinancial,
              AppPermissions.financialAccountsManage,
            ]))
          DashboardSupplierCreditsCard(
            supplierCredits: state.supplierCredits,
            totalPayablesGlobal: state.financialSummary.payablesTotal,
            totalSuppliersCount: state.financialSummary.payablesSupplierCount,
            pendingPurchaseOrdersAmount:
                state.financialSummary.payablesPoPending,
            pendingPurchaseOrdersCount: state.financialSummary.payablesPoCount,
            overdueDebt: state.financialSummary.payablesOverdue,
            currencySymbol: currencySymbol,
            onHide: () => _toggleWidget('supplier_credits', false),
          ),
        if (_visibleWidgets.contains('expiring_batches') && canViewInventory)
          ExpiringBatchesCard(batches: state.criticalBatches),
      ],
    ];

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            verticalPad,
            horizontalPad,
            32,
          ),
          sliver: SliverList.separated(
            itemCount: sections.length,
            separatorBuilder: (_, _) => SizedBox(height: sectionGap),
            itemBuilder:
                (context, index) => RepaintBoundary(child: sections[index]),
          ),
        ),
      ],
    );
  }
}
