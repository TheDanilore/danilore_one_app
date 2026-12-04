import 'package:equatable/equatable.dart';

class InventoryExitEntity extends Equatable {
  final String id;
  final String warehouseId;
  final String? reason;
  final String? notes;
  final String? createdBy;
  final DateTime? createdAt;
  final String? warehouseName;
  final double totalCost;
  final int itemCount;
  final double totalUnits;

  const InventoryExitEntity({
    required this.id,
    required this.warehouseId,
    this.reason,
    this.notes,
    this.createdBy,
    this.createdAt,
    this.warehouseName,
    required this.totalCost,
    required this.itemCount,
    this.totalUnits = 0.0,
  });

  @override
  List<Object?> get props => [
    id,
    warehouseId,
    reason,
    notes,
    createdBy,
    createdAt,
    warehouseName,
    totalCost,
    itemCount,
    totalUnits,
  ];
}
