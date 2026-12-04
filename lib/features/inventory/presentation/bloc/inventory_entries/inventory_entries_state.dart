import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/inventory_entry_entity.dart';

abstract class InventoryEntriesState extends Equatable {
  const InventoryEntriesState();

  @override
  List<Object?> get props => [];
}

class InventoryEntriesInitial extends InventoryEntriesState {}

class InventoryEntriesLoading extends InventoryEntriesState {}

class InventoryEntriesLoaded extends InventoryEntriesState {
  final List<InventoryEntryEntity> entries;
  final String searchQuery;
  final String warehouseFilter;
  final DateTimeRange? dateRange;
  final List<String> availableWarehouses;
  final int currentPage;
  final int totalCount;
  final int totalPages;
  final double totalInvestment;
  final String? sortBy;
  final bool sortAscending;
  final bool isBackgroundLoading;
  final String? backgroundErrorMessage;

  const InventoryEntriesLoaded({
    required this.entries,
    required this.searchQuery,
    required this.warehouseFilter,
    this.dateRange,
    required this.availableWarehouses,
    required this.currentPage,
    required this.totalCount,
    required this.totalPages,
    this.totalInvestment = 0.0,
    this.sortBy,
    this.sortAscending = false,
    this.isBackgroundLoading = false,
    this.backgroundErrorMessage,
  });

  InventoryEntriesLoaded copyWith({
    List<InventoryEntryEntity>? entries,
    String? searchQuery,
    String? warehouseFilter,
    DateTimeRange? dateRange,
    List<String>? availableWarehouses,
    int? currentPage,
    int? totalCount,
    int? totalPages,
    double? totalInvestment,
    String? sortBy,
    bool? sortAscending,
    bool? isBackgroundLoading,
    String? backgroundErrorMessage,
    bool clearDateRange = false,
    bool clearBackgroundError = false,
  }) {
    return InventoryEntriesLoaded(
      entries: entries ?? this.entries,
      searchQuery: searchQuery ?? this.searchQuery,
      warehouseFilter: warehouseFilter ?? this.warehouseFilter,
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      availableWarehouses: availableWarehouses ?? this.availableWarehouses,
      currentPage: currentPage ?? this.currentPage,
      totalCount: totalCount ?? this.totalCount,
      totalPages: totalPages ?? this.totalPages,
      totalInvestment: totalInvestment ?? this.totalInvestment,
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
      isBackgroundLoading: isBackgroundLoading ?? this.isBackgroundLoading,
      backgroundErrorMessage:
          clearBackgroundError
              ? null
              : (backgroundErrorMessage ?? this.backgroundErrorMessage),
    );
  }

  @override
  List<Object?> get props => [
    entries,
    searchQuery,
    warehouseFilter,
    dateRange,
    availableWarehouses,
    currentPage,
    totalCount,
    totalPages,
    totalInvestment,
    sortBy,
    sortAscending,
    isBackgroundLoading,
    backgroundErrorMessage,
  ];
}

class InventoryEntriesError extends InventoryEntriesState {
  final String message;

  const InventoryEntriesError(this.message);

  @override
  List<Object?> get props => [message];
}
