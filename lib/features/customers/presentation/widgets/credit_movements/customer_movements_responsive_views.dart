import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/credit_movements/customer_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/customers/presentation/bloc/credit_movements/customer_credit_movements_state.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/date_divider.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movement_card.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_ledger_skeleton.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_summary_header.dart';

bool _sameCustomerMovementDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class CustomerMovementsTabletView extends StatelessWidget {
  final CustomerCreditMovementsState state;
  final CustomerCreditMovementsCubit cubit;
  final VoidCallback onOpenPaymentModal;
  final VoidCallback? onExportToPdf;
  final ValueChanged<String> onOpenOrderDetails;

  const CustomerMovementsTabletView({
    super.key,
    required this.state,
    required this.cubit,
    required this.onOpenPaymentModal,
    this.onExportToPdf,
    required this.onOpenOrderDetails,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppColors.brandPrimary(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 320,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 20),
            child: Column(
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
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed:
                      state.isAccountActive && state.currentDebt > 0
                          ? () {
                            HapticFeedback.lightImpact();
                            onOpenPaymentModal();
                          }
                          : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    disabledBackgroundColor: AppColors.surfElevated(context),
                    disabledForegroundColor: AppColors.txtMuted(context),
                    minimumSize: const Size.fromHeight(46),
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
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (onExportToPdf != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onExportToPdf!();
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: AppColors.txtPrimary(context),
                      side: BorderSide(color: AppColors.brd(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: const Text(
                      'Exportar Estado de Cuenta',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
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
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => cubit.loadData(forceRefresh: true),
                  color: brand,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    child:
                        state.isLoading && state.movements.isEmpty
                            ? const DesktopLedgerSkeleton(
                              key: ValueKey('tablet_skeleton'),
                            )
                            : state.movements.isEmpty
                            ? Center(
                              key: const ValueKey('tablet_empty'),
                              child: AppEmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'Sin movimientos',
                                message: 'No hay movimientos en este periodo.',
                                action: FilledButton(
                                  onPressed: () {
                                    cubit.setTypeFilter('ALL');
                                    cubit.setDateFilter('all');
                                  },
                                  child: const Text('Ver todos'),
                                ),
                              ),
                            )
                            : ListView.builder(
                              key: ValueKey(
                                'tablet_${state.typeFilter}_${state.dateFilter}_${state.currentPage}',
                              ),
                              padding: const EdgeInsets.fromLTRB(8, 4, 16, 16),
                              itemCount: state.movements.length,
                              itemBuilder: (context, index) {
                                final movement = state.movements[index];
                                final showDateLabel =
                                    index == 0 ||
                                    !_sameCustomerMovementDay(
                                      movement.createdAt,
                                      state.movements[index - 1].createdAt,
                                    );

                                return StaggeredReveal(
                                  key: ValueKey('t_mov_${movement.id}'),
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
                                      MovementCard(
                                        movement: movement,
                                        onOpenOrder: onOpenOrderDetails,
                                        onOrderUpdated: () {
                                          cubit.loadData(forceRefresh: true);
                                        },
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
              if (state.totalPages > 1)
                CustomerMovementsPaginationBar(cubit: cubit, state: state),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomerMovementsMobileView extends StatelessWidget {
  final CustomerCreditMovementsState state;
  final CustomerCreditMovementsCubit cubit;
  final VoidCallback onOpenPaymentModal;
  final VoidCallback onExportToPdf;
  final ValueChanged<String> onOpenOrderDetails;

  const CustomerMovementsMobileView({
    super.key,
    required this.state,
    required this.cubit,
    required this.onOpenPaymentModal,
    required this.onExportToPdf,
    required this.onOpenOrderDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final brand = AppColors.brandPrimary(context);
    final successColor = isDark ? AppColors.darkSuccessText : AppColors.success;
    final chargeColor =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;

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
                  count:
                      (state.chargeCount + state.paymentCount) > 0
                          ? (state.chargeCount + state.paymentCount)
                          : state.totalCount,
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
                  isSelected: state.dateFilter == 'all',
                  onTap: () => cubit.setDateFilter('all'),
                ),
                const SizedBox(width: 6),
                DateFilterChip(
                  label: 'Este mes',
                  isSelected: state.dateFilter == 'this_month',
                  onTap: () => cubit.setDateFilter('this_month'),
                ),
                const SizedBox(width: 6),
                DateFilterChip(
                  label: '30 días',
                  isSelected: state.dateFilter == '30_days',
                  onTap: () => cubit.setDateFilter('30_days'),
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: AppColors.brd(context)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => cubit.loadData(forceRefresh: true),
            color: brand,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed:
                                    state.isAccountActive &&
                                            state.currentDebt > 0
                                        ? () {
                                          HapticFeedback.lightImpact();
                                          onOpenPaymentModal();
                                        }
                                        : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  disabledBackgroundColor:
                                      AppColors.surfElevated(context),
                                  disabledForegroundColor: AppColors.txtMuted(
                                    context,
                                  ),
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
                                      : (state.currentDebt <= 0
                                          ? 'Al día'
                                          : 'Abonar'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filledTonal(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                onExportToPdf();
                              },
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
                if (state.movements.isEmpty && !state.isLoading)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Sin movimientos',
                        message: 'No hay registros en este periodo.',
                        action: FilledButton(
                          onPressed: () {
                            cubit.setTypeFilter('ALL');
                            cubit.setDateFilter('all');
                          },
                          child: const Text('Ver todos'),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final movement = state.movements[index];
                        final showDateLabel =
                            index == 0 ||
                            !_sameCustomerMovementDay(
                              movement.createdAt,
                              state.movements[index - 1].createdAt,
                            );

                        return StaggeredReveal(
                          key: ValueKey('m_mov_${movement.id}'),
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
                              MovementCard(
                                movement: movement,
                                onOpenOrder: onOpenOrderDetails,
                                onOrderUpdated: () {
                                  cubit.loadData(forceRefresh: true);
                                },
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        );
                      }, childCount: state.movements.length),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (state.totalPages > 1)
          CustomerMovementsPaginationBar(cubit: cubit, state: state),
      ],
    );
  }
}

class CustomerMovementsPaginationBar extends StatelessWidget {
  final CustomerCreditMovementsCubit cubit;
  final CustomerCreditMovementsState state;

  const CustomerMovementsPaginationBar({
    super.key,
    required this.cubit,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 700;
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
        child: AdminPageBlocks(
          currentPage: state.currentPage,
          totalPages: state.totalPages,
          onPageChanged: cubit.setPage,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        border: Border(top: BorderSide(color: AppColors.brd(context))),
      ),
      child: SafeArea(
        top: false,
        child: AdminPageBlocks(
          currentPage: state.currentPage,
          totalPages: state.totalPages,
          onPageChanged: cubit.setPage,
        ),
      ),
    );
  }
}
