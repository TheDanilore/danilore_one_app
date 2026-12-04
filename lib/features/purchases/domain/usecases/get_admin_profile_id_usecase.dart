import 'package:injectable/injectable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credits_repository.dart';

@lazySingleton
class GetAdminProfileIdUseCase {
  final SupplierCreditsRepository repository;

  GetAdminProfileIdUseCase(this.repository);

  Future<Either<Failure, String?>> call() {
    return repository.getAdminProfileId();
  }
}
