import 'package:equatable/equatable.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';

abstract class SupplierCreditMovementsState extends Equatable {
  final String supplierId;
  final String supplierName;
  final String? supplierTaxId;
  final String? supplierPhone;
  final double currentDebt;
  final double creditLimit;
  final bool isAccountActive;
  final bool isAccountLoaded;
  final MovementDateFilter dateFilter;
  final String typeFilter; // 'ALL' | 'PAYMENT' | 'CHARGE'
  final int currentPage;
  final int pageSize;
  final int totalCount;
  final double totalCharged;
  final double totalPaid;
  final int chargeCount;
  final int paymentCount;

  const SupplierCreditMovementsState({
    this.supplierId = '',
    this.supplierName = '',
    this.supplierTaxId,
    this.supplierPhone,
    this.currentDebt = 0.0,
    this.creditLimit = 0.0,
    this.isAccountActive = true,
    this.isAccountLoaded = false,
    this.dateFilter = MovementDateFilter.allTime,
    this.typeFilter = 'ALL',
    this.currentPage = 0,
    this.pageSize = 15,
    this.totalCount = 0,
    this.totalCharged = 0.0,
    this.totalPaid = 0.0,
    this.chargeCount = 0,
    this.paymentCount = 0,
  });

  double get debtPercent =>
      creditLimit > 0 ? (currentDebt / creditLimit).clamp(0.0, 1.0) : 0.0;

  int get totalPages =>
      totalCount <= 0 ? 1 : (totalCount / pageSize).ceil().clamp(1, 99999);

  List<SupplierCreditMovementEntity> get visibleMovements => const [];

  @override
  List<Object?> get props => [
    supplierId,
    supplierName,
    supplierTaxId,
    supplierPhone,
    currentDebt,
    creditLimit,
    isAccountActive,
    isAccountLoaded,
    dateFilter,
    typeFilter,
    currentPage,
    pageSize,
    totalCount,
    totalCharged,
    totalPaid,
    chargeCount,
    paymentCount,
  ];
}

class SupplierCreditMovementsInitial extends SupplierCreditMovementsState {
  const SupplierCreditMovementsInitial({
    super.supplierId,
    super.supplierName,
    super.supplierTaxId,
    super.supplierPhone,
    super.currentDebt,
    super.creditLimit,
    super.isAccountActive,
    super.isAccountLoaded,
  });
}

class SupplierCreditMovementsLoading extends SupplierCreditMovementsState {
  final List<SupplierCreditMovementEntity> currentMovements;
  final bool isExporting;
  final bool isRevalidating;

  const SupplierCreditMovementsLoading({
    super.supplierId,
    super.supplierName,
    super.supplierTaxId,
    super.supplierPhone,
    super.currentDebt,
    super.creditLimit,
    super.isAccountActive,
    super.isAccountLoaded,
    this.currentMovements = const [],
    super.dateFilter,
    super.typeFilter,
    super.currentPage,
    super.pageSize,
    super.totalCount,
    super.totalCharged,
    super.totalPaid,
    super.chargeCount,
    super.paymentCount,
    this.isExporting = false,
    this.isRevalidating = false,
  });

  @override
  List<SupplierCreditMovementEntity> get visibleMovements => currentMovements;

  @override
  List<Object?> get props => [
    ...super.props,
    currentMovements,
    isExporting,
    isRevalidating,
  ];
}

class SupplierCreditMovementsLoaded extends SupplierCreditMovementsState {
  final List<SupplierCreditMovementEntity> movements;
  final bool isExporting;

  const SupplierCreditMovementsLoaded({
    super.supplierId,
    super.supplierName,
    super.supplierTaxId,
    super.supplierPhone,
    super.currentDebt,
    super.creditLimit,
    super.isAccountActive,
    super.isAccountLoaded,
    required this.movements,
    required super.dateFilter,
    super.typeFilter,
    required super.currentPage,
    super.pageSize,
    required super.totalCount,
    required super.totalCharged,
    required super.totalPaid,
    super.chargeCount,
    super.paymentCount,
    this.isExporting = false,
  });

  @override
  List<SupplierCreditMovementEntity> get visibleMovements => movements;

  SupplierCreditMovementsLoaded copyWith({
    String? supplierId,
    String? supplierName,
    String? supplierTaxId,
    String? supplierPhone,
    double? currentDebt,
    double? creditLimit,
    bool? isAccountActive,
    bool? isAccountLoaded,
    List<SupplierCreditMovementEntity>? movements,
    MovementDateFilter? dateFilter,
    String? typeFilter,
    int? currentPage,
    int? pageSize,
    int? totalCount,
    double? totalCharged,
    double? totalPaid,
    int? chargeCount,
    int? paymentCount,
    bool? isExporting,
  }) {
    return SupplierCreditMovementsLoaded(
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      supplierTaxId: supplierTaxId ?? this.supplierTaxId,
      supplierPhone: supplierPhone ?? this.supplierPhone,
      currentDebt: currentDebt ?? this.currentDebt,
      creditLimit: creditLimit ?? this.creditLimit,
      isAccountActive: isAccountActive ?? this.isAccountActive,
      isAccountLoaded: isAccountLoaded ?? this.isAccountLoaded,
      movements: movements ?? this.movements,
      dateFilter: dateFilter ?? this.dateFilter,
      typeFilter: typeFilter ?? this.typeFilter,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      totalCount: totalCount ?? this.totalCount,
      totalCharged: totalCharged ?? this.totalCharged,
      totalPaid: totalPaid ?? this.totalPaid,
      chargeCount: chargeCount ?? this.chargeCount,
      paymentCount: paymentCount ?? this.paymentCount,
      isExporting: isExporting ?? this.isExporting,
    );
  }

  @override
  List<Object?> get props => [...super.props, movements, isExporting];
}

class SupplierCreditMovementsError extends SupplierCreditMovementsState {
  final String message;
  final List<SupplierCreditMovementEntity> currentMovements;

  const SupplierCreditMovementsError({
    super.supplierId,
    super.supplierName,
    super.supplierTaxId,
    super.supplierPhone,
    super.currentDebt,
    super.creditLimit,
    super.isAccountActive,
    super.isAccountLoaded,
    required this.message,
    this.currentMovements = const [],
    super.dateFilter,
    super.typeFilter,
    super.currentPage,
    super.pageSize,
    super.totalCount,
    super.totalCharged,
    super.totalPaid,
    super.chargeCount,
    super.paymentCount,
  });

  @override
  List<SupplierCreditMovementEntity> get visibleMovements => currentMovements;

  @override
  List<Object?> get props => [...super.props, message, currentMovements];
}
