import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';

/// Skeleton anatómico para la lista móvil de productos.
/// Replica exactamente las proporciones de [ProductsMobileCardItem] para evitar saltos visuales.
class ProductsMobileSkeletonList extends StatelessWidget {
  final int itemCount;

  const ProductsMobileSkeletonList({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surf(context),
              borderRadius: BorderRadius.circular(AppColors.radius),
              border: Border.all(color: AppColors.brd(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmer(width: 48, height: 48, borderRadius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppShimmer(width: 168, height: 15, borderRadius: 6),
                          SizedBox(height: 6),
                          AppShimmer(width: 112, height: 12, borderRadius: 6),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    AppShimmer(width: 68, height: 24, borderRadius: 20),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.rowDivider(context),
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    AppShimmer(width: 78, height: 24, borderRadius: 6),
                    SizedBox(width: 6),
                    AppShimmer(width: 60, height: 24, borderRadius: 6),
                    Spacer(),
                    AppShimmer(width: 74, height: 18, borderRadius: 6),
                    SizedBox(width: 10),
                    AppShimmer(width: 24, height: 24, borderRadius: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
        childCount: itemCount,
      ),
    );
  }
}
