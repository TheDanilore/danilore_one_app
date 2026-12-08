import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/core/widgets/app_table_shimmer.dart';

class ShiftsSkeleton extends StatelessWidget {
  const ShiftsSkeleton({super.key});

  static const List<AppShimmerColumn> _columns = [
    AppShimmerColumn(flex: 2, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 138, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 138, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 110, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 96, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 112, alignment: Alignment.centerRight),
    AppShimmerColumn(fixedWidth: 116, alignment: Alignment.centerRight),
    AppShimmerColumn(fixedWidth: 114, alignment: Alignment.centerRight),
    AppShimmerColumn(fixedWidth: 98, alignment: Alignment.centerRight),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surf(context);
    final border = AppColors.brdSubtle(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 720) {
          return const SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: AppTableShimmer(
              rowCount: 6,
              minWidth: 960,
              columns: _columns,
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) {
            return Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: const Column(
                children: [
                  Row(
                    children: [
                      AppShimmer(width: 40, height: 40, borderRadius: 12),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppShimmer(width: 140, height: 14),
                            SizedBox(height: 8),
                            AppShimmer(width: 110, height: 11),
                          ],
                        ),
                      ),
                      AppShimmer(width: 60, height: 22, borderRadius: 6),
                    ],
                  ),
                  SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppShimmer(width: 72, height: 16),
                      AppShimmer(width: 72, height: 16),
                      AppShimmer(width: 72, height: 16),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
