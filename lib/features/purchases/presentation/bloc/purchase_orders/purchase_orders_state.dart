import 'package:equatable/equatable.dart';

abstract class PurchaseOrdersState extends Equatable {
  static const int pageSize = 15;
  const PurchaseOrdersState();

  @override
  List<Object?> get props => [];
}

class PurchaseOrdersInitial extends PurchaseOrdersState {}

class PurchaseOrdersLoading extends PurchaseOrdersState {
  final List<dynamic> currentOrders;
  final String searchText;
  final String statusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final DateTime? startDate;
  final DateTime? endDate;
  final int currentPage;
  final int totalCount;
  final int pageSize;
  final double totalAmount;
  final int pendingCount;
  final double totalDebt;
  final String sortBy;
  final bool sortAscending;

  const PurchaseOrdersLoading({
    this.currentOrders = const [],
    this.searchText = '',
    this.statusFilter = 'Todos',
    this.warehouseFilter = 'Todos',
    this.availableWarehouses = const ['Todos'],
    this.startDate,
    this.endDate,
    this.currentPage = 0,
    this.totalCount = 0,
    this.pageSize = PurchaseOrdersState.pageSize,
    this.totalAmount = 0.0,
    this.pendingCount = 0,
    this.totalDebt = 0.0,
    this.sortBy = 'created_at',
    this.sortAscending = false,
  });

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  @override
  List<Object?> get props => [
    currentOrders,
    searchText,
    statusFilter,
    warehouseFilter,
    availableWarehouses,
    startDate,
    endDate,
    currentPage,
    totalCount,
    pageSize,
    totalAmount,
    pendingCount,
    totalDebt,
    sortBy,
    sortAscending,
  ];
}

class PurchaseOrdersLoaded extends PurchaseOrdersState {
  final List<dynamic> orders;
  final String searchText;
  final String statusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final DateTime? startDate;
  final DateTime? endDate;
  final int currentPage;
  final int totalCount;
  final int pageSize;
  final double totalAmount;
  final int pendingCount;
  final double totalDebt;
  final String sortBy;
  final bool sortAscending;

  const PurchaseOrdersLoaded({
    required this.orders,
    required this.searchText,
    required this.statusFilter,
    this.warehouseFilter = 'Todos',
    this.availableWarehouses = const ['Todos'],
    this.startDate,
    this.endDate,
    required this.currentPage,
    required this.totalCount,
    this.pageSize = PurchaseOrdersState.pageSize,
    this.totalAmount = 0.0,
    this.pendingCount = 0,
    this.totalDebt = 0.0,
    this.sortBy = 'created_at',
    this.sortAscending = false,
  });

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  PurchaseOrdersLoaded copyWith({
    List<dynamic>? orders,
    String? searchText,
    String? statusFilter,
    String? warehouseFilter,
    List<String>? availableWarehouses,
    DateTime? startDate,
    DateTime? endDate,
    int? currentPage,
    int? totalCount,
    int? pageSize,
    double? totalAmount,
    int? pendingCount,
    double? totalDebt,
    String? sortBy,
    bool? sortAscending,
    bool clearDateRange = false,
  }) {
    return PurchaseOrdersLoaded(
      orders: orders ?? this.orders,
      searchText: searchText ?? this.searchText,
      statusFilter: statusFilter ?? this.statusFilter,
      warehouseFilter: warehouseFilter ?? this.warehouseFilter,
      availableWarehouses: availableWarehouses ?? this.availableWarehouses,
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      currentPage: currentPage ?? this.currentPage,
      totalCount: totalCount ?? this.totalCount,
      pageSize: pageSize ?? this.pageSize,
      totalAmount: totalAmount ?? this.totalAmount,
      pendingCount: pendingCount ?? this.pendingCount,
      totalDebt: totalDebt ?? this.totalDebt,
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }

  @override
  List<Object?> get props => [
    orders,
    searchText,
    statusFilter,
    warehouseFilter,
    availableWarehouses,
    startDate,
    endDate,
    currentPage,
    totalCount,
    pageSize,
    totalAmount,
    pendingCount,
    totalDebt,
    sortBy,
    sortAscending,
  ];
}

class PurchaseOrdersError extends PurchaseOrdersState {
  final String message;
  final List<dynamic> currentOrders;
  final String searchText;
  final String statusFilter;
  final String warehouseFilter;
  final List<String> availableWarehouses;
  final DateTime? startDate;
  final DateTime? endDate;
  final int currentPage;
  final int totalCount;
  final int pageSize;
  final double totalAmount;
  final int pendingCount;
  final double totalDebt;
  final String sortBy;
  final bool sortAscending;

  const PurchaseOrdersError({
    required this.message,
    this.currentOrders = const [],
    this.searchText = '',
    this.statusFilter = 'Todos',
    this.warehouseFilter = 'Todos',
    this.availableWarehouses = const ['Todos'],
    this.startDate,
    this.endDate,
    this.currentPage = 0,
    this.totalCount = 0,
    this.pageSize = PurchaseOrdersState.pageSize,
    this.totalAmount = 0.0,
    this.pendingCount = 0,
    this.totalDebt = 0.0,
    this.sortBy = 'created_at',
    this.sortAscending = false,
  });

  int get totalPages => totalCount == 0 ? 1 : (totalCount / pageSize).ceil();

  @override
  List<Object?> get props => [
    message,
    currentOrders,
    searchText,
    statusFilter,
    warehouseFilter,
    availableWarehouses,
    startDate,
    endDate,
    currentPage,
    totalCount,
    pageSize,
    totalAmount,
    pendingCount,
    totalDebt,
    sortBy,
    sortAscending,
  ];
}

class PurchaseOrderActionLoading extends PurchaseOrdersState {}

class PurchaseOrderActionSuccess extends PurchaseOrdersState {
  final String message;
  final String orderId;
  final double? newAmountPaid;
  final String? newPaymentMethod;

  const PurchaseOrderActionSuccess({
    required this.message,
    required this.orderId,
    this.newAmountPaid,
    this.newPaymentMethod,
  });

  @override
  List<Object?> get props => [
    message,
    orderId,
    newAmountPaid,
    newPaymentMethod,
  ];
}

class PurchaseOrderActionError extends PurchaseOrdersState {
  final String message;

  const PurchaseOrderActionError({required this.message});

  @override
  List<Object?> get props => [message];
}
