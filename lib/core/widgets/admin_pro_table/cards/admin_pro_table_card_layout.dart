import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/footer/admin_pro_table_footer.dart';
import 'package:danilore_one_app/core/widgets/admin_pro_table/models/admin_table_pagination_config.dart';

/// Disposición camaleónica de tarjetas táctiles para móvil o cuadrícula de cards en tablet/desktop.
class AdminProTableCardLayout<T> extends StatelessWidget {
  final List<T> items;
  final Set<Object> selectedIds;
  final Object Function(T item) itemId;
  final Widget Function(
    BuildContext context,
    T item,
    bool isSelected,
    ValueChanged<bool> onSelect,
  )
  mobileCardBuilder;
  final AdminTablePaginationConfig? paginationConfig;
  final bool isMobile;
  final bool isMultiSelectEnabled;
  final ValueChanged<bool> onToggleSelectAll;
  final void Function(Object id, bool isSelected) onToggleSelectItem;
  final VoidCallback onClearSelection;
  final EdgeInsetsGeometry margin;
  final double cardMinWidth;
  final bool isVirtualized;
  final ScrollController? scrollController;
  final double bottomPadding;

  const AdminProTableCardLayout({
    super.key,
    required this.items,
    required this.selectedIds,
    required this.itemId,
    required this.mobileCardBuilder,
    required this.paginationConfig,
    required this.isMobile,
    required this.isMultiSelectEnabled,
    required this.onToggleSelectAll,
    required this.onToggleSelectItem,
    required this.onClearSelection,
    required this.margin,
    required this.cardMinWidth,
    this.isVirtualized = false,
    this.scrollController,
    this.bottomPadding = 12.0,
  });

  Widget _buildCard(BuildContext context, T item) {
    final id = itemId(item);
    return RepaintBoundary(
      child: mobileCardBuilder(
        context,
        item,
        selectedIds.contains(id),
        (val) => onToggleSelectItem(id, val),
      ),
    );
  }

  Widget _buildSelectAllHeader(bool allSelected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Checkbox(
            value: allSelected,
            activeColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            onChanged: (val) => onToggleSelectAll(val ?? true),
          ),
          const SizedBox(width: 4),
          const Text(
            'Seleccionar todos',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          if (selectedIds.isNotEmpty)
            TextButton(
              onPressed: onClearSelection,
              child: const Text('Limpiar selección'),
            ),
        ],
      ),
    );
  }

  Widget _buildCardGrid(BuildContext context) {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = (constraints.maxWidth / cardMinWidth).floor().clamp(1, 4);
        final itemWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: 0,
          children: [
            for (final item in items)
              SizedBox(width: itemWidth, child: _buildCard(context, item)),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allSelected =
        items.isNotEmpty && items.every((e) => selectedIds.contains(itemId(e)));

    if (isVirtualized) {
      final resolvedMargin = margin.resolve(Directionality.of(context));
      final sliverPadding = EdgeInsets.fromLTRB(
        resolvedMargin.left,
        resolvedMargin.top,
        resolvedMargin.right,
        resolvedMargin.bottom + bottomPadding,
      );

      return CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverPadding(
            padding: sliverPadding,
            sliver: SliverMainAxisGroup(
              slivers: [
                if (isMultiSelectEnabled)
                  SliverToBoxAdapter(
                    child: _buildSelectAllHeader(allSelected),
                  ),
                if (isMobile)
                  SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder:
                        (context, index) => _buildCard(context, items[index]),
                  )
                else
                  SliverLayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      final cols = (constraints.crossAxisExtent / cardMinWidth)
                          .floor()
                          .clamp(1, 4);
                      final rowCount = (items.length / cols).ceil();

                      return SliverList.builder(
                        itemCount: rowCount,
                        itemBuilder: (context, rowIndex) {
                          final start = rowIndex * cols;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int c = 0; c < cols; c++) ...[
                                if (c > 0) const SizedBox(width: gap),
                                Expanded(
                                  child:
                                      (start + c) < items.length
                                          ? _buildCard(
                                            context,
                                            items[start + c],
                                          )
                                          : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),
                if (paginationConfig != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AdminProTableMobileFooter(
                        config: paginationConfig!,
                        isCompact: isMobile,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: margin,
      child: Column(
        children: [
          if (isMultiSelectEnabled) _buildSelectAllHeader(allSelected),
          if (isMobile)
            for (final item in items) ...[
              _buildCard(context, item),
              const SizedBox(height: 10),
            ]
          else
            _buildCardGrid(context),
          if (paginationConfig != null) ...[
            const SizedBox(height: 8),
            AdminProTableMobileFooter(
              config: paginationConfig!,
              isCompact: isMobile,
            ),
          ],
        ],
      ),
    );
  }
}
