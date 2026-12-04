import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';

@lazySingleton
class FetchSupplierCreditMovementsUseCase {
  final SupplierCreditMovementsRepository repository;

  FetchSupplierCreditMovementsUseCase(this.repository);

  Future<Either<Failure, SupplierMovementsPageData>> call({
    required String creditId,
    required int page,
    required int pageSize,
    required MovementDateFilter dateFilter,
    String? movementType,
  }) {
    return repository.fetchMovementsPaginated(
      creditId: creditId,
      page: page,
      pageSize: pageSize,
      dateFilter: dateFilter,
      movementType: movementType,
    );
  }

  Future<Either<Failure, SupplierCreditEntity?>> fetchAccount(String creditId) {
    return repository.fetchCreditAccountById(creditId);
  }
}
