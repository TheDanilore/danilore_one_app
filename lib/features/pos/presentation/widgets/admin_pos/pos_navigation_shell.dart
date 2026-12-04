import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Barra de navegación inferior móvil del POS adaptable a tema claro/oscuro.
class PosMobileBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const PosMobileBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale, color: AppColors.tealDark),
      label: 'Venta',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2, color: AppColors.tealDark),
      label: 'Lotes/Stock',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long, color: AppColors.tealDark),
      label: 'Ventas',
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(
        Icons.account_balance_wallet,
        color: AppColors.tealDark,
      ),
      label: 'Turnos',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      backgroundColor: surfaceColor,
      elevation: 8,
      indicatorColor: AppColors.teal.withValues(alpha: 0.15),
      destinations: _destinations,
    );
  }
}
