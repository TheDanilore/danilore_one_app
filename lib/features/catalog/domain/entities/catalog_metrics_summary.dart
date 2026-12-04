import 'package:equatable/equatable.dart';

/// Resumen global de métricas del catálogo filtrado devuelto en 1 RTT por
/// `get_admin_catalog_page_rpc` (evita métricas truncadas a la página actual).
class CatalogMetricsSummary extends Equatable {
  final int totalCount;
  final int inStockCount;
  final int outOfStockCount;
  final int lowStockCount;
  final int totalUnits;

  const CatalogMetricsSummary({
    required this.totalCount,
    required this.inStockCount,
    required this.outOfStockCount,
    required this.lowStockCount,
    required this.totalUnits,
  });

  const CatalogMetricsSummary.empty()
    : totalCount = 0,
      inStockCount = 0,
      outOfStockCount = 0,
      lowStockCount = 0,
      totalUnits = 0;

  factory CatalogMetricsSummary.fromJson(Map<String, dynamic> json) {
    return CatalogMetricsSummary(
      totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
      inStockCount: (json['in_stock_count'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['out_of_stock_count'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['low_stock_count'] as num?)?.toInt() ?? 0,
      totalUnits: (json['total_units'] as num?)?.toInt() ?? 0,
    );
  }

  CatalogMetricsSummary copyWith({
    int? totalCount,
    int? inStockCount,
    int? outOfStockCount,
    int? lowStockCount,
    int? totalUnits,
  }) {
    return CatalogMetricsSummary(
      totalCount: totalCount ?? this.totalCount,
      inStockCount: inStockCount ?? this.inStockCount,
      outOfStockCount: outOfStockCount ?? this.outOfStockCount,
      lowStockCount: lowStockCount ?? this.lowStockCount,
      totalUnits: totalUnits ?? this.totalUnits,
    );
  }

  @override
  List<Object?> get props => [
    totalCount,
    inStockCount,
    outOfStockCount,
    lowStockCount,
    totalUnits,
  ];
}
