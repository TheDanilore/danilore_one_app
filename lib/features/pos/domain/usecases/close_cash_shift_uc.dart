import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/usecases/usecase.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/cash_shift_repository.dart';

class CloseCashShiftParams {
  final String shiftId;
  final double closingBalance;
  final String? notes;
  final bool reconcileBalance;
  final double withdrawAmount;
  final String? withdrawToAccountId;

  const CloseCashShiftParams({
    required this.shiftId,
    required this.closingBalance,
    this.notes,
    this.reconcileBalance = true,
    this.withdrawAmount = 0.0,
    this.withdrawToAccountId,
  });
}

@lazySingleton
class CloseCashShiftUseCase implements UseCase<Unit, CloseCashShiftParams> {
  final CashShiftRepository repository;

  CloseCashShiftUseCase(this.repository);

  @override
  Future<Either<Failure, Unit>> call(CloseCashShiftParams params) async {
    if (params.closingBalance < 0) {
      return left(
        const ValidationFailure(
          message: 'El saldo de cierre no puede ser negativo.',
        ),
      );
    }

    return await repository.closeShift(
      shiftId: params.shiftId,
      closingBalance: params.closingBalance,
      notes: params.notes,
      reconcileBalance: params.reconcileBalance,
      withdrawAmount: params.withdrawAmount,
      withdrawToAccountId: params.withdrawToAccountId,
    );
  }
}
