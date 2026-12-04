import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_item_entity.dart';

/// Validador puro de reglas de negocio previas al envío del formulario de entrada.
class InventoryEntryValidator {
  const InventoryEntryValidator._();

  static String? validate({
    required String? selectedWarehouseId,
    required String? purchaseOrderId,
    required String paymentMode,
    required String? selectedAccountId,
    required List<FinancialAccountEntity> accounts,
    required Map<String, String> activeShiftsByAccount,
    required bool shiftsLoadFailed,
    required String? selectedSupplierId,
    required List<InventoryEntryItemEntity> items,
  }) {
    if (selectedWarehouseId == null || selectedWarehouseId.isEmpty) {
      return 'Seleccione el almacén de destino';
    }

    if (items.isEmpty) {
      return 'Debe agregar al menos un producto para registrar la entrada';
    }

    if (purchaseOrderId == null) {
      if (paymentMode == 'CONTADO') {
        if (selectedAccountId == null || accounts.isEmpty) {
          return 'Seleccione la cuenta financiera para pagar';
        }

        final selectedAcc =
            accounts.where((a) => a.id == selectedAccountId).firstOrNull;
        if (selectedAcc == null) {
          return 'La cuenta financiera seleccionada no es válida';
        }

        if (selectedAcc.type.toUpperCase() == 'CAJA') {
          if (shiftsLoadFailed) {
            return 'No se pudo verificar el turno de caja por falta de conexión. Reintenta actualizar los turnos.';
          }
          final hasOpenShift = activeShiftsByAccount.containsKey(
            selectedAcc.id,
          );
          if (!hasOpenShift) {
            return 'La caja seleccionada ("${selectedAcc.name}") no tiene un turno abierto. Debe abrir un turno de caja para realizar pagos al contado.';
          }
        }

        final totalAmount = items.fold<double>(
          0.0,
          (sum, item) => sum + (item.quantity * item.unitCost),
        );
        if (selectedAcc.balance < totalAmount) {
          return 'Saldo insuficiente en "${selectedAcc.name}". Saldo disponible: S/ ${selectedAcc.balance.toStringAsFixed(2)} - Total requerido: S/ ${totalAmount.toStringAsFixed(2)}';
        }
      }

      if (paymentMode == 'CRÉDITO' &&
          (selectedSupplierId == null || selectedSupplierId.isEmpty)) {
        return 'Seleccione un proveedor para compra a crédito';
      }
    }

    for (final item in items) {
      if (item.quantity <= 0) {
        return 'La cantidad de "${item.productName}" debe ser mayor a cero.';
      }
      if (item.unitCost < 0) {
        return 'El costo unitario de "${item.productName}" no puede ser negativo.';
      }
      if (item.usesBatches &&
          (item.batchNumber == 'DEFAULT' || item.batchNumber.trim().isEmpty)) {
        return 'El producto "${item.productName}" requiere un lote válido.';
      }
    }

    return null;
  }
}
