import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_toolbar.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';

/// Barra de búsqueda y filtros aislada para [OrdersScreen].
class OrdersFilterToolbar extends StatelessWidget {
  final bool isDesktop;
  final bool isLoading;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final String statusFilter;
  final String paymentStatusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isTableView;
  final ValueChanged<String> onStatusFilterChanged;
  final ValueChanged<String> onPaymentStatusFilterChanged;
  final ValueChanged<String> onWarehouseFilterChanged;
  final void Function(DateTime? start, DateTime? end) onDateRangeChanged;
  final ValueChanged<bool> onToggleTableView;
  final VoidCallback onRefresh;
  final VoidCallback onClearFilters;

  const OrdersFilterToolbar({
    super.key,
    required this.isDesktop,
    required this.isLoading,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.statusFilter,
    required this.paymentStatusFilter,
    required this.warehouseFilter,
    required this.availableWarehouses,
    required this.startDate,
    required this.endDate,
    required this.isTableView,
    required this.onStatusFilterChanged,
    required this.onPaymentStatusFilterChanged,
    required this.onWarehouseFilterChanged,
    required this.onDateRangeChanged,
    required this.onToggleTableView,
    required this.onRefresh,
    required this.onClearFilters,
  });

  static const _statusOptions = [
    AdminFilterOption(
      value: 'ALL',
      label: 'Todos',
      icon: Icons.list_alt_rounded,
    ),
    AdminFilterOption(
      value: 'PENDING',
      label: 'Pendientes',
      icon: Icons.hourglass_top_rounded,
      color: AppColors.warningDark,
    ),
    AdminFilterOption(
      value: 'COMPLETED',
      label: 'Completados',
      icon: Icons.check_circle_rounded,
      color: AppColors.tealDark,
    ),
    AdminFilterOption(
      value: 'CANCELLED',
      label: 'Cancelados',
      icon: Icons.cancel_rounded,
      color: AppColors.danger,
    ),
    AdminFilterOption(
      value: 'RETURNED',
      label: 'Devueltos',
      icon: Icons.assignment_return_rounded,
      color: Colors.purple,
    ),
  ];

  static const _paymentOptions = [
    AdminFilterOption(value: 'ALL', label: 'Todos'),
    AdminFilterOption(
      value: 'CREDIT',
      label: 'A crédito',
      color: AppColors.warningDark,
    ),
    AdminFilterOption(
      value: 'PAID',
      label: 'Pagados',
      color: AppColors.tealDark,
    ),
    AdminFilterOption(value: 'PENDING', label: 'Por cobrar'),
    AdminFilterOption(value: 'PARTIAL', label: 'Parciales'),
  ];

  @override
  Widget build(BuildContext context) {
    final activeCount =
        (statusFilter != 'ALL' ? 1 : 0) +
        (paymentStatusFilter != 'ALL' ? 1 : 0) +
        (warehouseFilter != 'Todos' && warehouseFilter != 'TODOS' ? 1 : 0) +
        (startDate != null ? 1 : 0);

    return AdminProToolbar(
      isDesktop: isDesktop,
      isLoading: isLoading,
      searchController: searchController,
      searchFocusNode: searchFocusNode,
      searchHint: 'Buscar por cliente, comprobante o ID...',
      onSearchChanged: onSearchChanged,
      onClearSearch: onClearSearch,
      filterGroups: [
        AdminFilterGroup<String>(
          title: 'Estado',
          icon: Icons.filter_list_rounded,
          selected: statusFilter,
          defaultValue: 'ALL',
          displayType: AdminFilterDisplayType.chips,
          onSelected: onStatusFilterChanged,
          options: _statusOptions,
        ),
        AdminFilterGroup<String>(
          title: 'Cobros',
          icon: Icons.payments_outlined,
          selected: paymentStatusFilter,
          defaultValue: 'ALL',
          displayType: AdminFilterDisplayType.chips,
          onSelected: onPaymentStatusFilterChanged,
          options: _paymentOptions,
        ),
        AdminFilterGroup<String>(
          title: 'Almacén',
          icon: Icons.storefront_rounded,
          selected: warehouseFilter,
          defaultValue: 'Todos',
          onSelected: onWarehouseFilterChanged,
          options: [
            for (final w in availableWarehouses)
              AdminFilterOption<String>(
                value: w,
                label: (w == 'TODOS' || w == 'Todos') ? 'Todos' : w,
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
              startDate != null && endDate != null
                  ? DateTimeRange(start: startDate!, end: endDate!)
                  : null,
          onDateRangeSelected: (picked) {
            onDateRangeChanged(picked.start, picked.end);
          },
          onClear: () => onDateRangeChanged(null, null),
        ),
      ],
      activeFiltersCount: activeCount,
      onClearFilters: onClearFilters,
      viewToggleConfig: AdminProViewToggleConfig(
        isTableView: isTableView,
        onToggleTableView: onToggleTableView,
      ),
      onRefresh: onRefresh,
    );
  }
}
