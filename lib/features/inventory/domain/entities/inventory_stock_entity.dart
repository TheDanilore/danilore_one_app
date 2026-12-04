class InventoryBatchItem {
  final String id;
  final String batchNumber;
  final String? expiryDate;
  final int availableQuantity;
  final String warehouseId;
  final String? warehouseName;
  final String? supplierId;
  final String? supplierName;
  final String variantId;
  final String productId;
  final String? productName;
  final String? variantAttrs;
  final String? sku;
  final String? barcode;
  final bool usesBatches;
  final String? imageUrl;

  // Computados
  String status;
  int? daysRemaining;

  InventoryBatchItem({
    required this.id,
    required this.batchNumber,
    this.expiryDate,
    required this.availableQuantity,
    required this.warehouseId,
    this.warehouseName,
    this.supplierId,
    this.supplierName,
    required this.variantId,
    required this.productId,
    this.productName,
    this.variantAttrs,
    this.sku,
    this.barcode,
    required this.usesBatches,
    this.imageUrl,
    this.status = 'sin_vencimiento',
    this.daysRemaining,
    bool computeStatus = true,
  }) {
    if (computeStatus) {
      _computeExpiryStatus();
    }
  }

  void _computeExpiryStatus() {
    if (expiryDate == null) {
      status = 'sin_vencimiento';
      daysRemaining = null;
      return;
    }
    final expiry = DateTime.tryParse(expiryDate!);
    if (expiry == null) {
      status = 'sin_vencimiento';
      daysRemaining = null;
      return;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDate = DateTime(expiry.year, expiry.month, expiry.day);
    final diff = expDate.difference(today).inDays;
    daysRemaining = diff;
    if (diff < 0) {
      status = 'vencido';
    } else if (diff <= 30) {
      status = 'critico';
    } else if (diff <= 90) {
      status = 'proximo';
    } else {
      status = 'normal';
    }
  }
}

class InventoryStockItem {
  final String productId;
  final String productName;
  final String category;
  final String productType;
  final bool usesBatches;
  final bool stockControl;
  final double unitCost;
  final double salePrice;
  final double? wholesalePrice;
  final int wholesaleMinQty;
  final String variantId;
  final String? sku;
  final String? barcode;
  final String attrsText;
  final String? imageUrl;
  final int reorderPoint;
  final int stock;
  final List<InventoryBatchItem> batches;
  final bool isLowStock;

  const InventoryStockItem({
    required this.productId,
    required this.productName,
    required this.category,
    required this.productType,
    required this.usesBatches,
    required this.stockControl,
    required this.unitCost,
    required this.salePrice,
    this.wholesalePrice,
    required this.wholesaleMinQty,
    required this.variantId,
    this.sku,
    this.barcode,
    required this.attrsText,
    this.imageUrl,
    required this.reorderPoint,
    required this.stock,
    required this.batches,
    required this.isLowStock,
  });

  double get profit => salePrice - unitCost;
  double get margin => salePrice > 0 ? (profit / salePrice) * 100 : 0.0;
}

class InventoryStockMetrics {
  final int totalVariants;
  final int totalStock;
  final int lowStockCount;
  final int outOfStockCount;
  final double totalCost;

  const InventoryStockMetrics({
    required this.totalVariants,
    required this.totalStock,
    required this.lowStockCount,
    this.outOfStockCount = 0,
    required this.totalCost,
  });

  static const empty = InventoryStockMetrics(
    totalVariants: 0,
    totalStock: 0,
    lowStockCount: 0,
    outOfStockCount: 0,
    totalCost: 0.0,
  );
}

class InventoryStockPageBundle {
  final List<InventoryStockItem> items;
  final int totalCount;
  final int totalPages;
  final InventoryStockMetrics metrics;

  const InventoryStockPageBundle({
    required this.items,
    required this.totalCount,
    required this.totalPages,
    required this.metrics,
  });
}

class InventoryBatchMetrics {
  final int totalBatches;
  final int vencido;
  final int critico;
  final int proximo;
  final int normal;
  final int sinVencimiento;

  const InventoryBatchMetrics({
    required this.totalBatches,
    required this.vencido,
    required this.critico,
    required this.proximo,
    required this.normal,
    this.sinVencimiento = 0,
  });

  static const empty = InventoryBatchMetrics(
    totalBatches: 0,
    vencido: 0,
    critico: 0,
    proximo: 0,
    normal: 0,
    sinVencimiento: 0,
  );
}

class InventoryBatchesPageBundle {
  final List<InventoryBatchItem> items;
  final int totalCount;
  final int totalPages;
  final InventoryBatchMetrics metrics;

  const InventoryBatchesPageBundle({
    required this.items,
    required this.totalCount,
    required this.totalPages,
    required this.metrics,
  });
}
