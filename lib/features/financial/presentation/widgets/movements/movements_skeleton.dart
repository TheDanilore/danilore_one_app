import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/core/widgets/app_table_shimmer.dart';

class MovementsSkeleton extends StatelessWidget {
  const MovementsSkeleton({super.key});

  static const List<AppShimmerColumn> _tableColumns = [
    AppShimmerColumn(fixedWidth: 142, alignment: Alignment.centerLeft),
    AppShimmerColumn(flex: 3, alignment: Alignment.centerLeft),
    AppShimmerColumn(flex: 2, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 102, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 112, alignment: Alignment.centerLeft),
    AppShimmerColumn(fixedWidth: 130, alignment: Alignment.centerRight),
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
              minWidth: 800,
              columns: _tableColumns,
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: 6,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) {
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  AppShimmer(width: 40, height: 40, borderRadius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppShimmer(width: 160, height: 14),
                        SizedBox(height: 8),
                        AppShimmer(width: 110, height: 11),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppShimmer(width: 68, height: 15),
                      SizedBox(height: 8),
                      AppShimmer(width: 44, height: 10),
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
