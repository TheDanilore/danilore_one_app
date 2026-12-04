import 'package:flutter/foundation.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/financial_accounts_repository.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_entry_catalog_cache.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/pos_repository.dart';

/// Bus ligero de invalidación de caché financiera entre módulos.
///
/// Cada operación que debita o abona cuentas (`Entradas`, `Compras`,
/// `Pagos a proveedores`, `Movimientos`, `Turnos` o `POS`) debe llamar a
/// [notifyFinancialChange] para evitar que otros módulos muestren saldos viejos.
class TreasurySyncService {
  TreasurySyncService._();

  static final TreasurySyncService instance = TreasurySyncService._();

  /// Versión monotónica observada por pantallas montadas (ej. `/pos`).
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  /// Invalida cachés L1 financieras/POS/catálogos y notifica a los listeners.
  void notifyFinancialChange() {
    if (sl.isRegistered<FinancialAccountsRepository>()) {
      sl<FinancialAccountsRepository>().invalidateCache();
    }
    if (sl.isRegistered<PosRepository>()) {
      sl<PosRepository>().invalidateCache();
    }
    InventoryEntryCatalogCache.instance.clear();
    version.value++;
  }

  @visibleForTesting
  void resetForTest() {
    version.value = 0;
  }
}
