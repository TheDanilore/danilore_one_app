import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';

/// Esqueleto ultraligero para la vista en tabla usando el ticker único compartido de [AppShimmer].
class DesktopTableSkeleton extends StatelessWidget {
  const DesktopTableSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: List.generate(
              6,
              (index) => Padding(
                padding: EdgeInsets.only(bottom: index == 5 ? 0 : 10),
                child: const AppShimmer(
                  width: double.infinity,
                  height: 44,
                  borderRadius: 8,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Esqueleto ultraligero para tarjetas o lista móvil usando el ticker compartido de [AppShimmer].
class CustomersCardSkeleton extends StatelessWidget {
  const CustomersCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: List.generate(
            5,
            (index) => Padding(
              padding: EdgeInsets.only(bottom: index == 4 ? 0 : 12),
              child: const AppShimmer(
                width: double.infinity,
                height: 112,
                borderRadius: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
