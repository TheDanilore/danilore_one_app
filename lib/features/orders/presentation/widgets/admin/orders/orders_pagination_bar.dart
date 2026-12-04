import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_page_blocks.dart';

/// Barra de paginación fluida al pie del scroll para la pantalla de pedidos.
class OrdersPaginationBar extends StatelessWidget {
  final bool isVisible;
  final int currentPage;
  final int totalPages;
  final int totalRecords;
  final int pageSize;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;
  final ScrollController scrollController;

  const OrdersPaginationBar({
    super.key,
    required this.isVisible,
    required this.currentPage,
    required this.totalPages,
    required this.totalRecords,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) {
      return const SliverToBoxAdapter(child: SizedBox(height: 24));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color:
                isDark
                    ? AppColors.darkSurface
                    : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
            boxShadow:
                isDark
                    ? AppColors.darkCardShadow(opacity: 0.1)
                    : AppColors.cardShadow(opacity: 0.03),
          ),
          child: AdminPageBlocks(
            currentPage: currentPage,
            totalPages: totalPages,
            onPageChanged: (page) {
              onPageChanged(page);
              if (scrollController.hasClients) {
                scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                );
              }
            },
            totalItems: totalRecords,
            itemsPerPage: pageSize,
            onItemsPerPageChanged: onPageSizeChanged,
            itemName: 'pedidos',
          ),
        ),
      ),
    );
  }
}
