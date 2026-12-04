import 'package:danilore_one_app/features/inventory/presentation/bloc/inventory_exit_form/inventory_exit_form_state.dart';

/// Validador puro de reglas de negocio previas al envío del formulario de salida.
class InventoryExitValidator {
  const InventoryExitValidator._();

  static String? validate({
    required String? selectedWarehouseId,
    required String selectedReason,
    required List<ExitItemUI> items,
  }) {
    if (selectedWarehouseId == null || selectedWarehouseId.trim().isEmpty) {
      return 'Seleccione el almacén de origen.';
    }

    if (selectedReason.trim().isEmpty) {
      return 'Seleccione un motivo de salida.';
    }

    if (items.isEmpty) {
      return 'Debe agregar al menos un producto para registrar la salida.';
    }

    final qtyByBatchId = <String, double>{};
    final availableByBatchId = <String, double>{};
    final nameByBatchId = <String, String>{};

    for (final item in items) {
      final batch = item.selectedBatch;
      final batchId = batch?['id']?.toString().trim();
      final batchNumber = batch?['batch_number']?.toString().trim();

      if (batch == null || batchId == null || batchId.isEmpty) {
        return 'El producto "${item.product.name}" no tiene un lote de origen válido seleccionado.';
      }

      if (item.product.usesBatches &&
          (batchNumber == null ||
              batchNumber.isEmpty ||
              batchNumber == 'DEFAULT')) {
        return 'El producto "${item.product.name}" requiere seleccionar un lote específico.';
      }

      if (item.quantity <= 0) {
        return 'La cantidad de "${item.product.name}" debe ser mayor a cero.';
      }

      if (item.unitCost < 0) {
        return 'El costo unitario de "${item.product.name}" no puede ser negativo.';
      }

      qtyByBatchId[batchId] = (qtyByBatchId[batchId] ?? 0.0) + item.quantity;
      final available = (batch['available_quantity'] as num?)?.toDouble();
      if (available != null) {
        availableByBatchId[batchId] = available;
      }
      nameByBatchId[batchId] = item.product.name;
    }

    for (final entry in qtyByBatchId.entries) {
      final available = availableByBatchId[entry.key];
      if (available != null && entry.value > available + 1e-6) {
        final name = nameByBatchId[entry.key] ?? 'producto';
        return 'La cantidad total para "$name" (${entry.value}) supera el stock disponible ($available).';
      }
    }

    return null;
  }
}
