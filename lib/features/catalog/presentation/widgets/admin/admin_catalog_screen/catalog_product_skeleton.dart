import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';

/// Skeleton de alta fidelidad para simular tarjetas de producto mientras cargan.
class AdminProductSkeleton extends StatelessWidget {
  const AdminProductSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Simulación de Imagen
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppColors.radius),
              ),
              child: AppShimmer(
                width: double.infinity,
                height: double.infinity,
                borderRadius: 0,
              ),
            ),
          ),

          // Simulación de Información y Botones
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Simulación Badge de Stock
                AppShimmer(width: 60, height: 20, borderRadius: 6),
                SizedBox(height: 10),

                // Simulación Título
                AppShimmer(
                  width: double.infinity,
                  height: 12,
                  borderRadius: 4,
                ),
                SizedBox(height: 6),
                AppShimmer(width: 130, height: 12, borderRadius: 4),
                SizedBox(height: 12),

                // Simulación Precio
                AppShimmer(width: 75, height: 16, borderRadius: 4),
                SizedBox(height: 16),

                // Simulación Fila de Botones Inferiores
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: AppShimmer(height: 36, borderRadius: 8),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: AppShimmer(height: 36, borderRadius: 8),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: AppShimmer(height: 36, borderRadius: 8),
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
