import 'dart:async';
import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/purchases/data/models/supplier_credit_models.dart';
import 'package:danilore_one_app/features/purchases/data/models/supplier_credit_movement_model.dart';
import 'package:danilore_one_app/features/purchases/data/utils/credit_movements_pdf_generator.dart'
    deferred as pdf;
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_movement_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';

@LazySingleton(as: SupplierCreditMovementsRepository)
class SupplierCreditMovementsRepositoryImpl
    implements SupplierCreditMovementsRepository {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const Duration _timeout = Duration(seconds: 15);

  PostgrestFilterBuilder<T> _applyDateFilter<T>(
    PostgrestFilterBuilder<T> query,
    MovementDateFilter dateFilter,
  ) {
    final now = DateTime.now();
    switch (dateFilter) {
      case MovementDateFilter.thisMonth:
        final startOfMonth = DateTime(now.year, now.month, 1);
        return query.gte('created_at', startOfMonth.toUtc().toIso8601String());
      case MovementDateFilter.lastMonth:
        final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
        final endOfLastMonth = DateTime(now.year, now.month, 0, 23, 59, 59);
        return query
            .gte('created_at', startOfLastMonth.toUtc().toIso8601String())
            .lte('created_at', endOfLastMonth.toUtc().toIso8601String());
      case MovementDateFilter.last30Days:
        final thirtyDaysAgo = now.subtract(const Duration(days: 30));
        return query.gte('created_at', thirtyDaysAgo.toUtc().toIso8601String());
      case MovementDateFilter.allTime:
        return query;
    }
  }

  @override
  Future<Either<Failure, SupplierMovementsPageData>> fetchMovementsPaginated({
    required String creditId,
    required int page,
    required int pageSize,
    required MovementDateFilter dateFilter,
    String? movementType,
  }) async {
    try {
      var totalsQuery = _supabase
          .from('supplier_credit_movements')
          .select('amount, movement_type, created_at')
          .eq('supplier_credit_id', creditId);

      totalsQuery = _applyDateFilter(totalsQuery, dateFilter);

      var pageQuery = _supabase
          .from('supplier_credit_movements')
          .select('*, profiles(full_name), purchase_orders(total_amount)')
          .eq('supplier_credit_id', creditId);

      pageQuery = _applyDateFilter(pageQuery, dateFilter);
      if (movementType != null &&
          movementType.isNotEmpty &&
          movementType != 'ALL') {
        pageQuery = pageQuery.eq('movement_type', movementType);
      }

      final start = page * pageSize;
      final end = start + pageSize - 1;

      final totalsFuture = totalsQuery.timeout(_timeout);
      final pageFuture = pageQuery
          .order('created_at', ascending: false)
          .range(start, end)
          .count(CountOption.exact)
          .timeout(_timeout);

      final results = await Future.wait([totalsFuture, pageFuture]);
      final listAll = results[0] as List;
      final response =
          results[1] as PostgrestResponse<List<Map<String, dynamic>>>;

      double charged = 0;
      double paid = 0;
      int chargeCount = 0;
      int paymentCount = 0;

      for (final item in listAll) {
        final amount = (item['amount'] as num).toDouble();
        if (item['movement_type'] == 'CHARGE') {
          charged += amount;
          chargeCount++;
        } else {
          paid += amount;
          paymentCount++;
        }
      }

      final movementsList = response.data
          .map((e) => SupplierCreditMovementModel.fromJson(e))
          .toList(growable: false);

      return Right((
        movements: movementsList,
        totalCount: response.count,
        totalCharged: charged,
        totalPaid: paid,
        chargeCount: chargeCount,
        paymentCount: paymentCount,
      ));
    } catch (e) {
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, SupplierCreditEntity?>> fetchCreditAccountById(
    String creditId,
  ) async {
    try {
      if (creditId.trim().isEmpty) return const Right(null);
      final row = await _supabase
          .from('supplier_credits')
          .select(
            'id, supplier_id, credit_limit, current_debt, is_active, suppliers!inner(name, tax_id, phone)',
          )
          .eq('id', creditId)
          .maybeSingle()
          .timeout(_timeout);

      if (row == null) return const Right(null);
      return Right(
        SupplierCreditModel.fromView(Map<String, dynamic>.from(row)),
      );
    } catch (e) {
      return Left(Failure.from(e));
    }
  }

  @override
  Future<Either<Failure, Uint8List>> generateMovementsPdf({
    required String supplierName,
    required List<SupplierCreditMovementEntity> allMovementsForPdf,
  }) async {
    try {
      await pdf.loadLibrary();
      final pdfBytes = await pdf.CreditMovementsPdfGenerator.generatePdf(
        supplierName: supplierName,
        allMovements: allMovementsForPdf,
      );
      return Right(pdfBytes);
    } catch (e) {
      return Left(Failure.from(e));
    }
  }
}
