import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/inventory_entries_repository.dart';

@injectable
class GetOpenCashShiftsUseCase {
  final InventoryEntriesRepository repository;

  GetOpenCashShiftsUseCase(this.repository);

  Future<Either<Failure, Map<String, String>>> call() =>
      repository.getOpenCashShifts();
}
