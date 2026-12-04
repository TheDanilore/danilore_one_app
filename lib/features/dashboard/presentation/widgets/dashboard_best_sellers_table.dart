import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/permission_guard.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_product_thumbnail.dart';

/// Tabla pro de productos con mayor rotación (Best Sellers).
/// Optimizada para gama baja: Stateless, sin `shrinkWrap` ni `setState` de hover,
/// con miniaturas cacheadas en RAM (`DashboardProductThumbnail`) y moneda dinámica.
class DashboardBestSellersTable extends StatelessWidget {
  final List<Map<String, dynamic>>? bestSellers;
  final List<Map<String, dynamic>> criticalBatches;
  final String currencySymbol;
  final VoidCallback? onHide;

  const DashboardBestSellersTable({
    super.key,
    this.bestSellers,
    required this.criticalBatches,
    this.currencySymbol = 'S/',
    this.onHide,
  });

  String _formatSold(Map<String, dynamic> p) {
    final qty = p['qty'];
    if (qty is num) {
      return '${DashboardFormatters.formatInt(qty)} unid.';
    }
    return p['sold']?.toString() ?? '0 unid.';
  }

  String _formatRevenue(Map<String, dynamic> p) {
    final amount = p['revenueAmount'];
    if (amount is num) {
      return DashboardFormatters.formatMoney(amount, symbol: currencySymbol);
    }
    return p['revenue']?.toString() ??
        DashboardFormatters.formatMoney(0, symbol: currencySymbol);
  }

  Color _statusColor(Map<String, dynamic> p) {
    if (p['statusColor'] is Color) return p['statusColor'] as Color;
    return p['status'] == 'Alta Rotación'
        ? const Color(0xFF16A34A)
        : const Color(0xFF2563EB);
  }

  void _openProduct(BuildContext context, Map<String, dynamic> p) {
    final prodId = p['productId'] as String?;
    if (prodId != null && prodId.isNotEmpty) {
      context.go('/product/$prodId');
    } else {
      context.go('/inventory');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final products =
        (bestSellers != null && bestSellers!.isNotEmpty)
            ? bestSellers!
            : const <Map<String, dynamic>>[];

    final canNavigate = context.hasAnyPermission(const [
      AppPermissions.productsView,
      AppPermissions.inventoryView,
    ]);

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Productos con Mayor Rotación',
                          style: TextStyle(
                            fontSize: isMobile ? 15 : 16,
                            fontWeight: FontWeight.w700,
                            color:
                                isDark
                                    ? const Color(0xFFF8FAFC)
                                    : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Artículos más despachados y rendimiento financiero',
                          style: TextStyle(
                            fontSize: isMobile ? 11.5 : 12,
                            color:
                                isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (products.isEmpty)
                _buildEmptyState(context, isDark)
              else if (isMobile)
                _buildMobileList(context, products, isDark, canNavigate)
              else
                _buildDesktopTable(context, products, isDark, canNavigate),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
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
              color:
                  isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 24,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sin ventas en este período',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Registra ventas en el POS para ver la rotación de artículos en tiempo real.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.go('/pos'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.point_of_sale_rounded, size: 16),
            label: const Text(
              'Registrar Venta en POS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    List<Map<String, dynamic>> products,
    bool isDark,
    bool canNavigate,
  ) {
    return Column(
      children: [
        for (int index = 0; index < products.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              color: isDark ? AppColors.darkBorder : const Color(0xFFF1F5F9),
            ),
          _buildMobileRow(context, products[index], isDark, canNavigate),
        ],
      ],
    );
  }

  Widget _buildMobileRow(
    BuildContext context,
    Map<String, dynamic> p,
    bool isDark,
    bool canNavigate,
  ) {
    final sColor = _statusColor(p);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        hoverColor:
            isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.primaryLight.withValues(alpha: 0.45),
        onTap: canNavigate ? () => _openProduct(context, p) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            children: [
              DashboardProductThumbnail(
                imageUrl: p['imageUrl'] as String?,
                size: 38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name']?.toString() ?? 'Producto',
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
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p['category']?.toString() ?? 'General',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF94A3B8),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '•',
                          style: TextStyle(
                            fontSize: 10,
                            color:
                                isDark
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFFCBD5E1),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatSold(p),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color:
                                isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatRevenue(p),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: sColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      p['status']?.toString() ?? 'Estable',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: sColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    List<Map<String, dynamic>> products,
    bool isDark,
    bool canNavigate,
  ) {
    final headerColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color:
                isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  '#',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  'CÓDIGO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: Text(
                  'PRODUCTO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'CATEGORÍA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'DESPACHO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'FACTURACIÓN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Text(
                  'ESTADO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: headerColor,
                  ),
                ),
              ),
              const SizedBox(width: 24),
            ],
          ),
        ),
        const SizedBox(height: 6),
        for (int index = 0; index < products.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              color: isDark ? AppColors.darkBorder : const Color(0xFFF1F5F9),
            ),
          _buildDesktopRow(
            context,
            products[index],
            index + 1,
            isDark,
            canNavigate,
          ),
        ],
      ],
    );
  }

  Widget _buildDesktopRow(
    BuildContext context,
    Map<String, dynamic> p,
    int rank,
    bool isDark,
    bool canNavigate,
  ) {
    final sColor = _statusColor(p);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canNavigate ? () => _openProduct(context, p) : null,
        hoverColor:
            isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.primaryLight.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Row(
                  children: [
                    if (rank <= 3) ...[
                      Icon(
                        Icons.workspace_premium_rounded,
                        size: 16,
                        color:
                            rank == 1
                                ? const Color(0xFFF59E0B)
                                : rank == 2
                                ? const Color(0xFF64748B)
                                : const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '$rank',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color:
                            rank == 1
                                ? const Color(0xFFF59E0B)
                                : rank == 2
                                ? const Color(0xFF64748B)
                                : rank == 3
                                ? const Color(0xFFB45309)
                                : (isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B)),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  p['id']?.toString() ?? '-',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF475569),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    DashboardProductThumbnail(
                      imageUrl: p['imageUrl'] as String?,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p['name']?.toString() ?? 'Producto',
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
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  p['category']?.toString() ?? 'General',
                  style: TextStyle(
                    fontSize: 13,
                    color:
                        isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  _formatSold(p),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color:
                        isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  _formatRevenue(p),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: sColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    p['status']?.toString() ?? 'Estable',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: sColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (canNavigate)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color:
                      isDark
                          ? const Color(0xFF64748B)
                          : const Color(0xFF94A3B8),
                )
              else
                const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}
