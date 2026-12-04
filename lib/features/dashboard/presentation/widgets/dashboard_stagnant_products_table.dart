import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_product_thumbnail.dart';

/// Tarjeta ejecutiva de Productos sin Rotación / Stock Inmovilizado.
/// Optimizada para gama baja: Stateless, miniaturas con `memCacheWidth` y
/// hover nativo `Material` + `InkWell` sin `setState`.
class DashboardStagnantProductsTable extends StatelessWidget {
  final List<StagnantProductEntity> stagnantProducts;
  final double? totalCapitalGlobal;
  final int? totalCountGlobal;
  final String currencySymbol;
  final VoidCallback? onHide;

  const DashboardStagnantProductsTable({
    super.key,
    required this.stagnantProducts,
    this.totalCapitalGlobal,
    this.totalCountGlobal,
    this.currencySymbol = 'S/',
    this.onHide,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final products = stagnantProducts;
    final canViewInventory = context.hasAnyPermission(const [
      AppPermissions.inventoryView,
      AppPermissions.productsView,
    ]);

    final double listTiedCapital = products.fold<double>(
      0.0,
      (sum, p) => sum + p.tiedUpCapital,
    );
    final double totalTiedCapital =
        (totalCapitalGlobal != null && totalCapitalGlobal! > 0)
            ? totalCapitalGlobal!
            : listTiedCapital;
    final int displayCount =
        (totalCountGlobal != null && totalCountGlobal! > 0)
            ? totalCountGlobal!
            : products.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 620;

        return Container(
          padding: EdgeInsets.all(isMobile ? 16 : 22),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
            boxShadow:
                isDark
                    ? null
                    : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFF97316,
                            ).withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(
                                0xFFF97316,
                              ).withValues(alpha: 0.28),
                            ),
                          ),
                          child: const Icon(
                            Icons.pause_circle_outline_rounded,
                            color: Color(0xFFEA580C),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Productos sin Rotación',
                                      style: TextStyle(
                                        fontSize: isMobile ? 15 : 16,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            isDark
                                                ? const Color(0xFFF8FAFC)
                                                : const Color(0xFF0F172A),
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
                                              ? const Color(
                                                0xFF7C2D12,
                                              ).withValues(alpha: 0.4)
                                              : const Color(0xFFFFF7ED),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color:
                                            isDark
                                                ? const Color(
                                                  0xFF9A3412,
                                                ).withValues(alpha: 0.5)
                                                : const Color(0xFFFFEDD5),
                                      ),
                                    ),
                                    child: Text(
                                      'Sin Salidas',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color:
                                            isDark
                                                ? const Color(0xFFFDBA74)
                                                : const Color(0xFFC2410C),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Artículos estancados y capital inmovilizado',
                                style: TextStyle(
                                  fontSize: isMobile ? 11 : 12,
                                  color:
                                      isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canViewInventory) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => context.push('/products'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: const Color(0xFFEA580C),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                      label: Text(
                        isMobile ? 'Ver' : 'Ver Todos',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // ── Summary Pill ──────────────────────────────────────────
              if (products.isNotEmpty && totalTiedCapital > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? const Color(0xFF7C2D12).withValues(alpha: 0.18)
                            : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color:
                          isDark
                              ? const Color(0xFF9A3412).withValues(alpha: 0.35)
                              : const Color(0xFFFDE68A),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_clock_outlined,
                        size: 15,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Capital congelado en este grupo: ${DashboardFormatters.formatMoney(totalTiedCapital, symbol: currencySymbol)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color:
                                isDark
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                      Text(
                        displayCount == 1
                            ? '1 artículo'
                            : '$displayCount artículos',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF78716C),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              if (products.isEmpty)
                _buildEmptyState(isDark)
              else if (isMobile)
                _buildMobileList(context, products, isDark)
              else
                _buildDesktopTable(context, products, isDark),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              size: 26,
              color: Color(0xFF10B981),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '¡Excelente Rotación!',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No hay artículos con stock congelado o sin movimiento.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<StagnantProductEntity> products,
    bool isDark,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '#',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  'PRODUCTO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'STOCK',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'CAPITAL CONGELADO',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'TIEMPO SIN SALIR',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        for (int index = 0; index < products.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              color:
                  isDark
                      ? AppColors.darkBorder.withValues(alpha: 0.6)
                      : const Color(0xFFF1F5F9),
            ),
          _buildDesktopRow(context, products[index], index, isDark),
        ],
      ],
    );
  }

  Widget _buildDesktopRow(
    BuildContext context,
    StagnantProductEntity p,
    int index,
    bool isDark,
  ) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            () =>
                p.id.isNotEmpty
                    ? context.push('/product/${p.id}')
                    : context.push('/products'),
        hoverColor:
            isDark
                ? const Color(0xFF334155).withValues(alpha: 0.35)
                : const Color(0xFFF8FAFC),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Row(
                  children: [
                    DashboardProductThumbnail(imageUrl: p.imageUrl, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDark
                                      ? const Color(0xFFF8FAFC)
                                      : const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.category,
                            style: TextStyle(
                              fontSize: 11,
                              color:
                                  isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${DashboardFormatters.formatInt(p.currentStock)} u.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        isDark
                            ? const Color(0xFFE2E8F0)
                            : const Color(0xFF334155),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  DashboardFormatters.formatMoney(
                    p.tiedUpCapital,
                    symbol: currencySymbol,
                  ),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        isDark
                            ? const Color(0xFFF97316)
                            : const Color(0xFFEA580C),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? const Color(0xFF7C2D12).withValues(alpha: 0.35)
                              : const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color:
                            isDark
                                ? const Color(0xFF9A3412).withValues(alpha: 0.5)
                                : const Color(0xFFFFEDD5),
                      ),
                    ),
                    child: Text(
                      p.daysWithoutSale >= 60 || p.lastSaleDate == null
                          ? 'Sin salida'
                          : '${p.daysWithoutSale} d sin venta',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color:
                            isDark
                                ? const Color(0xFFFDBA74)
                                : const Color(0xFFC2410C),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<StagnantProductEntity> products,
    bool isDark,
  ) {
    return Column(
      children: [
        for (final p in products)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color:
                      isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
                  width: 0.8,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap:
                    () =>
                        p.id.isNotEmpty
                            ? context.push('/product/${p.id}')
                            : context.push('/products'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      DashboardProductThumbnail(imageUrl: p.imageUrl, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color:
                                    isDark
                                        ? const Color(0xFFF8FAFC)
                                        : const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Text(
                                  'Stock: ${DashboardFormatters.formatInt(p.currentStock)} u.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '•',
                                  style: TextStyle(
                                    color:
                                        isDark
                                            ? const Color(0xFF64748B)
                                            : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    DashboardFormatters.formatMoney(
                                      p.tiedUpCapital,
                                      symbol: currencySymbol,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color:
                                          isDark
                                              ? const Color(0xFFF97316)
                                              : const Color(0xFFEA580C),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isDark
                                  ? const Color(
                                    0xFF7C2D12,
                                  ).withValues(alpha: 0.35)
                                  : const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color:
                                isDark
                                    ? const Color(
                                      0xFF9A3412,
                                    ).withValues(alpha: 0.5)
                                    : const Color(0xFFFFEDD5),
                          ),
                        ),
                        child: Text(
                          p.daysWithoutSale >= 60 || p.lastSaleDate == null
                              ? 'Inmóvil'
                              : '${p.daysWithoutSale}d',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color:
                                isDark
                                    ? const Color(0xFFFDBA74)
                                    : const Color(0xFFC2410C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
