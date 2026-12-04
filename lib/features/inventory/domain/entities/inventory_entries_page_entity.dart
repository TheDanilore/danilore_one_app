import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';

/// Resultado paginado del historial de entradas de inventario con KPI agregado.
class InventoryEntriesPageEntity extends Equatable {
  final List<InventoryEntryEntity> items;
  final int totalCount;
  final double totalInvestment;

  const InventoryEntriesPageEntity({
    required this.items,
    required this.totalCount,
    required this.totalInvestment,
  });

  @override
  List<Object?> get props => [items, totalCount, totalInvestment];
}
