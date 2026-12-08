import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/date_divider.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_skeleton.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_state.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/movement_card.dart';
import 'package:danilore_one_app/features/purchases/presentation/widgets/supplier_credit_movements/supplier_movements_filter_toolbar.dart';

bool _sameMovementDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class SupplierMovementsTabletView extends StatelessWidget {
  final SupplierCreditMovementsState state;
  final SupplierCreditMovementsCubit cubit;
  final Widget summaryHeader;
  final bool canPay;
  final String payLabel;
  final VoidCallback onOpenPaymentModal;
  final Future<void> Function(String) onOpenPurchaseOrder;

  const SupplierMovementsTabletView({
    super.key,
    required this.state,
    required this.cubit,
    required this.summaryHeader,
    required this.canPay,
    required this.payLabel,
    required this.onOpenPaymentModal,
    required this.onOpenPurchaseOrder,
  });

  @override
  Widget build(BuildContext context) {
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
                summaryHeader,
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: canPay ? onOpenPaymentModal : null,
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
                    payLabel,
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
                              child: SupplierMovementsEmptyState(
                                state: state,
                                cubit: cubit,
                                canPay: canPay,
                                onOpenPaymentModal: onOpenPaymentModal,
                              ),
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
                                    !_sameMovementDay(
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
                                            onOpenPurchaseOrder,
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
                SupplierMovementsPaginationBar(cubit: cubit, state: state),
            ],
          ),
        ),
      ],
    );
  }
}

class SupplierMovementsMobileView extends StatelessWidget {
  final SupplierCreditMovementsState state;
  final SupplierCreditMovementsCubit cubit;
  final Widget summaryHeader;
  final bool canPay;
  final double resolvedDebt;
  final VoidCallback onOpenPaymentModal;
  final VoidCallback onExportToPdf;
  final Future<void> Function(String) onOpenPurchaseOrder;

  const SupplierMovementsMobileView({
    super.key,
    required this.state,
    required this.cubit,
    required this.summaryHeader,
    required this.canPay,
    required this.resolvedDebt,
    required this.onOpenPaymentModal,
    required this.onExportToPdf,
    required this.onOpenPurchaseOrder,
  });

  @override
  Widget build(BuildContext context) {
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
                        summaryHeader,
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: canPay ? onOpenPaymentModal : null,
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
                                      : (resolvedDebt <= 0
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
                              onPressed: onExportToPdf,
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
                      child: SupplierMobileMovementsSkeleton(),
                    ),
                  )
                else if (movements.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: SupplierMovementsEmptyState(
                        state: state,
                        cubit: cubit,
                        canPay: canPay,
                        onOpenPaymentModal: onOpenPaymentModal,
                      ),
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
                            !_sameMovementDay(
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
                                onOpenPurchaseOrder: onOpenPurchaseOrder,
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
          SupplierMovementsPaginationBar(cubit: cubit, state: state),
      ],
    );
  }
}

class SupplierMovementsEmptyState extends StatelessWidget {
  final SupplierCreditMovementsState state;
  final SupplierCreditMovementsCubit cubit;
  final bool canPay;
  final VoidCallback onOpenPaymentModal;

  const SupplierMovementsEmptyState({
    super.key,
    required this.state,
    required this.cubit,
    required this.canPay,
    required this.onOpenPaymentModal,
  });

  @override
  Widget build(BuildContext context) {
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
              : (canPay
                  ? FilledButton.icon(
                    onPressed: onOpenPaymentModal,
                    icon: const Icon(Icons.payments_rounded, size: 18),
                    label: const Text('Registrar Amortización'),
                  )
                  : null),
    );
  }
}

class SupplierMovementsPaginationBar extends StatelessWidget {
  final SupplierCreditMovementsCubit cubit;
  final SupplierCreditMovementsState state;

  const SupplierMovementsPaginationBar({
    super.key,
    required this.cubit,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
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
}

class SupplierMobileMovementsSkeleton extends StatelessWidget {
  const SupplierMobileMovementsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final surf = AppColors.surf(context);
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
          child: const Row(
            children: [
              AppShimmer(width: 42, height: 42, isCircular: true),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmer(width: 140, height: 14, borderRadius: 5),
                    SizedBox(height: 8),
                    AppShimmer(width: 96, height: 11, borderRadius: 4),
                  ],
                ),
              ),
              AppShimmer(width: 68, height: 16, borderRadius: 5),
            ],
          ),
        );
      }),
    );
  }
}
