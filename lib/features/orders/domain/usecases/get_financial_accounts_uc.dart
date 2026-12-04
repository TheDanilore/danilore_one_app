import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/orders/domain/repositories/orders_repository.dart';

@injectable
class GetFinancialAccountsUc {
  final OrdersRepository repository;

  GetFinancialAccountsUc(this.repository);

  Future<Either<Failure, List<Map<String, dynamic>>>> call({
    bool forceRefresh = false,
  }) {
    return repository.getFinancialAccounts(forceRefresh: forceRefresh);
  }
}
