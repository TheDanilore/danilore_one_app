import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/admin_kpi_metrics_bar.dart';
import 'package:danilore_one_app/core/widgets/staggered_reveal.dart';
import 'package:danilore_one_app/features/catalog/domain/enums/catalog_enums.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_state.dart';
import 'package:danilore_one_app/features/catalog/presentation/utils/catalog_formatters.dart';

/// Datos inmutables para el strip de métricas de catálogo.
/// Permite que `BlocSelector` evite rebuilds innecesarios cuando cambia el término
/// de búsqueda u otros filtros que no alteran los conteos agregados.
@immutable
class ProductsMetricsData {
  final int totalCount;
  final int inStockCount;
  final int outOfStockCount;
  final int lowStockCount;
  final int totalUnits;
  final int categoriesCount;
  final bool isGlobalMetrics;
  final bool isMultiPage;

  const ProductsMetricsData({
    required this.totalCount,
    required this.inStockCount,
    required this.outOfStockCount,
    required this.lowStockCount,
    required this.totalUnits,
    required this.categoriesCount,
    required this.isGlobalMetrics,
    required this.isMultiPage,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductsMetricsData &&
          runtimeType == other.runtimeType &&
          totalCount == other.totalCount &&
          inStockCount == other.inStockCount &&
          outOfStockCount == other.outOfStockCount &&
          lowStockCount == other.lowStockCount &&
          totalUnits == other.totalUnits &&
          categoriesCount == other.categoriesCount &&
          isGlobalMetrics == other.isGlobalMetrics &&
          isMultiPage == other.isMultiPage;

  @override
  int get hashCode => Object.hash(
    totalCount,
    inStockCount,
    outOfStockCount,
    lowStockCount,
    totalUnits,
    categoriesCount,
    isGlobalMetrics,
    isMultiPage,
  );
}

/// Strip de métricas ejecutivas de catálogo (Bento Grid) de alta densidad.
/// Consume las métricas globales devueltas por `get_admin_catalog_page_rpc` (0 RTT extra),
/// con degradación segura a la página actual si el servidor aún no ha sido migrado.
class ProductsMetricsBar extends StatelessWidget {
  final bool isMobile;
  final bool isTablet;
  final ValueChanged<CatalogStockFilter>? onStockFilterTap;

  const ProductsMetricsBar({
    super.key,
    required this.isMobile,
    required this.isTablet,
    this.onStockFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final cubit = context.read<AdminCatalogCubit>();

    return BlocSelector<
      AdminCatalogCubit,
      AdminCatalogState,
      ProductsMetricsData
    >(
      selector: (state) {
        final global = state.metrics;
        if (global != null) {
          return ProductsMetricsData(
            totalCount: global.totalCount,
            inStockCount: global.inStockCount,
            outOfStockCount: global.outOfStockCount,
            lowStockCount: global.lowStockCount,
            totalUnits: global.totalUnits,
            categoriesCount: state.categories.length,
            isGlobalMetrics: true,
            isMultiPage: state.totalPages > 1,
          );
        }

        // Fallback seguro si el backend aún no retorna `metrics`
        int inStockCount = 0;
        int lowStockCount = 0;
        int totalUnits = 0;
        for (final p in state.products) {
          final stock = p.totalStock;
          if (!p.stockControl || stock > 0) inStockCount++;
          if (p.stockControl && stock > 0 && stock <= 5) lowStockCount++;
          totalUnits += stock;
        }
        final outOfStockCount = state.products.length - inStockCount;

        return ProductsMetricsData(
          totalCount: state.totalCount,
          inStockCount: inStockCount,
          outOfStockCount: outOfStockCount,
          lowStockCount: lowStockCount,
          totalUnits: totalUnits,
          categoriesCount: state.categories.length,
          isGlobalMetrics: false,
          isMultiPage: state.totalPages > 1,
        );
      },
      builder: (context, data) {
        final showPageTag = !data.isGlobalMetrics && data.isMultiPage;
        final pctAvailable =
            data.totalCount > 0
                ? ((data.inStockCount / data.totalCount) * 100)
                    .clamp(0, 100)
                    .toStringAsFixed(0)
                : '0';

        final cleanSurface =
            isDark
                ? [AppColors.darkSurface, AppColors.darkSurfaceElevated]
                : [AppColors.surface, AppColors.surface];
        final cleanBorder = AppColors.brd(context);

        final successAccent =
            isDark ? AppColors.darkSuccessText : AppColors.successDark;
        final dangerAccent =
            data.outOfStockCount > 0
                ? AppColors.dangerText(context)
                : AppColors.tealText(context);
        final infoAccent = AppColors.infoText(context);

        return StaggeredReveal(
          index: 0,
          offsetY: 6.0,
          duration: const Duration(milliseconds: 280),
          child: AdminKpiMetricsBar(
            isDesktop: !isMobile && !isTablet,
            padding: EdgeInsets.zero,
            items: [
              AdminKpiItem(
                title: 'TOTAL CATÁLOGO',
                value: CatalogFormatters.formatInt(data.totalCount),
                subtitle:
                    '${CatalogFormatters.formatInt(data.categoriesCount)} categorías registradas',
                icon: Icons.inventory_2_rounded,
                accentColor: AppColors.brandPrimary(context),
                gradientColors: cleanSurface,
                iconBgColor: AppColors.brandPrimary(
                  context,
                ).withValues(alpha: isDark ? 0.18 : 0.10),
                iconColor: AppColors.brandPrimarySoft(context),
                borderColor: cleanBorder,
                glowColor: AppColors.brandPrimary(
                  context,
                ).withValues(alpha: 0.12),
                onTap:
                    onStockFilterTap != null
                        ? () => onStockFilterTap!(CatalogStockFilter.all)
                        : () => cubit.setStockFilter(CatalogStockFilter.all),
              ),
              AdminKpiItem(
                title: showPageTag ? 'EN STOCK (PÁG)' : 'EN STOCK DISPONIBLE',
                value: CatalogFormatters.formatInt(data.inStockCount),
                subtitle:
                    showPageTag
                        ? '${CatalogFormatters.formatInt(data.inStockCount)} en pág. actual'
                        : (data.totalCount > 0
                            ? '$pctAvailable% disponible para venta'
                            : 'Listo para despacho'),
                icon: Icons.check_circle_outline_rounded,
                accentColor: successAccent,
                gradientColors: cleanSurface,
                iconBgColor: AppColors.successBg(context),
                iconColor: successAccent,
                borderColor: cleanBorder,
                glowColor: AppColors.success.withValues(alpha: 0.14),
                onTap:
                    onStockFilterTap != null
                        ? () => onStockFilterTap!(CatalogStockFilter.inStock)
                        : () =>
                            cubit.setStockFilter(CatalogStockFilter.inStock),
              ),
              AdminKpiItem(
                title: showPageTag ? 'AGOTADOS (PÁG)' : 'AGOTADOS / CRÍTICOS',
                value: CatalogFormatters.formatInt(data.outOfStockCount),
                subtitle:
                    showPageTag
                        ? '${CatalogFormatters.formatInt(data.outOfStockCount)} en pág. actual'
                        : (data.outOfStockCount > 0
                            ? (data.lowStockCount > 0
                                ? '${CatalogFormatters.formatInt(data.lowStockCount)} con stock bajo · Reponer'
                                : 'Requieren reposición')
                            : 'Sin quiebres de inventario'),
                icon: Icons.warning_amber_rounded,
                accentColor: dangerAccent,
                gradientColors: cleanSurface,
                iconBgColor:
                    data.outOfStockCount > 0
                        ? AppColors.dangerBg(context)
                        : AppColors.tealBg(context),
                iconColor: dangerAccent,
                borderColor:
                    data.outOfStockCount > 0
                        ? AppColors.dangerBorder(context)
                        : cleanBorder,
                glowColor:
                    data.outOfStockCount > 0
                        ? AppColors.danger.withValues(alpha: 0.16)
                        : AppColors.teal.withValues(alpha: 0.14),
                isAlert: data.outOfStockCount > 0,
                onTap:
                    onStockFilterTap != null
                        ? () => onStockFilterTap!(CatalogStockFilter.outOfStock)
                        : () =>
                            cubit.setStockFilter(CatalogStockFilter.outOfStock),
              ),
              AdminKpiItem(
                title: 'UNIDADES EN ALMACÉN',
                value: '${CatalogFormatters.formatInt(data.totalUnits)} unid.',
                subtitle:
                    showPageTag ? 'En pág. actual' : 'Existencias consolidadas',
                icon: Icons.all_inbox_rounded,
                accentColor: infoAccent,
                gradientColors: cleanSurface,
                iconBgColor: AppColors.infoBg(context),
                iconColor: infoAccent,
                borderColor: cleanBorder,
                glowColor: AppColors.info.withValues(alpha: 0.14),
              ),
            ],
          ),
        );
      },
    );
  }
}
