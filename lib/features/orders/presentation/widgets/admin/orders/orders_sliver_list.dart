import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/core/widgets/app_shimmer.dart';
import 'package:danilore_one_app/core/widgets/app_table_shimmer.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/admin_order_card.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/orders_table_view.dart';

/// Sliver adaptativo para mostrar pedidos según dispositivo y vista:
/// - Shimmer sólo en primer arranque en frío sin caché previa (Zero-Shimmer Frame-0)
/// - Empty state cuando no hay pedidos para los filtros actuales
/// - Tabla profesional en desktop/tablet (`OrdersTableView`)
/// - Grid bento de tarjetas en tablet/desktop (`AdminOrderCard`)
/// - Lista vertical optimizada en móviles (`AdminOrderCard` sin hover tickers)
class OrdersSliverList extends StatelessWidget {
  final bool isLoading;
  final bool isBackgroundLoading;
  final String errorMessage;
  final Set<String> processingOrders;
  final String? generatingPdfOrderId;
  final bool isWide;
  final bool isTableView;
  final bool isLoyaltyEnabled;
  final OrderEntity? selectedOrder;
  final List<OrderEntity> displayOrders;
  final VoidCallback onRetry;
  final ValueChanged<OrderEntity> onSelectOrder;
  final ValueChanged<OrderEntity> onPrintTicket;
  final Future<void> Function(OrderEntity, String) onUpdateStatus;

  const OrdersSliverList({
    super.key,
    required this.isLoading,
    required this.isBackgroundLoading,
    required this.errorMessage,
    required this.processingOrders,
    required this.generatingPdfOrderId,
    required this.isWide,
    required this.isTableView,
    required this.isLoyaltyEnabled,
    required this.selectedOrder,
    required this.displayOrders,
    required this.onRetry,
    required this.onSelectOrder,
    required this.onPrintTicket,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    final pageItems = displayOrders;
    final hasCachedData = pageItems.isNotEmpty;

    if (isLoading && !hasCachedData) {
      if (isTableView && isWide) {
        return const SliverToBoxAdapter(child: AppTableShimmer());
      }
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AppShimmer(height: 120),
          ),
          childCount: 5,
        ),
      );
    }

    if (errorMessage.isNotEmpty && pageItems.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          icon: Icons.error_outline_rounded,
          color: AppColors.error,
          title: 'Ocurrió un error',
          message: errorMessage,
          action: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reintentar'),
          ),
        ),
      );
    }

    if (pageItems.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'No se encontraron pedidos.',
          message: 'Intenta cambiar los filtros o la búsqueda.',
        ),
      );
    }

    if (isWide && isTableView) {
      return SliverToBoxAdapter(
        child: OrdersTableView(
          orders: pageItems,
          selectedOrder: selectedOrder,
          onSelectOrder: onSelectOrder,
          onPrintTicket: onPrintTicket,
          onUpdateStatus: onUpdateStatus,
          isProcessing: isBackgroundLoading,
        ),
      );
    }

    if (isWide) {
      return SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 440,
          mainAxisExtent: 220,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final order = pageItems[index];
          return RepaintBoundary(
            child: AdminOrderCard(
              key: ValueKey(order.id),
              order: order,
              isProcessing:
                  processingOrders.contains(order.id) || isBackgroundLoading,
              isGeneratingPDF: generatingPdfOrderId == order.id,
              isSelected: selectedOrder?.id == order.id,
              isLoyaltyEnabled: isLoyaltyEnabled,
              enableHoverAnimation: true,
              onTap: () => onSelectOrder(order),
              onUpdateStatus: onUpdateStatus,
              onPrint: () => onPrintTicket(order),
            ),
          );
        }, childCount: pageItems.length),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final order = pageItems[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: RepaintBoundary(
            child: AdminOrderCard(
              key: ValueKey(order.id),
              order: order,
              isProcessing:
                  processingOrders.contains(order.id) || isBackgroundLoading,
              isGeneratingPDF: generatingPdfOrderId == order.id,
              isSelected: false,
              isLoyaltyEnabled: isLoyaltyEnabled,
              enableHoverAnimation: false,
              onTap: () => onSelectOrder(order),
              onUpdateStatus: onUpdateStatus,
              onPrint: () => onPrintTicket(order),
            ),
          ),
        );
      }, childCount: pageItems.length),
    );
  }
}
