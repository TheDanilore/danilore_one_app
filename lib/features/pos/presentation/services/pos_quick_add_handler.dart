import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_state.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/product_entity.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/admin_pos/pos_catalog_view.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_add_to_cart_sheet.dart';

/// Resultado tipado de la evaluación de agregado rápido al carrito POS.
enum PosQuickAddOutcome {
  readyToAdd,
  requiresVariantSelection,
  missingWarehouse,
  outOfStock,
  insufficientStock,
}

/// Decisión determinista para pruebas unitarias y desacoplamiento de UI.
class PosQuickAddDecision {
  final PosQuickAddOutcome outcome;
  final int? availableStock;
  final int currentInCart;

  const PosQuickAddDecision({
    required this.outcome,
    this.availableStock,
    this.currentInCart = 0,
  });
}

/// Centraliza la lógica de pre-validación de agregado rápido en POS,
/// desacoplándola de `AdminPosScreen`. La verdad transaccional ACID final
/// reside en el RPC `process_pos_sale` de PostgreSQL.
abstract final class PosQuickAddHandler {
  static PosQuickAddDecision evaluateDirectAdd({
    required ProductEntity product,
    required String? warehouseId,
    required CartState cartState,
  }) {
    if (product.productVariants.length > 1) {
      return const PosQuickAddDecision(
        outcome: PosQuickAddOutcome.requiresVariantSelection,
      );
    }

    if (!product.stockControl) {
      return const PosQuickAddDecision(outcome: PosQuickAddOutcome.readyToAdd);
    }

    if (warehouseId == null || warehouseId.isEmpty) {
      return const PosQuickAddDecision(
        outcome: PosQuickAddOutcome.missingWarehouse,
      );
    }

    final targetVariant = product.defaultVariant;
    final variantId = targetVariant?.id;
    final cartKey = variantId ?? product.id;

    var warehouseStock = product.getStockForWarehouse(
      warehouseId,
      variantId: variantId,
    );

    if (warehouseStock <= 0 &&
        product.warehouseStockBatches.isEmpty &&
        product.totalStock > 0) {
      warehouseStock = product.totalStock;
    }

    if (warehouseStock <= 0) {
      return const PosQuickAddDecision(
        outcome: PosQuickAddOutcome.outOfStock,
        availableStock: 0,
      );
    }

    final inCartQty = cartState.items[cartKey]?.quantity ?? 0;
    if (inCartQty + 1 > warehouseStock) {
      return PosQuickAddDecision(
        outcome: PosQuickAddOutcome.insufficientStock,
        availableStock: warehouseStock,
        currentInCart: inCartQty,
      );
    }

    return PosQuickAddDecision(
      outcome: PosQuickAddOutcome.readyToAdd,
      availableStock: warehouseStock,
      currentInCart: inCartQty,
    );
  }

  static void handleProductTap(BuildContext context, ProductEntity product) {
    final warehouseId = context.read<PosCubit>().state.selectedWarehouseId;
    final cart = context.read<CartCubit>();
    final decision = evaluateDirectAdd(
      product: product,
      warehouseId: warehouseId,
      cartState: cart.state,
    );

    switch (decision.outcome) {
      case PosQuickAddOutcome.requiresVariantSelection:
        PosAddToCartSheet.show(context, product, warehouseId: warehouseId);
        return;
      case PosQuickAddOutcome.missingWarehouse:
        AppSnackbar.show(
          context,
          message: 'Selecciona un almacén antes de agregar productos a caja.',
          type: SnackbarType.warning,
        );
        return;
      case PosQuickAddOutcome.outOfStock:
        AppSnackbar.show(
          context,
          message: '${product.name} no tiene stock disponible en este almacén.',
          type: SnackbarType.warning,
        );
        return;
      case PosQuickAddOutcome.insufficientStock:
        final available = decision.availableStock ?? 0;
        final inCart = decision.currentInCart;
        AppSnackbar.show(
          context,
          message:
              'Stock insuficiente en este almacén (Disponibles: $available${inCart > 0 ? ', ya en caja: $inCart' : ''}).',
          type: SnackbarType.warning,
        );
        return;
      case PosQuickAddOutcome.readyToAdd:
        if (product.stockControl) {
          cart.addItem(
            product.toCartItem(warehouseStock: decision.availableStock),
          );
        } else {
          cart.addItem(product.toCartItem());
        }
        AppFeedbackService.triggerFeedback();
        return;
    }
  }
}
