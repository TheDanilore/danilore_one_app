import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/core/services/cache/geocoding_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/data/cache/catalog_lru_cache.dart';
import 'package:danilore_one_app/features/catalog/presentation/bloc/product_detail/product_detail_cache.dart';
import 'package:danilore_one_app/features/customers/data/cache/credit_movements_cache.dart';
import 'package:danilore_one_app/features/customers/data/cache/customer_credits_lru_cache.dart';
import 'package:danilore_one_app/features/customers/data/cache/customers_lru_cache.dart';
import 'package:danilore_one_app/features/dashboard/data/cache/dashboard_lru_cache.dart';
import 'package:danilore_one_app/features/inventory/data/cache/entry_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/cache/exit_product_cache.dart';
import 'package:danilore_one_app/features/inventory/data/cache/inventory_lru_cache.dart';
import 'package:danilore_one_app/features/inventory/presentation/widgets/inventory/quick_view/quick_view_product_cache.dart';

/// Observador global de presión de memoria del sistema/navegador.
///
/// Libera cachés de imágenes decodificadas y cachés L1 en RAM automáticamente
/// cuando el SO o navegador reporta escasez de memoria (`didHaveMemoryPressure`).
class MemoryPressureManager with WidgetsBindingObserver {
  MemoryPressureManager._();
  static final MemoryPressureManager instance = MemoryPressureManager._();

  bool _attached = false;

  void attach() {
    if (_attached) return;
    _attached = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void detach() {
    if (!_attached) return;
    _attached = false;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    trimAll();
  }

  /// Libera imágenes en caché y todas las cachés L1 en memoria.
  void trimAll() {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clear();
    imageCache.clearLiveImages();

    CatalogLruCache.instance.clear();
    DashboardLruCache.instance.clear();
    InventoryLruCache.instance.invalidateAll();
    ProductDetailCache.instance.clear();
    EntryProductCache.instance.clear();
    ExitProductCache.instance.clear();
    CreditMovementsCache().clear();
    GeocodingLruCache.instance.clear();
    QuickViewProductCache.instance.clear();

    if (sl.isRegistered<CustomersLruCache>()) {
      sl<CustomersLruCache>().invalidateAll();
    }
    if (sl.isRegistered<CustomerCreditsLruCache>()) {
      sl<CustomerCreditsLruCache>().invalidateAll();
    }
  }
}
