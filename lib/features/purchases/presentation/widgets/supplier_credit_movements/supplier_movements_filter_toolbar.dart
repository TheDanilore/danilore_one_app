import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/customers/presentation/widgets/credit_movements/movements_filter_toolbar.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';

class SupplierMovementsFilterToolbar extends StatelessWidget {
  final String typeFilter;
  final MovementDateFilter dateFilter;
  final int totalCount;
  final int chargeCount;
  final int paymentCount;
  final void Function(String type) onTypeFilterChanged;
  final void Function(MovementDateFilter filter) onDateFilterChanged;

  const SupplierMovementsFilterToolbar({
    super.key,
    required this.typeFilter,
    required this.dateFilter,
    required this.totalCount,
    required this.chargeCount,
    required this.paymentCount,
    required this.onTypeFilterChanged,
    required this.onDateFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTotal =
        (chargeCount + paymentCount) > 0
            ? (chargeCount + paymentCount)
            : totalCount;

    final isDark = AppColors.isDark(context);
    final successColor = isDark ? AppColors.darkSuccessText : AppColors.success;
    final chargeColor =
        isDark ? AppColors.darkWarningText : AppColors.warningDark;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brd(context)),
        boxShadow: isDark ? null : AppColors.cardShadow(opacity: 0.02),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TypePill(
                      label: 'Todos',
                      count: effectiveTotal,
                      isSelected: typeFilter == 'ALL',
                      onTap: () => onTypeFilterChanged('ALL'),
                    ),
                    TypePill(
                      label: 'Abonos (-)',
                      count: paymentCount,
                      isSelected: typeFilter == 'PAYMENT',
                      color: successColor,
                      onTap: () => onTypeFilterChanged('PAYMENT'),
                    ),
                    TypePill(
                      label: 'Cargos (+)',
                      count: chargeCount,
                      isSelected: typeFilter == 'CHARGE',
                      color: chargeColor,
                      onTap: () => onTypeFilterChanged('CHARGE'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    DateFilterChip(
                      label: 'Todo',
                      isSelected: dateFilter == MovementDateFilter.allTime,
                      onTap:
                          () => onDateFilterChanged(MovementDateFilter.allTime),
                    ),
                    DateFilterChip(
                      label: 'Este mes',
                      isSelected: dateFilter == MovementDateFilter.thisMonth,
                      onTap:
                          () =>
                              onDateFilterChanged(MovementDateFilter.thisMonth),
                    ),
                    DateFilterChip(
                      label: 'Mes pasado',
                      isSelected: dateFilter == MovementDateFilter.lastMonth,
                      onTap:
                          () =>
                              onDateFilterChanged(MovementDateFilter.lastMonth),
                    ),
                    DateFilterChip(
                      label: 'Últimos 30 días',
                      isSelected: dateFilter == MovementDateFilter.last30Days,
                      onTap:
                          () => onDateFilterChanged(
                            MovementDateFilter.last30Days,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
