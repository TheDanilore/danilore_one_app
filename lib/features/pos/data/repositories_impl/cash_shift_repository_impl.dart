import 'package:danilore_one_app/core/utils/isolate_utils.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/features/pos/domain/entities/cash_shift_entity.dart';
import 'package:danilore_one_app/features/pos/domain/entities/shift_breakdown_entity.dart';
import 'package:danilore_one_app/features/pos/domain/repositories/cash_shift_repository.dart';
import 'package:danilore_one_app/features/pos/data/models/cash_shift_model.dart';

@LazySingleton(as: CashShiftRepository)
class CashShiftRepositoryImpl implements CashShiftRepository {
  static const Duration _timeout = Duration(seconds: 15);
  final SupabaseClient _supabase = Supabase.instance.client;

  CashShiftRepositoryImpl();

  // Caché en memoria del profileId vinculada al auth_user_id activo.
  // Se invalida automáticamente al cambiar de usuario o en logout mediante clearCachedProfile().
  String? _cachedProfileId;
  String? _cachedAuthUserId;

  Future<String?> _getProfileId() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      clearCachedProfile();
      return null;
    }
    if (_cachedProfileId != null && _cachedAuthUserId == user.id) {
      return _cachedProfileId;
    }

    final profile = await _supabase
        .from('profiles')
        .select('id')
        .eq('auth_user_id', user.id)
        .maybeSingle()
        .timeout(_timeout);

    _cachedAuthUserId = user.id;
    _cachedProfileId = profile?['id'] as String?;
    return _cachedProfileId;
  }

  /// Llamar al cerrar sesión para invalidar el caché del perfil.
  @override
  void clearCachedProfile() {
    _cachedAuthUserId = null;
    _cachedProfileId = null;
  }

  @override
  Future<Either<Failure, CashShiftsSummaryBundle>> getShiftsSummaryBundle({
    required int limit,
    required int offset,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  }) async {
    try {
      final endOfDay =
          dateTo == null
              ? null
              : DateTime(
                dateTo.year,
                dateTo.month,
                dateTo.day,
                23,
                59,
                59,
                999,
              );

      final raw = await _supabase.rpc(
        'get_cash_shifts_summary_rpc',
        params: {
          'p_limit': limit,
          'p_offset': offset,
          'p_status': (status == null || status == 'Todos') ? null : status,
          'p_date_from': dateFrom?.toUtc().toIso8601String(),
          'p_date_to': endOfDay?.toUtc().toIso8601String(),
          'p_profile_id': profileId,
        },
      );

      final data = Map<String, dynamic>.from(raw as Map);
      final rawShifts = (data['shifts'] as List?) ?? const [];
      final shifts =
          rawShifts
              .map(
                (e) =>
                    CashShiftModel.fromJson(
                      Map<String, dynamic>.from(e as Map),
                    ).toEntity(),
              )
              .toList();

      final rawOpenIds = (data['open_account_ids'] as List?) ?? const [];
      final openAccountIds = <String>{
        for (final id in rawOpenIds)
          if (id != null && id.toString().isNotEmpty) id.toString(),
        for (final shift in shifts)
          if (shift.status == CashShiftStatus.open && shift.accountId != null)
            shift.accountId!,
      };

      return right((
        shifts: shifts,
        totalCount: (data['total_count'] as num?)?.toInt() ?? 0,
        openCount: (data['open_count'] as num?)?.toInt() ?? 0,
        closedCount: (data['closed_count'] as num?)?.toInt() ?? 0,
        openAccountIds: openAccountIds,
      ));
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getShiftsSummaryBundle',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getShiftsSummaryBundle',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, ({List<CashShiftEntity> shifts, int totalCount})>>
  getShifts({
    required int limit,
    required int offset,
    String? status,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  }) async {
    try {
      var query = _supabase.from('cash_shifts').select('''
        id, status, opening_amount, expected_amount, actual_amount,
        difference_amount, notes, opened_at, closed_at, account_id, opened_by,
        financial_accounts!inner(id, name, type, warehouse_id),
        opened_by_profile:profiles!cash_shifts_opened_by_fkey(full_name),
        closed_by_profile:profiles!cash_shifts_closed_by_fkey(full_name)
      ''');

      if (status != null && status != 'Todos') {
        query = query.eq('status', status);
      }
      if (dateFrom != null) {
        query = query.gte('opened_at', dateFrom.toUtc().toIso8601String());
      }
      if (dateTo != null) {
        final endOfDay = DateTime(
          dateTo.year,
          dateTo.month,
          dateTo.day,
          23,
          59,
          59,
          999,
        );
        query = query.lte('opened_at', endOfDay.toUtc().toIso8601String());
      }
      if (profileId != null) {
        query = query.eq('opened_by', profileId);
      }

      final response = await query
          .order('status', ascending: false) // OPEN first
          .order('opened_at', ascending: false)
          .range(offset, offset + limit - 1)
          .count(CountOption.exact)
          .timeout(_timeout);

      final data = response.data as List;

      // Isolate para evitar jank en el parseo JSON
      final shifts = await IsolateUtils.run(() {
        return data
            .map(
              (e) =>
                  CashShiftModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ).toEntity(),
            )
            .toList();
      });

      return right((shifts: shifts, totalCount: response.count));
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getShifts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getShifts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, ({int openCount, int closedCount})>>
  getShiftsStatusCount({
    DateTime? dateFrom,
    DateTime? dateTo,
    String? profileId,
  }) async {
    try {
      var openQuery = _supabase
          .from('cash_shifts')
          .select('id')
          .eq('status', 'OPEN');
      var closedQuery = _supabase
          .from('cash_shifts')
          .select('id')
          .eq('status', 'CLOSED');

      if (profileId != null) {
        openQuery = openQuery.eq('opened_by', profileId);
        closedQuery = closedQuery.eq('opened_by', profileId);
      }
      // ── Fix Bug #5: aplicar filtros de fecha a los counts ──────────────
      if (dateFrom != null) {
        openQuery = openQuery.gte(
          'opened_at',
          dateFrom.toUtc().toIso8601String(),
        );
        closedQuery = closedQuery.gte(
          'opened_at',
          dateFrom.toUtc().toIso8601String(),
        );
      }
      if (dateTo != null) {
        final endOfDay = DateTime(
          dateTo.year,
          dateTo.month,
          dateTo.day,
          23,
          59,
          59,
          999,
        );
        openQuery = openQuery.lte(
          'opened_at',
          endOfDay.toUtc().toIso8601String(),
        );
        closedQuery = closedQuery.lte(
          'opened_at',
          endOfDay.toUtc().toIso8601String(),
        );
      }

      final openRes = await openQuery
          .count(CountOption.exact)
          .timeout(_timeout);
      final closedRes = await closedQuery
          .count(CountOption.exact)
          .timeout(_timeout);

      return right((openCount: openRes.count, closedCount: closedRes.count));
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getShiftsStatusCount',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getShiftsStatusCount',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  static bool _isMissingRpcSignature(PostgrestException e) {
    return e.code == 'PGRST202' ||
        e.code == '42883' ||
        e.message.toLowerCase().contains('could not find the function');
  }

  @override
  Future<Either<Failure, CashShiftEntity>> openShift({
    required String accountId,
    required double openingBalance,
    String? notes,
    bool reconcileBalance = false,
  }) async {
    try {
      final profileId = await _getProfileId();
      if (profileId == null) {
        return left(
          const ServerFailure(
            message: 'No se pudo obtener el perfil de usuario.',
          ),
        );
      }

      dynamic shiftId;
      try {
        shiftId = await _supabase
            .rpc(
              'rpc_open_cash_shift',
              params: {
                'p_account_id': accountId,
                'p_opening_amount': openingBalance,
                'p_opened_by': profileId,
                'p_notes': notes,
                'p_reconcile_balance': reconcileBalance,
              },
            )
            .timeout(_timeout);
      } on PostgrestException catch (e) {
        if (!_isMissingRpcSignature(e)) rethrow;
        if (reconcileBalance) {
          return left(
            const ServerFailure(
              message:
                  'Aplica la migración SQL de turnos en Supabase para ajustar el saldo automáticamente al abrir turno.',
            ),
          );
        }
        shiftId = await _supabase
            .rpc(
              'rpc_open_cash_shift',
              params: {
                'p_account_id': accountId,
                'p_opening_amount': openingBalance,
                'p_opened_by': profileId,
                'p_notes': notes,
              },
            )
            .timeout(_timeout);
      }

      final inserted = await _supabase
          .from('cash_shifts')
          .select('''
        id, status, opening_amount, expected_amount, actual_amount,
        difference_amount, notes, opened_at, closed_at, account_id, opened_by,
        financial_accounts(id, name, type, warehouse_id),
        opened_by_profile:profiles!cash_shifts_opened_by_fkey(full_name),
        closed_by_profile:profiles!cash_shifts_closed_by_fkey(full_name)
      ''')
          .eq('id', shiftId)
          .single()
          .timeout(_timeout);

      final shift =
          CashShiftModel.fromJson(
            Map<String, dynamic>.from(inserted),
          ).toEntity();
      return right(shift);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'PostgrestException en openShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      // Mapeo robusto por code SQLSTATE (definido en el RPC de BD).
      // Fallback a análisis de mensaje para retrocompatibilidad.
      final msg = _mapShiftError(e);
      return left(ServerFailure(message: msg));
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en openShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return left(
        const ServerFailure(message: 'Error inesperado al abrir el turno.'),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> closeShift({
    required String shiftId,
    required double closingBalance,
    String? notes,
    bool reconcileBalance = true,
    double withdrawAmount = 0.0,
    String? withdrawToAccountId,
  }) async {
    try {
      final profileId = await _getProfileId();
      if (profileId == null) {
        return left(
          const ServerFailure(
            message: 'No se pudo obtener el perfil de usuario.',
          ),
        );
      }

      try {
        await _supabase
            .rpc(
              'rpc_close_cash_shift',
              params: {
                'p_shift_id': shiftId,
                'p_actual_amount': closingBalance,
                'p_closed_by': profileId,
                'p_notes': notes,
                'p_reconcile_balance': reconcileBalance,
                'p_withdraw_amount': withdrawAmount,
                'p_withdraw_to_account_id':
                    withdrawAmount > 0 ? withdrawToAccountId : null,
              },
            )
            .timeout(_timeout);
      } on PostgrestException catch (e) {
        if (!_isMissingRpcSignature(e)) rethrow;
        if (withdrawAmount > 0) {
          return left(
            const ServerFailure(
              message:
                  'Aplica la migración SQL de turnos en Supabase para registrar retiros al cierre.',
            ),
          );
        }
        await _supabase
            .rpc(
              'rpc_close_cash_shift',
              params: {
                'p_shift_id': shiftId,
                'p_actual_amount': closingBalance,
                'p_closed_by': profileId,
                'p_notes': notes,
              },
            )
            .timeout(_timeout);
      }

      return right(unit);
    } on PostgrestException catch (e, st) {
      LoggerService.e(
        'PostgrestException en closeShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      final msg = _mapShiftError(e);
      return left(ServerFailure(message: msg));
    } catch (e, st) {
      LoggerService.e(
        'Error inesperado en closeShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      return left(
        const ServerFailure(message: 'Error inesperado al cerrar el turno.'),
      );
    }
  }

  @override
  Future<Either<Failure, double>> calcExpected({
    required String shiftId,
    required String accountId,
    required double openingAmount,
  }) async {
    try {
      if (accountId.trim().isEmpty) {
        return right(openingAmount);
      }

      // [OPTIMIZACIÓN DATA EGRESS] La suma se delega al RPC en BD con SUM()
      // en lugar de descargar N filas al cliente para sumarlas en Flutter.
      final result = await _supabase
          .rpc(
            'calc_expected_shift_rpc',
            params: {'p_shift_id': shiftId, 'p_account_id': accountId},
          )
          .timeout(_timeout);

      final netMovements = (result as num?)?.toDouble() ?? 0.0;
      final expected = openingAmount + netMovements;
      return right(expected);
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en calcExpected',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en calcExpected',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, ShiftBreakdownEntity>> getShiftBreakdown({
    required String shiftId,
    required String accountId,
    required double openingAmount,
  }) async {
    try {
      final raw = await _supabase
          .rpc(
            'rpc_get_shift_payment_breakdown',
            params: {'p_shift_id': shiftId},
          )
          .timeout(_timeout);

      final rawMap = Map<String, dynamic>.from(raw as Map);
      var breakdown = ShiftBreakdownEntity.fromJson(rawMap);

      // Si el servidor aún tiene la versión previa que no incluía la clave account_balance, completarlo
      if (!rawMap.containsKey('account_balance') &&
          breakdown.accountBalance == null &&
          accountId.trim().isNotEmpty) {
        final accRes = await _supabase
            .from('financial_accounts')
            .select('name, balance, currency_code')
            .eq('id', accountId)
            .maybeSingle()
            .timeout(_timeout);
        if (accRes != null) {
          breakdown = breakdown.copyWith(
            accountName: accRes['name'] as String?,
            accountBalance: (accRes['balance'] as num?)?.toDouble(),
            currencyCode: accRes['currency_code'] as String?,
          );
        }
      }

      return right(breakdown);
    } catch (e, st) {
      LoggerService.w(
        'Fallback en getShiftBreakdown usando calcExpected: $e',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: st,
      );
      final expectedRes = await calcExpected(
        shiftId: shiftId,
        accountId: accountId,
        openingAmount: openingAmount,
      );
      return expectedRes.map((expected) {
        final net = expected - openingAmount;
        return ShiftBreakdownEntity(
          shiftId: shiftId,
          accountId: accountId,
          openingAmount: openingAmount,
          totalIncomes: net >= 0 ? net : 0.0,
          totalExpenses: net < 0 ? net.abs() : 0.0,
          expectedClosing: expected,
        );
      });
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>>
  getTransferDestinationAccounts(String excludeAccountId) async {
    try {
      final res = await _supabase
          .from('financial_accounts')
          .select('id, name, type, balance, currency_code')
          .eq('is_active', true)
          .neq('id', excludeAccountId)
          .order('type')
          .order('name')
          .timeout(_timeout);

      return right(
        (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getTransferDestinationAccounts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getTransferDestinationAccounts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, CashShiftEntity?>> checkActiveShift(
    String accountId,
  ) async {
    try {
      final shiftData = await _supabase
          .from('cash_shifts')
          .select('''
                id, status, opening_amount, expected_amount, actual_amount,
                difference_amount, notes, opened_at, closed_at, account_id, opened_by,
                financial_accounts(id, name, type, warehouse_id),
                opened_by_profile:profiles!cash_shifts_opened_by_fkey(full_name),
                closed_by_profile:profiles!cash_shifts_closed_by_fkey(full_name)
              ''')
          .eq('account_id', accountId)
          .eq('status', 'OPEN')
          .maybeSingle()
          .timeout(_timeout);

      if (shiftData == null) return right(null);

      final shift =
          CashShiftModel.fromJson(
            Map<String, dynamic>.from(shiftData),
          ).toEntity();

      return right(shift);
    } on PostgrestException catch (e, stack) {
      // Capturamos el error específico de Supabase para trazabilidad
      LoggerService.e(
        'PostgrestException en checkActiveShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en checkActiveShift',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getStaffProfiles() async {
    try {
      final res = await _supabase
          .from('profiles')
          .select('id, full_name')
          .neq('role', 'customer')
          .order('full_name')
          .timeout(_timeout);

      return right(List<Map<String, dynamic>>.from(res));
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getStaffProfiles',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getStaffProfiles',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getAvailableAccounts(
    Set<String> openAccountIds,
  ) async {
    try {
      final res = await _supabase
          .from('financial_accounts')
          .select('id, name, type, balance, currency_code')
          .eq('is_active', true)
          .eq('type', 'CAJA')
          .order('name')
          .timeout(_timeout);

      final accounts =
          (res as List).map((e) => Map<String, dynamic>.from(e)).toList();
      final availableAccounts =
          accounts.where((a) => !openAccountIds.contains(a['id'])).toList();

      return right(availableAccounts);
    } on PostgrestException catch (e, stack) {
      LoggerService.e(
        'PostgrestException en getAvailableAccounts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(ServerFailure(message: e.message));
    } catch (e, stack) {
      LoggerService.e(
        'Error general en getAvailableAccounts',
        tag: 'CashShiftRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return left(Failure.from(e));
    }
  }

  // ── HELPER PRIVADO ───────────────────────────────────────────────────────────

  /// Mapea errores de PostgrestException a mensajes de usuario legibles.
  /// Prioriza el code SQLSTATE (si el RPC lo define), hace fallback al mensaje.
  String _mapShiftError(PostgrestException e) {
    // Mapeo por código SQLSTATE personalizado (definido con USING ERRCODE en PL/pgSQL)
    switch (e.code) {
      case 'P0001':
        return 'Esta caja ya tiene un turno abierto.';
      case 'P0002':
        return 'Este turno de caja ya se encuentra cerrado.';
      case 'P0003':
        return 'El turno de caja especificado no existe.';
      case 'P0004':
        return 'Saldo insuficiente para abrir la caja.';
      case 'P0005':
        return e.message;
      case '42501':
        return e.message;
    }
    // Fallback: análisis del mensaje para retrocompatibilidad con RPCs
    // que aún no usan SQLSTATE codes.
    final msg = e.message.toLowerCase();
    if (msg.contains('ya tiene un turno abierto')) {
      return 'Esta caja ya tiene un turno abierto.';
    }
    if (msg.contains('ya se encuentra cerrado')) {
      return 'Este turno de caja ya se encuentra cerrado.';
    }
    if (msg.contains('no existe')) {
      return 'El turno de caja especificado no existe.';
    }
    if (msg.contains('saldo insuficiente')) return e.message;
    return 'Error de base de datos al operar el turno: ${e.message}';
  }
}
