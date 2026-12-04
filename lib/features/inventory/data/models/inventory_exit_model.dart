import 'package:danilore_one_app/features/inventory/domain/entities/inventory_exit_entity.dart';

class InventoryExitModel {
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

  InventoryExitModel({
    required this.id,
    required this.warehouseId,
    this.reason,
    this.notes,
    this.createdBy,
    this.createdAt,
    this.warehouseName,
    this.totalCost = 0.0,
    this.itemCount = 0,
    this.totalUnits = 0.0,
  });

  factory InventoryExitModel.fromJson(Map<String, dynamic> json) {
    final itemsList = json['inventory_exit_items'] as List?;
    double computedCost = 0.0;
    double computedUnits = 0.0;
    if (itemsList != null) {
      for (final item in itemsList) {
        if (item is Map) {
          final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
          final cost = (item['unit_cost'] as num?)?.toDouble() ?? 0.0;
          computedUnits += qty;
          computedCost += qty * cost;
        }
      }
    }

    final warehousesMap = json['warehouses'];
    final joinedWarehouseName =
        warehousesMap is Map ? warehousesMap['name'] as String? : null;

    return InventoryExitModel(
      id: json['id'] as String,
      warehouseId: json['warehouse_id'] as String? ?? '',
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt:
          json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null,
      warehouseName: json['warehouse_name'] as String? ?? joinedWarehouseName,
      totalCost:
          json['total_cost'] != null
              ? (json['total_cost'] as num).toDouble()
              : computedCost,
      itemCount:
          json['item_count'] != null
              ? (json['item_count'] as num).toInt()
              : (itemsList?.length ?? 0),
      totalUnits:
          json['total_units'] != null
              ? (json['total_units'] as num).toDouble()
              : computedUnits,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'warehouse_id': warehouseId,
      'reason': reason,
      'notes': notes,
      'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  InventoryExitModel copyWith({
    String? id,
    String? warehouseId,
    String? reason,
    String? notes,
    String? createdBy,
    DateTime? createdAt,
    String? warehouseName,
    double? totalCost,
    int? itemCount,
    double? totalUnits,
  }) {
    return InventoryExitModel(
      id: id ?? this.id,
      warehouseId: warehouseId ?? this.warehouseId,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      warehouseName: warehouseName ?? this.warehouseName,
      totalCost: totalCost ?? this.totalCost,
      itemCount: itemCount ?? this.itemCount,
      totalUnits: totalUnits ?? this.totalUnits,
    );
  }

  InventoryExitEntity toEntity() {
    return InventoryExitEntity(
      id: id,
      warehouseId: warehouseId,
      reason: reason,
      notes: notes,
      createdBy: createdBy,
      createdAt: createdAt,
      warehouseName: warehouseName,
      totalCost: totalCost,
      itemCount: itemCount,
      totalUnits: totalUnits,
    );
  }
}
