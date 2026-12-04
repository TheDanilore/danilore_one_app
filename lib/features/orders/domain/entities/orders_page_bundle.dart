import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/orders/domain/entities/order_entity.dart';

/// Métricas agregadas del conjunto filtrado completo (calculadas en PostgreSQL).
class OrdersKpis extends Equatable {
  final double totalBilled;
  final int pendingCount;
  final double pendingDebt;

  const OrdersKpis({
    this.totalBilled = 0.0,
    this.pendingCount = 0,
    this.pendingDebt = 0.0,
  });

  @override
  List<Object?> get props => [totalBilled, pendingCount, pendingDebt];
}

/// Respuesta unificada (1 RTT) para el listado paginado de pedidos y sus KPIs.
class OrdersPageBundle extends Equatable {
  final List<OrderEntity> orders;
  final int total;
  final OrdersKpis kpis;

  const OrdersPageBundle({
    required this.orders,
    required this.total,
    this.kpis = const OrdersKpis(),
  });

  @override
  List<Object?> get props => [orders, total, kpis];
}
