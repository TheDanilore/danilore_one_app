import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/features/dashboard/data/parsers/dashboard_json_parser.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_product_thumbnail.dart';

/// Tarjeta que lista los lotes próximos a vencer o vencidos con criterio FEFO.
/// Optimizada para gama baja: Stateless, sin `setState` de hover, sin ticker
/// infinito y con miniaturas acotadas en RAM (`DashboardProductThumbnail`).
class ExpiringBatchesCard extends StatelessWidget {
  final List<Map<String, dynamic>> batches;
  final VoidCallback? onHide;

  const ExpiringBatchesCard({super.key, required this.batches, this.onHide});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (batches.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(
              0xFF10B981,
            ).withValues(alpha: isDark ? 0.35 : 0.25),
            width: 1.2,
          ),
          boxShadow: isDark ? [] : AppColors.cardShadow(opacity: 0.04),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF10B981),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lotes Críticos por Vencer (FEFO)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color:
                              isDark
                                  ? const Color(0xFFF8FAFC)
                                  : AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Control preventivo de caducidad en almacén',
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '✓ 100% Vigente',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF059669),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color:
                    isDark
                        ? const Color(0xFF064E3B).withValues(alpha: 0.25)
                        : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      isDark
                          ? const Color(0xFF059669).withValues(alpha: 0.35)
                          : const Color(0xFFBBF7D0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    color: Color(0xFF16A34A),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Salud Fitosanitaria Óptima',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color:
                                isDark
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF166534),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'No hay lotes vencidos ni que expiren en los próximos 30 días. Tu stock de semillas, fertilizantes y agroquímicos está vigente.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color:
                                isDark
                                    ? const Color(0xFF6EE7B7)
                                    : const Color(
                                      0xFF166534,
                                    ).withValues(alpha: 0.9),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => context.go('/inventory?tab=batches'),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gestionar lotes y almacenes',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: Color(0xFF2563EB),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final urgent = batches.take(3).toList();
    final expiredCount =
        batches.where((b) {
          final expiryDate = DashboardJsonParser.safeDate(b['expiry_date']);
          return expiryDate != null && expiryDate.isBefore(DateTime.now());
        }).length;
    final expiringSoonCount = batches.length - expiredCount;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.error.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.2,
        ),
        boxShadow: isDark ? [] : AppColors.cardShadow(opacity: 0.05),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.timelapse_rounded,
                  color: AppColors.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lotes Críticos por Vencer (FEFO)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color:
                            isDark
                                ? const Color(0xFFF8FAFC)
                                : AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      expiredCount > 0
                          ? '$expiredCount vencido(s) · $expiringSoonCount por vencer'
                          : '${batches.length} lote(s) requieren rotación prioritaria en POS',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (expiredCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '⚠️ $expiredCount Vencido(s)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            children: [
              for (int index = 0; index < urgent.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                _buildBatchRow(context, urgent[index], isDark),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => context.go('/inventory?tab=batches'),
              style: TextButton.styleFrom(
                backgroundColor:
                    isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFEFF6FF),
                foregroundColor:
                    isDark ? const Color(0xFF60A5FA) : AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color:
                        isDark ? AppColors.darkBorder : const Color(0xFFBFDBFE),
                  ),
                ),
              ),
              icon: Icon(
                Icons.inventory_2_outlined,
                size: 14,
                color: isDark ? const Color(0xFF60A5FA) : AppColors.primary,
              ),
              label: Text(
                'Gestionar todos los lotes (${batches.length})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFF60A5FA) : AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchRow(
    BuildContext context,
    Map<String, dynamic> b,
    bool isDark,
  ) {
    final expiryDate = DashboardJsonParser.safeDate(b['expiry_date']);
    final days =
        expiryDate != null
            ? expiryDate.difference(DateTime.now()).inDays
            : DashboardJsonParser.safeInt(b['days_until_expiration']);

    final code = DashboardJsonParser.safeString(
      b['batch_number'] ?? b['batch_code'],
      'S/L',
    );
    final prodMap = DashboardJsonParser.safeMap(b['products']);
    final prod =
        prodMap.isNotEmpty
            ? DashboardJsonParser.safeString(prodMap['name'], 'Insumo')
            : DashboardJsonParser.safeString(b['product_name'], 'Insumo');

    String? extractMainImageUrl(dynamic imagesRaw) {
      final imgs = DashboardJsonParser.safeMapList(imagesRaw);
      if (imgs.isEmpty) return null;
      final mainImg = imgs.firstWhere(
        (img) => DashboardJsonParser.safeBool(img['is_main']),
        orElse: () => imgs.first,
      );
      return DashboardJsonParser.safeNullableString(mainImg['image_url']);
    }

    String? imgUrl =
        prodMap.isNotEmpty
            ? extractMainImageUrl(prodMap['product_images'])
            : null;
    if (imgUrl == null) {
      final variantMap = DashboardJsonParser.safeMap(b['product_variants']);
      if (variantMap.isNotEmpty) {
        imgUrl = extractMainImageUrl(variantMap['product_images']);
      }
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/inventory?tab=batches'),
        borderRadius: BorderRadius.circular(10),
        hoverColor:
            isDark
                ? AppColors.darkSurfaceElevated
                : AppColors.primaryLight.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          child: Row(
            children: [
              DashboardProductThumbnail(
                imageUrl: imgUrl,
                size: 34,
                borderRadius: 8,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prod,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark
                                ? const Color(0xFFF8FAFC)
                                : AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Lote: $code · Click para revisar stock',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color:
                      days <= 0
                          ? AppColors.error.withValues(alpha: 0.16)
                          : days <= 7
                          ? AppColors.error.withValues(alpha: 0.12)
                          : AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color:
                        days <= 0
                            ? AppColors.error.withValues(alpha: 0.4)
                            : Colors.transparent,
                  ),
                ),
                child: Text(
                  days < 0
                      ? 'Vencido (${days.abs()}d)'
                      : days == 0
                      ? 'Vence hoy'
                      : days == 1
                      ? '1 día'
                      : '$days días',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: days <= 7 ? AppColors.error : AppColors.warning,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
