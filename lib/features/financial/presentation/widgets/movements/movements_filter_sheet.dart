import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/adaptive_detail_sheet.dart';
import 'package:danilore_one_app/core/widgets/app_sheet_drag_handle.dart';
import 'package:danilore_one_app/core/widgets/date_filter_calendar.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/account_movements/account_movements_cubit.dart';

class MovementsFilterSheet extends StatelessWidget {
  final AccountMovementsCubit movCubit;
  final MovementFilters filters;
  final List<FinancialAccountEntity> accounts;

  const MovementsFilterSheet({
    super.key,
    required this.movCubit,
    required this.filters,
    required this.accounts,
  });

  static Future<void> show({
    required BuildContext context,
    required AccountMovementsCubit movCubit,
    required MovementFilters filters,
    required List<FinancialAccountEntity> accounts,
  }) {
    AppFeedbackService.mediumImpact();
    return AdaptiveDetailSheet.show<void>(
      context,
      desktopWidth: 440,
      enableGlassmorphism: true,
      builder:
          (ctx) => MovementsFilterSheet(
            movCubit: movCubit,
            filters: filters,
            accounts: accounts,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surf(context);
    final fieldFill = AppColors.inputFill(context);
    final border = AppColors.brdSubtle(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    final effectiveType =
        (filters.filterType == 'INCOME' || filters.filterType == 'EXPENSE')
            ? filters.filterType
            : 'Todos';

    final effectiveAccountId =
        (filters.filterAccountId == 'Todas' ||
                accounts.any((a) => a.id == filters.filterAccountId))
            ? filters.filterAccountId
            : 'Todas';

    final hasActiveFilters =
        effectiveType != 'Todos' ||
        effectiveAccountId != 'Todas' ||
        filters.dateFrom != null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isWide) ...[
              const Center(child: AppSheetDragHandle()),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtrar Movimientos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
                if (hasActiveFilters)
                  TextButton(
                    onPressed: () {
                      AppFeedbackService.selectionClick();
                      movCubit
                        ..setFilterType('Todos')
                        ..setFilterAccount('Todas')
                        ..setDateRange(null, null);
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Limpiar',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.tealText(context),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: mutedColor),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Tipo de Movimiento',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: fieldFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: effectiveType,
                  isExpanded: true,
                  dropdownColor: surface,
                  icon: Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: mutedColor,
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    color: titleColor,
                    fontWeight: FontWeight.w600,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Todos',
                      child: Text('Todos los tipos'),
                    ),
                    DropdownMenuItem(value: 'INCOME', child: Text('Ingresos')),
                    DropdownMenuItem(value: 'EXPENSE', child: Text('Egresos')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      movCubit.setFilterType(v);
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Cuenta Financiera',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: fieldFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: effectiveAccountId,
                  isExpanded: true,
                  dropdownColor: surface,
                  icon: Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: mutedColor,
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    color: titleColor,
                    fontWeight: FontWeight.w600,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Todas',
                      child: Text('Todas las cuentas'),
                    ),
                    ...accounts.map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(a.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      movCubit.setFilterAccount(v);
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Rango de Fechas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 8),
            DateFilterCalendar(
              isExpanded: true,
              borderRadius: BorderRadius.circular(14),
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
                Navigator.pop(context);
              },
              onClear: () {
                movCubit.setDateRange(null, null);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
