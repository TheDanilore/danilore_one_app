import 'package:flutter/material.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_state.dart';

/// ViewModel ligero para [PurchaseOrdersScreen].
/// Expone directamente los KPIs globales calculados por el servidor y el estado de ordenamiento.
class PurchaseOrdersViewModel {
  final PurchaseOrdersCubit cubit;
  final PurchaseOrdersState state;

  const PurchaseOrdersViewModel(this.cubit, this.state);

  double get totalAmountFiltered {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).totalAmount;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).totalAmount;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).totalAmount;
    }
    return 0.0;
  }

  int get pendingCountFiltered {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).pendingCount;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).pendingCount;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).pendingCount;
    }
    return 0;
  }

  double get totalDebtFiltered {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).totalDebt;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).totalDebt;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).totalDebt;
    }
    return 0.0;
  }

  String get sortBy {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).sortBy;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).sortBy;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).sortBy;
    }
    return 'created_at';
  }

  bool get sortAscending {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).sortAscending;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).sortAscending;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).sortAscending;
    }
    return false;
  }

  String get errorMessage {
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).message;
    }
    return '';
  }

  void clearError() => cubit.clearError();

  bool get isLoading =>
      (state is PurchaseOrdersLoading &&
          (state as PurchaseOrdersLoading).currentOrders.isEmpty) ||
      state is PurchaseOrdersInitial;

  bool get isBackgroundLoading =>
      state is PurchaseOrdersLoading &&
      (state as PurchaseOrdersLoading).currentOrders.isNotEmpty;

  List<dynamic> get orders {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).orders;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).currentOrders;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).currentOrders;
    }
    return const [];
  }

  int get totalCount {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).totalCount;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).totalCount;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).totalCount;
    }
    return orders.length;
  }

  String get searchText {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).searchText;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).searchText;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).searchText;
    }
    return '';
  }

  String get statusFilter {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).statusFilter;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).statusFilter;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).statusFilter;
    }
    return 'Todos';
  }

  String get warehouseFilter {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).warehouseFilter;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).warehouseFilter;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).warehouseFilter;
    }
    return 'Todos';
  }

  List<String> get availableWarehouses {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).availableWarehouses;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).availableWarehouses;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).availableWarehouses;
    }
    return const ['Todos'];
  }

  DateTimeRange? get dateRange {
    DateTime? start;
    DateTime? end;
    if (state is PurchaseOrdersLoaded) {
      start = (state as PurchaseOrdersLoaded).startDate;
      end = (state as PurchaseOrdersLoaded).endDate;
    } else if (state is PurchaseOrdersLoading) {
      start = (state as PurchaseOrdersLoading).startDate;
      end = (state as PurchaseOrdersLoading).endDate;
    } else if (state is PurchaseOrdersError) {
      start = (state as PurchaseOrdersError).startDate;
      end = (state as PurchaseOrdersError).endDate;
    }
    if (start != null && end != null) {
      return DateTimeRange(start: start, end: end);
    }
    return null;
  }

  int get currentPage {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).currentPage;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).currentPage;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).currentPage;
    }
    return 0;
  }

  int get totalPages {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).totalPages;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).totalPages;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).totalPages;
    }
    return 1;
  }

  int get pageSize {
    if (state is PurchaseOrdersLoaded) {
      return (state as PurchaseOrdersLoaded).pageSize;
    }
    if (state is PurchaseOrdersLoading) {
      return (state as PurchaseOrdersLoading).pageSize;
    }
    if (state is PurchaseOrdersError) {
      return (state as PurchaseOrdersError).pageSize;
    }
    return PurchaseOrdersState.pageSize;
  }

  void loadOrders({bool reset = false}) => cubit.loadOrders(refresh: reset);
  void setSearchText(String v) => cubit.setSearchText(v);
  void setStatusFilter(String v) => cubit.setStatusFilter(v);
  void setWarehouseFilter(String v) => cubit.setWarehouseFilter(v);
  void setDateRange(DateTimeRange? v) => cubit.setDateRange(v?.start, v?.end);
  void setPage(int p) => cubit.setPage(p);
  void setPageSize(int s) => cubit.setPageSize(s);
  void setSort(String col, [bool? asc]) => cubit.setSort(col, asc);

  Future<void> updateOrderStatus(String id, String status) async {
    await cubit.updateOrderStatus(id, status);
  }
}
