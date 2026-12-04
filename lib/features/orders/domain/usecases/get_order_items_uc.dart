import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class GetOrderItemsUc {
  final OrdersRepository repository;

  GetOrderItemsUc(this.repository);

  Future<Either<Failure, List<OrderItemEntity>>> call(String orderId) {
    return repository.getOrderItems(orderId);
  }

  Future<
    Either<
      Failure,
      ({
        List<CartItemEntity> validItems,
        List<String> outOfStock,
        List<String> priceChanged,
      })
    >
  >
  validateReorderItems(List<OrderItemEntity> items) {
    return repository.validateReorderItems(items);
  }
}
