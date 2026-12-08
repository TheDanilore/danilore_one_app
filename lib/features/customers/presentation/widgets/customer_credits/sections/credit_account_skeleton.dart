import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';

/// Skeleton anatómico alineado a las tarjetas y tabla de Cuentas por Cobrar.
class CreditAccountSkeleton extends StatelessWidget {
  final bool isTableView;
  final bool isWide;

  const CreditAccountSkeleton({
    super.key,
    required this.isTableView,
    required this.isWide,
  });

  @override
  Widget build(BuildContext context) {
    if (isTableView) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surf(context),
          borderRadius: BorderRadius.circular(AppColors.radius),
          border: Border.all(color: AppColors.brd(context)),
        ),
        child: Column(
          children: List.generate(
            6,
            (i) => Padding(
              padding: EdgeInsets.only(bottom: i == 5 ? 0 : 12),
              child: const Row(
                children: [
                  AppShimmer(width: 36, height: 36, borderRadius: 10),
                  SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppShimmer(width: 140, height: 14, borderRadius: 6),
                        SizedBox(height: 6),
                        AppShimmer(width: 90, height: 11, borderRadius: 6),
                      ],
                    ),
                  ),
                  SizedBox(width: 12),
                  AppShimmer(width: 78, height: 22, borderRadius: 8),
                  SizedBox(width: 16),
                  AppShimmer(width: 72, height: 16, borderRadius: 6),
                  SizedBox(width: 16),
                  AppShimmer(width: 64, height: 16, borderRadius: 6),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (isWide) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final cols = (constraints.maxWidth / 420).ceil().clamp(1, 3);
          final gap = 16.0 * (cols - 1);
          final cardWidth = ((constraints.maxWidth - gap) / cols).clamp(
            220.0,
            600.0,
          );
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: List.generate(
              6,
              (_) => SizedBox(
                width: cardWidth,
                height: 220,
                child: const _CreditCardSkeletonItem(),
              ),
            ),
          );
        },
      );
    }

    return Column(
      children: List.generate(
        4,
        (i) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: _CreditCardSkeletonItem(),
        ),
      ),
    );
  }
}

class _CreditCardSkeletonItem extends StatelessWidget {
  const _CreditCardSkeletonItem();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surf(context),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.brd(context)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppShimmer(width: 40, height: 40, borderRadius: 10),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmer(width: 150, height: 15, borderRadius: 6),
                    SizedBox(height: 6),
                    AppShimmer(width: 96, height: 11, borderRadius: 6),
                  ],
                ),
              ),
              SizedBox(width: 8),
              AppShimmer(width: 72, height: 22, borderRadius: 8),
            ],
          ),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppShimmer(width: 70, height: 11, borderRadius: 6),
                  SizedBox(height: 6),
                  AppShimmer(width: 110, height: 22, borderRadius: 6),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppShimmer(width: 96, height: 13, borderRadius: 6),
                  SizedBox(height: 6),
                  AppShimmer(width: 84, height: 11, borderRadius: 6),
                ],
              ),
            ],
          ),
          SizedBox(height: 12),
          AppShimmer(width: double.infinity, height: 6, borderRadius: 4),
        ],
      ),
    );
  }
}
