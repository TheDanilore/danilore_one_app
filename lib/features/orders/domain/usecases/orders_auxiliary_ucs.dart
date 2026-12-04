import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/data/models/batch_assignment_model.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_item_entity.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';

@lazySingleton
class GetCachedOrderUc {
  final OrdersRepository repository;
  GetCachedOrderUc(this.repository);

  OrderEntity? call(String orderId) => repository.getCachedOrder(orderId);
}

@lazySingleton
class GetCachedOrderItemsUc {
  final OrdersRepository repository;
  GetCachedOrderItemsUc(this.repository);

  List<OrderItemEntity>? call(String orderId) =>
      repository.getCachedOrderItems(orderId);
}

@lazySingleton
class FetchBatchesForVariantUc {
  final OrdersRepository repository;
  FetchBatchesForVariantUc(this.repository);

  Future<Either<Failure, List<BatchAssignmentModel>>> call(
    String variantId,
    String warehouseId,
  ) => repository.fetchBatchesForVariant(variantId, warehouseId);
}

@lazySingleton
class ShareOrderTicketPdfUc {
  final OrdersRepository repository;
  ShareOrderTicketPdfUc(this.repository);

  Future<Either<Failure, void>> call({
    required OrderEntity order,
    required String businessName,
    required String taxId,
    required String address,
    required String phone,
  }) => repository.shareOrderTicketPdf(
    order: order,
    businessName: businessName,
    taxId: taxId,
    address: address,
    phone: phone,
  );
}
