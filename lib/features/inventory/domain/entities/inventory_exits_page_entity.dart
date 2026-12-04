import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';

class InventoryExitsPageEntity extends Equatable {
  final List<InventoryExitEntity> items;
  final int totalCount;
  final double totalCost;
  final int totalUnits;

  const InventoryExitsPageEntity({
    required this.items,
    required this.totalCount,
    required this.totalCost,
    required this.totalUnits,
  });

  @override
  List<Object?> get props => [items, totalCount, totalCost, totalUnits];
}
