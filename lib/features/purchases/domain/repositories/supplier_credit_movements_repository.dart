import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';

enum MovementDateFilter { allTime, thisMonth, lastMonth, last30Days }

typedef SupplierMovementsPageData =
    ({
      List<SupplierCreditMovementEntity> movements,
      int totalCount,
      double totalCharged,
      double totalPaid,
      int chargeCount,
      int paymentCount,
    });

abstract class SupplierCreditMovementsRepository {
  Future<Either<Failure, SupplierMovementsPageData>> fetchMovementsPaginated({
    required String creditId,
    required int page,
    required int pageSize,
    required MovementDateFilter dateFilter,
    String? movementType,
  });

  Future<Either<Failure, SupplierCreditEntity?>> fetchCreditAccountById(
    String creditId,
  );

  Future<Either<Failure, Uint8List>> generateMovementsPdf({
    required String supplierName,
    required List<SupplierCreditMovementEntity> allMovementsForPdf,
  });
}
