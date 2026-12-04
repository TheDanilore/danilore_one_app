import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers/top_customers_desktop_table.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers/top_customers_detail_sheet.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers/top_customers_mobile_list.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/top_customers/top_customers_tablet_list.dart';

enum TopCustomersDisplayMode { desktop, tablet, mobile }

/// Tarjeta ejecutiva del Dashboard que presenta el ranking de clientes VIP destacados.
/// Delega el cambio de período a `DashboardCubit` (Clean Architecture, sin `sl<Repository>` en UI).
class TopCustomersCard extends StatelessWidget {
  final List<CustomerEntity> customers;
  final TopCustomersDisplayMode displayMode;
  final String currencySymbol;
  final VoidCallback? onHide;

  const TopCustomersCard({
    super.key,
    required this.customers,
    required this.displayMode,
    this.currencySymbol = 'S/',
    this.onHide,
  });

  String _periodSubtitle(TopCustomersPeriod period) {
    switch (period) {
      case TopCustomersPeriod.thisMonth:
        return 'Mayores compradores por facturación en este mes';
      case TopCustomersPeriod.thisYear:
        return 'Mayores compradores por facturación anual (${DateTime.now().year})';
      case TopCustomersPeriod.allTime:
        return 'Mayores compradores por volumen de facturación histórica';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocSelector<
      DashboardCubit,
      DashboardState,
      ({TopCustomersPeriod period, bool isLoading})
    >(
      selector: (state) {
        if (state is DashboardLoaded) {
          return (
            period: state.topCustomersPeriod,
            isLoading: state.isTopCustomersLoading,
          );
        }
        return (period: TopCustomersPeriod.allTime, isLoading: false);
      },
      builder: (context, info) {
        return Container(
          decoration: BoxDecoration(
            color:
                isDark
                    ? AppColors.darkSurface
                    : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.04),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, info.period),
              _buildPeriodBar(context, isDark, info.period),
              Divider(
                height: 1,
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
              if (info.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                )
              else if (customers.isEmpty)
                _buildEmptyState(isDark)
              else
                _buildBody(context, customers),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodBar(
    BuildContext context,
    bool isDark,
    TopCustomersPeriod selectedPeriod,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      color:
          isDark
              ? const Color(0xFF1E293B).withValues(alpha: 0.4)
              : const Color(0xFFF8FAFC),
      child: Row(
        children: [
          Text(
            'FILTRO:',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            context,
            'Este Mes',
            TopCustomersPeriod.thisMonth,
            selectedPeriod,
            isDark,
          ),
          const SizedBox(width: 6),
          _buildFilterChip(
            context,
            'Anual',
            TopCustomersPeriod.thisYear,
            selectedPeriod,
            isDark,
          ),
          const SizedBox(width: 6),
          _buildFilterChip(
            context,
            'Histórico',
            TopCustomersPeriod.allTime,
            selectedPeriod,
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    TopCustomersPeriod period,
    TopCustomersPeriod selectedPeriod,
    bool isDark,
  ) {
    final isSelected = selectedPeriod == period;
    return Material(
      color:
          isSelected
              ? AppColors.primary
              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            () => context.read<DashboardCubit>().loadTopCustomersForPeriod(
              period,
            ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color:
                  isSelected
                      ? Colors.white
                      : (isDark
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFF475569)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, TopCustomersPeriod period) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.amber.withValues(alpha: 0.2),
                  AppColors.amber.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.amber.withValues(alpha: 0.25),
              ),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.amberDark,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Clientes que más compran',
                        style: TextStyle(
                          fontSize:
                              displayMode == TopCustomersDisplayMode.desktop
                                  ? 16
                                  : 15,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark
                                  ? const Color(0xFFF8FAFC)
                                  : AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? AppColors.amberDark.withValues(alpha: 0.25)
                                : AppColors.amberLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'VIP',
                        style: TextStyle(
                          color: AppColors.amberDark,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _periodSubtitle(period),
                  style: TextStyle(
                    fontSize: 11.5,
                    color:
                        isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => context.push('/customers/top-customers'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.casino_rounded, size: 15),
            label: const Text(
              'Sorteo',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 6),
          TextButton.icon(
            onPressed: () => context.push('/customers/top-customers'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Text(
              'Ver ranking',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            label: const Icon(Icons.arrow_forward_rounded, size: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    isDark
                        ? const Color(0xFF1E293B)
                        : AppColors.slateLight.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                size: 32,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No se registraron compras de clientes en el período seleccionado.',
              style: TextStyle(
                color:
                    isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<CustomerEntity> list) {
    switch (displayMode) {
      case TopCustomersDisplayMode.desktop:
        return TopCustomersDesktopTable(
          customers: list,
          currencySymbol: currencySymbol,
          onCustomerTap:
              (customer) => TopCustomerDetailSheet.show(
                context,
                customer,
                currencySymbol: currencySymbol,
              ),
        );
      case TopCustomersDisplayMode.tablet:
        return TopCustomersTabletList(
          customers: list,
          currencySymbol: currencySymbol,
          onCustomerTap:
              (customer) => TopCustomerDetailSheet.show(
                context,
                customer,
                currencySymbol: currencySymbol,
              ),
        );
      case TopCustomersDisplayMode.mobile:
        return TopCustomersMobileList(
          customers: list,
          currencySymbol: currencySymbol,
          onCustomerTap:
              (customer) => TopCustomerDetailSheet.show(
                context,
                customer,
                currencySymbol: currencySymbol,
              ),
        );
    }
  }
}
