import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/admin_catalog/admin_catalog_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory/inventory_cubit.dart';
import 'package:danilore_one_app/features/inventory/presentation/screens/inventory_screen.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_cubit.dart';
import 'package:danilore_one_app/features/orders/presentation/screens/admin/orders_screen.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/cash_shifts/cash_shifts_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/screens/all_cash_shifts_screen.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_catalog_view.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/desktop_pos_panel.dart';

/// Área principal de pestañas del POS montadas bajo demanda (`IndexedStack` lazy).
class PosTabsWorkspace extends StatelessWidget {
  final int selectedIndex;
  final bool isDesktop;
  final double viewportWidth;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final GlobalKey<DesktopPosPanelState> desktopPanelKey;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onScanBarcode;
  final VoidCallback onExitPos;
  final bool isCashierOnly;
  final ValueChanged<ProductEntity> onSale;
  final bool visitedTab1;
  final bool visitedTab2;
  final bool visitedTab3;
  final InventoryCubit? inventoryCubit;
  final OrdersCubit? ordersCubit;
  final ValueChanged<int> onSelectTab;

  const PosTabsWorkspace({
    super.key,
    required this.selectedIndex,
    required this.isDesktop,
    required this.viewportWidth,
    required this.searchController,
    required this.searchFocusNode,
    required this.desktopPanelKey,
    required this.onSearchChanged,
    required this.onScanBarcode,
    required this.onExitPos,
    required this.isCashierOnly,
    required this.onSale,
    required this.visitedTab1,
    required this.visitedTab2,
    required this.visitedTab3,
    required this.inventoryCubit,
    required this.ordersCubit,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final panelWidth =
        viewportWidth >= 1300 ? 440.0 : (viewportWidth >= 1000 ? 400.0 : 360.0);

    return IndexedStack(
      index: selectedIndex,
      children: [
        // Tab 0: Catálogo POS + Panel de Cobro Desktop
        Row(
          children: [
            Expanded(
              flex: 6,
              child: RepaintBoundary(
                child: PosCatalogView(
                  searchController: searchController,
                  searchFocusNode: searchFocusNode,
                  onSearchChanged: onSearchChanged,
                  onScanBarcode: onScanBarcode,
                  onExitPos: onExitPos,
                  isCashierOnly: isCashierOnly,
                  onSale: onSale,
                ),
              ),
            ),
            if (isDesktop)
              Container(
                width: panelWidth,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: Border(
                    left: BorderSide(
                      color: Colors.grey.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 24,
                      spreadRadius: -4,
                      offset: const Offset(-8, 0),
                    ),
                  ],
                ),
                child: RepaintBoundary(
                  child: DesktopPosPanel(
                    key: desktopPanelKey,
                    onSaleCompleted: (soldQuantities) {
                      context.read<AdminCatalogCubit>().decrementStockLocal(
                        soldQuantities,
                      );
                    },
                  ),
                ),
              ),
          ],
        ),

        // Tab 1: Lotes / Inventario (Montado lazy)
        visitedTab1 && inventoryCubit != null
            ? SafeArea(
              bottom: false,
              child: RepaintBoundary(
                child: BlocProvider.value(
                  value: inventoryCubit!,
                  child: const InventoryScreen(isEmbedded: true),
                ),
              ),
            )
            : const SizedBox.shrink(),

        // Tab 2: Historial de Ventas POS (Montado lazy)
        visitedTab2 && ordersCubit != null
            ? SafeArea(
              bottom: false,
              child: RepaintBoundary(
                child: BlocProvider.value(
                  value: ordersCubit!,
                  child: OrdersScreen(
                    isEmbedded: true,
                    customTitle: 'Historial de Ventas POS',
                    onOpenCashShifts: () => onSelectTab(3),
                  ),
                ),
              ),
            )
            : const SizedBox.shrink(),

        // Tab 3: Turnos de Caja (Reutiliza el cubit del árbol)
        visitedTab3
            ? SafeArea(
              bottom: false,
              child: RepaintBoundary(
                child: AllCashShiftsScreen(
                  isEmbedded: true,
                  cubit: context.read<CashShiftsCubit>(),
                ),
              ),
            )
            : const SizedBox.shrink(),
      ],
    );
  }
}
