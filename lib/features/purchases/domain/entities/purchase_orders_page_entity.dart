import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/purchase_order_entity.dart';

class PurchaseOrdersPageEntity extends Equatable {
  final List<PurchaseOrderEntity> orders;
  final int totalCount;
  final double totalAmount;
  final int pendingCount;
  final double totalDebt;

  const PurchaseOrdersPageEntity({
    required this.orders,
    required this.totalCount,
    required this.totalAmount,
    required this.pendingCount,
    required this.totalDebt,
  });

  @override
  List<Object?> get props => [
    orders,
    totalCount,
    totalAmount,
    pendingCount,
    totalDebt,
  ];
}
