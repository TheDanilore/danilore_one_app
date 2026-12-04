import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/shift_breakdown_entity.dart';

typedef CashShiftsSummaryBundle =
    ({
      List<CashShiftEntity> shifts,
      int totalCount,
      int openCount,
      int closedCount,
      Set<String> openAccountIds,
    });

abstract class CashShiftRepository {
  /// Lista los turnos de caja, contadores globales y cajas abiertas en 1 RTT.
  Future<Either<Failure, CashShiftsSummaryBundle>> getShiftsSummaryBundle({
    required int limit,
    required int offset,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  });

  /// Lista los turnos de caja con filtros y paginación.
  Future<Either<Failure, ({List<CashShiftEntity> shifts, int totalCount})>>
  getShifts({
    required int limit,
    required int offset,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  });

  /// Obtiene los contadores totales de turnos abiertos y cerrados.
  Future<Either<Failure, ({int openCount, int closedCount})>>
  getShiftsStatusCount({
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  });

  /// Abre un nuevo turno de caja.
  Future<Either<Failure, CashShiftEntity>> openShift({
    required String accountId,
    required double openingBalance,
    String? notes,
    bool reconcileBalance = false,
  });

  /// Cierra un turno de caja existente.
  Future<Either<Failure, Unit>> closeShift({
    required String shiftId,
    required double closingBalance,
    String? notes,
    bool reconcileBalance = true,
    double withdrawAmount = 0.0,
    String? withdrawToAccountId,
  });

  /// Calcula el monto esperado de un turno de caja basado en sus movimientos.
  Future<Either<Failure, double>> calcExpected({
    required String shiftId,
    required String accountId,
    required double openingAmount,
  });

  /// Obtiene el desglose completo del turno (`rpc_get_shift_payment_breakdown`).
  Future<Either<Failure, ShiftBreakdownEntity>> getShiftBreakdown({
    required String shiftId,
    required String accountId,
    required double openingAmount,
  });

  /// Obtiene cuentas activas disponibles para recibir retiros al cerrar caja.
  Future<Either<Failure, List<Map<String, dynamic>>>>
  getTransferDestinationAccounts(String excludeAccountId);

  /// Verifica si existe un turno de caja abierto para la cuenta dada.
  Future<Either<Failure, CashShiftEntity?>> checkActiveShift(String accountId);

  /// Obtiene la lista de perfiles de usuarios (staff).
  Future<Either<Failure, List<Map<String, dynamic>>>> getStaffProfiles();

  /// Obtiene las cuentas financieras disponibles de tipo CAJA.
  Future<Either<Failure, List<Map<String, dynamic>>>> getAvailableAccounts(
    Set<String> openAccountIds,
  );

  /// Limpia la caché del perfil de sesión tras logout o cambio de usuario.
  void clearCachedProfile();
}
