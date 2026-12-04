import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';

class OrdersState extends Equatable {
  final List<OrderEntity> orders;
  final int totalRecords;
  final OrdersKpis kpis;
  final bool isLoading;
  final bool isBackgroundLoading;
  final String errorMessage;
  final Set<String> processingOrders;
  final String? generatingPdfOrderId;
  final String statusFilter;
  final String paymentStatusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final Map<String, String> warehouseIdsByName;
  final DateTime? startDate;
  final DateTime? endDate;
  final String searchQuery;
  final int currentPage;
  final int pageSize;
  final String? customerIdFilter;
  final String? actionError;

  const OrdersState({
    this.orders = const [],
    this.totalRecords = 0,
    this.kpis = const OrdersKpis(),
    this.isLoading = false,
    this.isBackgroundLoading = false,
    this.errorMessage = '',
    this.actionError,
    this.processingOrders = const {},
    this.generatingPdfOrderId,
    this.statusFilter = 'ALL',
    this.paymentStatusFilter = 'ALL',
    this.warehouseFilter = 'Todos',
    this.availableWarehouses = const ['Todos'],
    this.warehouseIdsByName = const {},
    this.startDate,
    this.endDate,
    this.searchQuery = '',
    this.currentPage = 0,
    this.pageSize = 15,
    this.customerIdFilter,
  });

  OrdersState copyWith({
    List<OrderEntity>? orders,
    int? totalRecords,
    OrdersKpis? kpis,
    bool? isLoading,
    bool? isBackgroundLoading,
    String? errorMessage,
    String? actionError,
    bool clearActionError = false,
    Set<String>? processingOrders,
    String? generatingPdfOrderId,
    bool clearPdfOrderId = false,
    String? statusFilter,
    String? paymentStatusFilter,
    String? warehouseFilter,
    List<String>? availableWarehouses,
    Map<String, String>? warehouseIdsByName,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDates = false,
    String? searchQuery,
    int? currentPage,
    int? pageSize,
    String? customerIdFilter,
    bool clearCustomerId = false,
  }) {
    return OrdersState(
      orders: orders ?? this.orders,
      totalRecords: totalRecords ?? this.totalRecords,
      kpis: kpis ?? this.kpis,
      isLoading: isLoading ?? this.isLoading,
      isBackgroundLoading: isBackgroundLoading ?? this.isBackgroundLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      processingOrders: processingOrders ?? this.processingOrders,
      generatingPdfOrderId:
          clearPdfOrderId
              ? null
              : (generatingPdfOrderId ?? this.generatingPdfOrderId),
      statusFilter: statusFilter ?? this.statusFilter,
      paymentStatusFilter: paymentStatusFilter ?? this.paymentStatusFilter,
      warehouseFilter: warehouseFilter ?? this.warehouseFilter,
      availableWarehouses: availableWarehouses ?? this.availableWarehouses,
      warehouseIdsByName: warehouseIdsByName ?? this.warehouseIdsByName,
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      searchQuery: searchQuery ?? this.searchQuery,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      customerIdFilter:
          clearCustomerId ? null : (customerIdFilter ?? this.customerIdFilter),
    );
  }

  @override
  List<Object?> get props => [
    orders,
    totalRecords,
    kpis,
    isLoading,
    isBackgroundLoading,
    errorMessage,
    actionError,
    processingOrders,
    generatingPdfOrderId,
    statusFilter,
    paymentStatusFilter,
    warehouseFilter,
    availableWarehouses,
    warehouseIdsByName,
    startDate,
    endDate,
    searchQuery,
    currentPage,
    pageSize,
    customerIdFilter,
  ];

  static const int defaultPageSize = 15;

  int get totalPages =>
      totalRecords == 0 ? 1 : (totalRecords / pageSize).ceil();

  String? get selectedWarehouseId {
    if (warehouseFilter == 'Todos' || warehouseFilter == 'TODOS') return null;
    return warehouseIdsByName[warehouseFilter];
  }

  bool isOrderProcessing(String id) => processingOrders.contains(id);

  bool isGeneratingPDF(String id) => generatingPdfOrderId == id;

  double get totalBilled => kpis.totalBilled;

  int get globalPendingCount => kpis.pendingCount;

  double get globalPendingDebt => kpis.pendingDebt;
}
