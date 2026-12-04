import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_stock_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';

abstract class InventoryState extends Equatable {
  const InventoryState();

  @override
  List<Object?> get props => [];
}

class InventoryInitial extends InventoryState {
  const InventoryInitial();
}

class InventoryLoading extends InventoryState {
  const InventoryLoading();
}

class InventoryLoaded extends InventoryState {
  final List<InventoryStockItem> stockItems;
  final List<InventoryBatchItem> batchItems;

  final int currentStockPage;
  final int totalStockPages;
  final int stockPageSize;
  final int totalStockCount;
  final String stockSearchText;
  final String stockCategoryFilter;
  final String
  stockStatusFilter; // 'all', 'low_stock', 'out_of_stock', 'in_stock'
  final List<String> categories;

  final List<WarehouseEntity> warehouses;
  final String? selectedWarehouseId;
  final String selectedWarehouseName;

  final int globalTotalVariants;
  final int globalTotalStock;
  final int globalLowStockCount;
  final int globalOutOfStockCount;
  final double globalTotalCost;

  final int currentBatchPage;
  final int totalBatchPages;
  final int batchPageSize;
  final int totalBatchCount;
  final String batchSearchText;
  final String batchStatusFilter;

  final int countVencido;
  final int countCritico;
  final int countProximo;
  final int countNormal;
  final int countSinVencimiento;

  /// Bandera explícita para evitar bucles infinitos cuando lotes filtrados = 0.
  final bool hasLoadedBatches;

  /// Indicadores no-destructivos de carga en segundo plano (In-Place).
  final bool isSearchingStock;
  final bool isSearchingBatches;

  /// Error no destructivo mostrado sin perder los datos visibles.
  final String? actionError;
  final int actionErrorSeq;

  const InventoryLoaded({
    required this.stockItems,
    required this.batchItems,
    required this.currentStockPage,
    required this.totalStockPages,
    this.stockPageSize = 15,
    this.totalStockCount = 0,
    required this.stockSearchText,
    required this.stockCategoryFilter,
    this.stockStatusFilter = 'all',
    required this.categories,
    this.warehouses = const [],
    this.selectedWarehouseId,
    this.selectedWarehouseName = 'Todos los almacenes',
    required this.globalTotalVariants,
    required this.globalTotalStock,
    required this.globalLowStockCount,
    this.globalOutOfStockCount = 0,
    required this.globalTotalCost,
    required this.currentBatchPage,
    required this.totalBatchPages,
    this.batchPageSize = 15,
    this.totalBatchCount = 0,
    required this.batchSearchText,
    required this.batchStatusFilter,
    required this.countVencido,
    required this.countCritico,
    required this.countProximo,
    required this.countNormal,
    this.countSinVencimiento = 0,
    this.hasLoadedBatches = false,
    this.isSearchingStock = false,
    this.isSearchingBatches = false,
    this.actionError,
    this.actionErrorSeq = 0,
  });

  InventoryLoaded copyWith({
    List<InventoryStockItem>? stockItems,
    List<InventoryBatchItem>? batchItems,
    int? currentStockPage,
    int? totalStockPages,
    int? stockPageSize,
    int? totalStockCount,
    String? stockSearchText,
    String? stockCategoryFilter,
    String? stockStatusFilter,
    List<String>? categories,
    List<WarehouseEntity>? warehouses,
    String? selectedWarehouseId,
    String? selectedWarehouseName,
    bool clearWarehouseId = false,
    int? globalTotalVariants,
    int? globalTotalStock,
    int? globalLowStockCount,
    int? globalOutOfStockCount,
    double? globalTotalCost,
    int? currentBatchPage,
    int? totalBatchPages,
    int? batchPageSize,
    int? totalBatchCount,
    String? batchSearchText,
    String? batchStatusFilter,
    int? countVencido,
    int? countCritico,
    int? countProximo,
    int? countNormal,
    int? countSinVencimiento,
    bool? hasLoadedBatches,
    bool? isSearchingStock,
    bool? isSearchingBatches,
    String? actionError,
    int? actionErrorSeq,
    bool clearActionError = false,
  }) {
    return InventoryLoaded(
      stockItems: stockItems ?? this.stockItems,
      batchItems: batchItems ?? this.batchItems,
      currentStockPage: currentStockPage ?? this.currentStockPage,
      totalStockPages: totalStockPages ?? this.totalStockPages,
      stockPageSize: stockPageSize ?? this.stockPageSize,
      totalStockCount: totalStockCount ?? this.totalStockCount,
      stockSearchText: stockSearchText ?? this.stockSearchText,
      stockCategoryFilter: stockCategoryFilter ?? this.stockCategoryFilter,
      stockStatusFilter: stockStatusFilter ?? this.stockStatusFilter,
      categories: categories ?? this.categories,
      warehouses: warehouses ?? this.warehouses,
      selectedWarehouseId:
          clearWarehouseId
              ? null
              : (selectedWarehouseId ?? this.selectedWarehouseId),
      selectedWarehouseName:
          clearWarehouseId
              ? 'Todos los almacenes'
              : (selectedWarehouseName ?? this.selectedWarehouseName),
      globalTotalVariants: globalTotalVariants ?? this.globalTotalVariants,
      globalTotalStock: globalTotalStock ?? this.globalTotalStock,
      globalLowStockCount: globalLowStockCount ?? this.globalLowStockCount,
      globalOutOfStockCount:
          globalOutOfStockCount ?? this.globalOutOfStockCount,
      globalTotalCost: globalTotalCost ?? this.globalTotalCost,
      currentBatchPage: currentBatchPage ?? this.currentBatchPage,
      totalBatchPages: totalBatchPages ?? this.totalBatchPages,
      batchPageSize: batchPageSize ?? this.batchPageSize,
      totalBatchCount: totalBatchCount ?? this.totalBatchCount,
      batchSearchText: batchSearchText ?? this.batchSearchText,
      batchStatusFilter: batchStatusFilter ?? this.batchStatusFilter,
      countVencido: countVencido ?? this.countVencido,
      countCritico: countCritico ?? this.countCritico,
      countProximo: countProximo ?? this.countProximo,
      countNormal: countNormal ?? this.countNormal,
      countSinVencimiento: countSinVencimiento ?? this.countSinVencimiento,
      hasLoadedBatches: hasLoadedBatches ?? this.hasLoadedBatches,
      isSearchingStock: isSearchingStock ?? this.isSearchingStock,
      isSearchingBatches: isSearchingBatches ?? this.isSearchingBatches,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionErrorSeq: actionErrorSeq ?? this.actionErrorSeq,
    );
  }

  @override
  List<Object?> get props => [
    stockItems,
    batchItems,
    currentStockPage,
    totalStockPages,
    stockPageSize,
    totalStockCount,
    stockSearchText,
    stockCategoryFilter,
    stockStatusFilter,
    categories,
    warehouses,
    selectedWarehouseId,
    selectedWarehouseName,
    globalTotalVariants,
    globalTotalStock,
    globalLowStockCount,
    globalOutOfStockCount,
    globalTotalCost,
    currentBatchPage,
    totalBatchPages,
    batchPageSize,
    totalBatchCount,
    batchSearchText,
    batchStatusFilter,
    countVencido,
    countCritico,
    countProximo,
    countNormal,
    countSinVencimiento,
    hasLoadedBatches,
    isSearchingStock,
    isSearchingBatches,
    actionError,
    actionErrorSeq,
  ];
}

class InventoryError extends InventoryState {
  final String message;
  const InventoryError(this.message);

  @override
  List<Object?> get props => [message];
}
