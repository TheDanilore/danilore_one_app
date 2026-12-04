import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';

class AccountsSkeleton extends StatelessWidget {
  const AccountsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surf(context);
    final border = AppColors.brd(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Container(
          height: 118,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppShimmer(width: 28, height: 28, borderRadius: 8),
                  SizedBox(width: 8),
                  AppShimmer(width: 140, height: 12),
                  Spacer(),
                  AppShimmer(width: 84, height: 22, borderRadius: 99),
                ],
              ),
              Spacer(),
              AppShimmer(width: 150, height: 26),
              SizedBox(height: 8),
              AppShimmer(width: 110, height: 11),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppShimmer(width: 110, height: 12),
          ),
        ),
        for (int i = 0; i < 4; i++) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: const Row(
              children: [
                AppShimmer(width: 42, height: 42, borderRadius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppShimmer(width: 125, height: 14),
                      SizedBox(height: 7),
                      AppShimmer(width: 85, height: 11),
                    ],
                  ),
                ),
                AppShimmer(width: 78, height: 15),
                SizedBox(width: 8),
                AppShimmer(width: 30, height: 30, borderRadius: 9),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
