import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';

/// Centinelas no nulos para [PopupMenuButton] (en Flutter `value: null` se trata
/// como cancelación del menú y jamás invoca `onSelected`).
const String _kAllCategoriesSentinel = '__ALL_CATEGORIES__';
const String _kStatusAllSentinel = '__STATUS_ALL__';
const String _kStatusActiveSentinel = '__STATUS_ACTIVE__';
const String _kStatusInactiveSentinel = '__STATUS_INACTIVE__';

/// Contenedor estilizado con micro-hover (120ms) para los botones de dropdown/popup de filtros.
class ProductsDropdownContainer extends StatefulWidget {
  final bool isFiltered;
  final IconData icon;
  final String label;

  const ProductsDropdownContainer({
    super.key,
    required this.isFiltered,
    required this.icon,
    required this.label,
  });

  @override
  State<ProductsDropdownContainer> createState() =>
      _ProductsDropdownContainerState();
}

class _ProductsDropdownContainerState extends State<ProductsDropdownContainer> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bgColor =
        widget.isFiltered
            ? AppColors.teal.withValues(alpha: isDark ? 0.18 : 0.10)
            : (_isHovered
                ? AppColors.surfHover(context)
                : AppColors.surfSubtle(context));
    final borderColor =
        widget.isFiltered
            ? AppColors.teal
            : (_isHovered
                ? AppColors.brandPrimary(context).withValues(alpha: 0.35)
                : AppColors.brd(context));
    final activeTextColor = AppColors.tealText(context);
    final iconColor =
        widget.isFiltered
            ? (isDark ? AppColors.darkTealText : AppColors.teal)
            : AppColors.txtSecondary(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: widget.isFiltered ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 15, color: iconColor),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight:
                    widget.isFiltered ? FontWeight.w800 : FontWeight.w600,
                color:
                    widget.isFiltered
                        ? activeTextColor
                        : AppColors.txtPrimary(context),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: iconColor),
          ],
        ),
      ),
    );
  }
}

/// Dropdown de selección de categoría para catálogo (usa centinela no nulo).
class ProductsCategoryDropdown extends StatelessWidget {
  final String? selectedCategoryId;
  final List<CategoryEntity> categories;
  final ValueChanged<String?> onCategoryChanged;

  const ProductsCategoryDropdown({
    super.key,
    required this.selectedCategoryId,
    required this.categories,
    required this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFiltered = selectedCategoryId != null;
    final selectedCategory =
        categories.where((c) => c.id == selectedCategoryId).firstOrNull;
    final selectedCategoryName =
        selectedCategory?.name ?? 'Todas las Categorías';

    return PopupMenuButton<String>(
      initialValue: selectedCategoryId ?? _kAllCategoriesSentinel,
      offset: const Offset(0, 44),
      tooltip: 'Filtrar por categoría',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.brd(context)),
      ),
      onSelected:
          (val) =>
              onCategoryChanged(val == _kAllCategoriesSentinel ? null : val),
      itemBuilder:
          (context) => [
            PopupMenuItem<String>(
              value: _kAllCategoriesSentinel,
              child: Row(
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 16,
                    color:
                        !isFiltered
                            ? AppColors.teal
                            : (isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Todas las Categorías',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            !isFiltered ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...categories.map(
              (c) => PopupMenuItem<String>(
                value: c.id,
                child: Row(
                  children: [
                    Icon(
                      Icons.folder_outlined,
                      size: 16,
                      color:
                          selectedCategoryId == c.id
                              ? AppColors.teal
                              : (isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selectedCategoryId == c.id
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                          color:
                              selectedCategoryId == c.id
                                  ? AppColors.tealText(context)
                                  : AppColors.txtPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
      child: ProductsDropdownContainer(
        isFiltered: isFiltered,
        icon: Icons.category_rounded,
        label:
            isFiltered
                ? 'Categoría: $selectedCategoryName'
                : 'Todas las Categorías',
      ),
    );
  }
}

/// Dropdown de selección de estado activo/inactivo (usa centinela no nulo).
class ProductsStatusDropdown extends StatelessWidget {
  final bool? filterIsActive;
  final ValueChanged<bool?> onStatusChanged;

  const ProductsStatusDropdown({
    super.key,
    required this.filterIsActive,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFiltered = filterIsActive != null;
    final statusLabel =
        filterIsActive == null
            ? 'Todos los Estados'
            : (filterIsActive! ? 'Solo Activos' : 'Solo Inactivos');
    final currentKey =
        filterIsActive == null
            ? _kStatusAllSentinel
            : (filterIsActive!
                ? _kStatusActiveSentinel
                : _kStatusInactiveSentinel);

    return PopupMenuButton<String>(
      initialValue: currentKey,
      offset: const Offset(0, 44),
      tooltip: 'Filtrar por estado activo/inactivo',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.brd(context)),
      ),
      onSelected: (val) {
        if (val == _kStatusAllSentinel) {
          onStatusChanged(null);
        } else if (val == _kStatusActiveSentinel) {
          onStatusChanged(true);
        } else if (val == _kStatusInactiveSentinel) {
          onStatusChanged(false);
        }
      },
      itemBuilder:
          (context) => [
            PopupMenuItem<String>(
              value: _kStatusAllSentinel,
              child: Row(
                children: [
                  Icon(
                    Icons.list_alt_rounded,
                    size: 16,
                    color:
                        !isFiltered
                            ? AppColors.teal
                            : (isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Todos los Estados',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            !isFiltered ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: _kStatusActiveSentinel,
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Solo Activos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: _kStatusInactiveSentinel,
              child: Row(
                children: [
                  const Icon(
                    Icons.cancel_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Solo Inactivos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
      child: ProductsDropdownContainer(
        isFiltered: isFiltered,
        icon: Icons.visibility_outlined,
        label: statusLabel,
      ),
    );
  }
}

/// Dropdown de selección de filtro por existencias (stock).
class ProductsStockDropdown extends StatelessWidget {
  final CatalogStockFilter stockFilter;
  final ValueChanged<CatalogStockFilter> onStockFilterChanged;

  const ProductsStockDropdown({
    super.key,
    required this.stockFilter,
    required this.onStockFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isFiltered = stockFilter != CatalogStockFilter.all;
    String stockLabel = 'Cualquier Stock';
    if (stockFilter == CatalogStockFilter.inStock) {
      stockLabel = 'En Stock';
    } else if (stockFilter == CatalogStockFilter.outOfStock) {
      stockLabel = 'Agotados';
    }

    return PopupMenuButton<CatalogStockFilter>(
      initialValue: stockFilter,
      offset: const Offset(0, 44),
      tooltip: 'Filtrar por nivel de existencias',
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.brd(context)),
      ),
      onSelected: onStockFilterChanged,
      itemBuilder:
          (context) => const [
            PopupMenuItem(
              value: CatalogStockFilter.all,
              child: Row(
                children: [
                  Icon(
                    Icons.all_inbox_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Cualquier Stock',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: CatalogStockFilter.inStock,
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'En Stock disponible',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: CatalogStockFilter.outOfStock,
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.danger,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Agotados / Críticos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
      child: ProductsDropdownContainer(
        isFiltered: isFiltered,
        icon:
            isFiltered && stockFilter == CatalogStockFilter.inStock
                ? Icons.check_circle_outline_rounded
                : (isFiltered && stockFilter == CatalogStockFilter.outOfStock
                    ? Icons.error_outline_rounded
                    : Icons.inventory_2_outlined),
        label: stockLabel,
      ),
    );
  }
}

/// Dropdown de ordenamiento del catálogo.
class ProductsSortDropdown extends StatelessWidget {
  final CatalogSortOption sortOption;
  final ValueChanged<CatalogSortOption> onSortOptionChanged;

  const ProductsSortDropdown({
    super.key,
    required this.sortOption,
    required this.onSortOptionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<CatalogSortOption>(
      tooltip: 'Ordenar productos',
      initialValue:
          CatalogSortOption.toolbarOptions.contains(sortOption)
              ? sortOption
              : null,
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.brd(context)),
      ),
      onSelected: onSortOptionChanged,
      itemBuilder:
          (context) =>
              CatalogSortOption.toolbarOptions.map((opt) {
                final isSelected = sortOption == opt;
                return PopupMenuItem(
                  value: opt,
                  child: Row(
                    children: [
                      if (isSelected)
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.primary,
                        )
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
      child: ProductsDropdownContainer(
        isFiltered: sortOption != CatalogSortOption.recent,
        icon: Icons.sort_rounded,
        label: sortOption.label,
      ),
    );
  }
}
