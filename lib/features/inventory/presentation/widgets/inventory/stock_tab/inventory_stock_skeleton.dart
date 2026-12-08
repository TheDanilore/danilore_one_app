import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory/inventory_palette.dart';

class InventoryStockSkeleton extends StatelessWidget {
  const InventoryStockSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = InventoryPalette.of(context);
    return Column(
      children: List.generate(
        5,
        (index) => Container(
          margin: EdgeInsets.only(bottom: index == 4 ? 0 : 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          child: const Row(
            children: [
              AppShimmer(width: 48, height: 48, borderRadius: 10),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmer(width: 140, height: 16, borderRadius: 4),
                    SizedBox(height: 6),
                    AppShimmer(width: 90, height: 12, borderRadius: 4),
                  ],
                ),
              ),
              AppShimmer(width: 60, height: 22, borderRadius: 8),
            ],
          ),
        ),
      ),
    );
  }
}
