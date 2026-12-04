import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/features/financial/domain/entities/account_movement_entity.dart';
import 'package:danilore_one_app/features/financial/domain/repositories/account_movements_repository.dart';

@injectable
class GetAccountMovementsUseCase {
  final AccountMovementsRepository _repository;

  GetAccountMovementsUseCase(this._repository);

  Future<MovementPageResult> call({
    required MovementFilters filters,
    required int page,
    required int pageSize,
  }) {
    return _repository.getMovements(
      filters: filters,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<AccountMovementEntity?> getById(String id) {
    return _repository.getMovementById(id);
  }
}
