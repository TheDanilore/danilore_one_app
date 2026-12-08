import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/utils/friendly_error_message.dart';
import 'package:danilore_one_app/features/purchases/domain/entities/supplier_credit_entity.dart';
import 'package:danilore_one_app/features/purchases/domain/repositories/supplier_credit_movements_repository.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/fetch_supplier_credit_movements_usecase.dart';
import 'package:danilore_one_app/features/purchases/domain/usecases/generate_supplier_credit_movements_pdf_usecase.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_state.dart';
import 'package:printing/printing.dart' deferred as printing;

@injectable
class SupplierCreditMovementsCubit extends Cubit<SupplierCreditMovementsState> {
  final FetchSupplierCreditMovementsUseCase fetchMovementsUseCase;
  final GenerateSupplierCreditMovementsPdfUseCase generatePdfUseCase;
  final String creditId;
  final String supplierName;

  static const int pageSize = 15;

  final Map<String, SupplierMovementsPageData> _sessionCache = {};

  SupplierCreditMovementsCubit({
    required this.fetchMovementsUseCase,
    required this.generatePdfUseCase,
    @factoryParam required this.creditId,
    @factoryParam required this.supplierName,
  }) : super(SupplierCreditMovementsInitial(supplierName: supplierName)) {
    loadMovements();
  }

  String _cacheKey(MovementDateFilter d, String t, int p, int s) =>
      '${d.name}_${t}_${p}_$s';

  void seedAccountHeader({
    String? supplierName,
    double? currentDebt,
    double? creditLimit,
  }) {
    if (isClosed) return;
    final st = state;
    final nextName =
        (supplierName != null && supplierName.trim().isNotEmpty)
            ? supplierName.trim()
            : st.supplierName;
    final nextDebt =
        (currentDebt != null && currentDebt > 0 && st.currentDebt == 0)
            ? currentDebt
            : st.currentDebt;
    final nextLimit =
        (creditLimit != null && creditLimit > 0 && st.creditLimit == 0)
            ? creditLimit
            : st.creditLimit;

    if (nextName == st.supplierName &&
        nextDebt == st.currentDebt &&
        nextLimit == st.creditLimit) {
      return;
    }

    if (st is SupplierCreditMovementsLoading) {
      emit(
        SupplierCreditMovementsLoading(
          supplierId: st.supplierId,
          supplierName: nextName,
          supplierTaxId: st.supplierTaxId,
          supplierPhone: st.supplierPhone,
          currentDebt: nextDebt,
          creditLimit: nextLimit,
          isAccountActive: st.isAccountActive,
          isAccountLoaded: st.isAccountLoaded,
          currentMovements: st.currentMovements,
          dateFilter: st.dateFilter,
          typeFilter: st.typeFilter,
          currentPage: st.currentPage,
          pageSize: st.pageSize,
          totalCount: st.totalCount,
          totalCharged: st.totalCharged,
          totalPaid: st.totalPaid,
          chargeCount: st.chargeCount,
          paymentCount: st.paymentCount,
          isExporting: st.isExporting,
          isRevalidating: st.isRevalidating,
        ),
      );
    } else if (st is SupplierCreditMovementsLoaded) {
      emit(
        st.copyWith(
          supplierName: nextName,
          currentDebt: nextDebt,
          creditLimit: nextLimit,
        ),
      );
    }
  }

  void applyUpdatedAccount(SupplierCreditEntity updated) {
    if (isClosed) return;
    final st = state;
    if (st is SupplierCreditMovementsLoaded) {
      emit(
        st.copyWith(
          supplierId: updated.supplierId,
          supplierName: updated.supplierName,
          supplierTaxId: updated.supplierTaxId,
          supplierPhone: updated.supplierPhone,
          currentDebt: updated.currentDebt,
          creditLimit: updated.creditLimit,
          isAccountActive: updated.isActive,
          isAccountLoaded: true,
        ),
      );
    }
    loadMovements(refresh: true);
  }

  Future<void> loadMovements({
    MovementDateFilter? dateFilter,
    String? typeFilter,
    int? page,
    int? nextPageSize,
    bool refresh = false,
  }) async {
    final st = state;
    final targetDate = dateFilter ?? st.dateFilter;
    final targetType = typeFilter ?? st.typeFilter;
    final targetPage = page ?? (refresh ? 0 : st.currentPage);
    final targetPageSize = nextPageSize ?? st.pageSize;

    final key = _cacheKey(targetDate, targetType, targetPage, targetPageSize);
    final cached = refresh ? null : _sessionCache[key];

    if (refresh) {
      _sessionCache.clear();
    }

    final existingMovements =
        cached?.movements ??
        (refresh ? st.visibleMovements : st.visibleMovements);

    if (!isClosed) {
      emit(
        SupplierCreditMovementsLoading(
          supplierId: st.supplierId,
          supplierName: st.supplierName,
          supplierTaxId: st.supplierTaxId,
          supplierPhone: st.supplierPhone,
          currentDebt: st.currentDebt,
          creditLimit: st.creditLimit,
          isAccountActive: st.isAccountActive,
          isAccountLoaded: st.isAccountLoaded,
          currentMovements: existingMovements,
          dateFilter: targetDate,
          typeFilter: targetType,
          currentPage: targetPage,
          pageSize: targetPageSize,
          totalCount: cached?.totalCount ?? st.totalCount,
          totalCharged: cached?.totalCharged ?? st.totalCharged,
          totalPaid: cached?.totalPaid ?? st.totalPaid,
          chargeCount: cached?.chargeCount ?? st.chargeCount,
          paymentCount: cached?.paymentCount ?? st.paymentCount,
          isRevalidating: existingMovements.isNotEmpty || cached != null,
        ),
      );
    }

    final shouldFetchAccount = !st.isAccountLoaded || refresh;
    final Future<Either<Failure, SupplierCreditEntity?>> accountFuture =
        shouldFetchAccount
            ? fetchMovementsUseCase.fetchAccount(creditId)
            : Future.value(const Right(null));

    final movementsFuture = fetchMovementsUseCase(
      creditId: creditId,
      page: targetPage,
      pageSize: targetPageSize,
      dateFilter: targetDate,
      movementType: targetType == 'ALL' ? null : targetType,
    );

    final results = await Future.wait([movementsFuture, accountFuture]);
    if (isClosed) return;

    final movementsRes =
        results[0] as Either<Failure, SupplierMovementsPageData>;
    final accountRes = results[1] as Either<Failure, SupplierCreditEntity?>;

    var resolvedSupplierId = st.supplierId;
    var resolvedSupplierName = st.supplierName;
    var resolvedTaxId = st.supplierTaxId;
    var resolvedPhone = st.supplierPhone;
    var resolvedDebt = st.currentDebt;
    var resolvedLimit = st.creditLimit;
    var resolvedActive = st.isAccountActive;
    var resolvedLoaded = st.isAccountLoaded;

    accountRes.fold((_) {}, (account) {
      if (account != null) {
        resolvedSupplierId = account.supplierId;
        if (account.supplierName.trim().isNotEmpty) {
          resolvedSupplierName = account.supplierName.trim();
        }
        resolvedTaxId = account.supplierTaxId;
        resolvedPhone = account.supplierPhone;
        resolvedDebt = account.currentDebt;
        resolvedLimit = account.creditLimit;
        resolvedActive = account.isActive;
        resolvedLoaded = true;
      }
    });

    movementsRes.fold(
      (failure) {
        final msg = FriendlyErrorMessage.format(failure);
        emit(
          SupplierCreditMovementsError(
            supplierId: resolvedSupplierId,
            supplierName: resolvedSupplierName,
            supplierTaxId: resolvedTaxId,
            supplierPhone: resolvedPhone,
            currentDebt: resolvedDebt,
            creditLimit: resolvedLimit,
            isAccountActive: resolvedActive,
            isAccountLoaded: resolvedLoaded,
            message: msg,
            currentMovements: existingMovements,
            dateFilter: targetDate,
            typeFilter: targetType,
            currentPage: targetPage,
            pageSize: targetPageSize,
            totalCount: st.totalCount,
            totalCharged: st.totalCharged,
            totalPaid: st.totalPaid,
            chargeCount: st.chargeCount,
            paymentCount: st.paymentCount,
          ),
        );
      },
      (data) {
        _sessionCache[key] = data;
        emit(
          SupplierCreditMovementsLoaded(
            supplierId: resolvedSupplierId,
            supplierName: resolvedSupplierName,
            supplierTaxId: resolvedTaxId,
            supplierPhone: resolvedPhone,
            currentDebt: resolvedDebt,
            creditLimit: resolvedLimit,
            isAccountActive: resolvedActive,
            isAccountLoaded: resolvedLoaded,
            movements: data.movements,
            dateFilter: targetDate,
            typeFilter: targetType,
            currentPage: targetPage,
            pageSize: targetPageSize,
            totalCount: data.totalCount,
            totalCharged: data.totalCharged,
            totalPaid: data.totalPaid,
            chargeCount: data.chargeCount,
            paymentCount: data.paymentCount,
          ),
        );
      },
    );
  }

  void setDateFilter(MovementDateFilter filter) {
    loadMovements(dateFilter: filter, page: 0);
  }

  void setTypeFilter(String typeFilter) {
    loadMovements(typeFilter: typeFilter, page: 0);
  }

  void setPage(int page) {
    loadMovements(page: page);
  }

  void setPageSize(int newSize) {
    if (newSize == state.pageSize) return;
    loadMovements(page: 0, nextPageSize: newSize);
  }

  Future<void> exportToPdf() async {
    final currentState = state;
    if (currentState is! SupplierCreditMovementsLoaded) return;

    emit(currentState.copyWith(isExporting: true));

    final fetchResult = await fetchMovementsUseCase(
      creditId: creditId,
      page: 0,
      pageSize: 100000,
      dateFilter: currentState.dateFilter,
      movementType:
          currentState.typeFilter == 'ALL' ? null : currentState.typeFilter,
    );

    if (isClosed) return;

    await fetchResult.fold(
      (failure) async {
        emit(currentState.copyWith(isExporting: false));
        emit(
          SupplierCreditMovementsError(
            supplierId: currentState.supplierId,
            supplierName: currentState.supplierName,
            supplierTaxId: currentState.supplierTaxId,
            supplierPhone: currentState.supplierPhone,
            currentDebt: currentState.currentDebt,
            creditLimit: currentState.creditLimit,
            isAccountActive: currentState.isAccountActive,
            isAccountLoaded: currentState.isAccountLoaded,
            message: 'Error al exportar PDF: ${failure.message}',
            currentMovements: currentState.movements,
            dateFilter: currentState.dateFilter,
            typeFilter: currentState.typeFilter,
            currentPage: currentState.currentPage,
            pageSize: currentState.pageSize,
            totalCount: currentState.totalCount,
            totalCharged: currentState.totalCharged,
            totalPaid: currentState.totalPaid,
            chargeCount: currentState.chargeCount,
            paymentCount: currentState.paymentCount,
          ),
        );
      },
      (data) async {
        final effectiveName =
            currentState.supplierName.trim().isNotEmpty
                ? currentState.supplierName
                : supplierName;
        final pdfResult = await generatePdfUseCase(
          supplierName: effectiveName,
          allMovementsForPdf: data.movements,
        );

        if (isClosed) return;

        pdfResult.fold(
          (failure) {
            emit(currentState.copyWith(isExporting: false));
            emit(
              SupplierCreditMovementsError(
                supplierId: currentState.supplierId,
                supplierName: currentState.supplierName,
                supplierTaxId: currentState.supplierTaxId,
                supplierPhone: currentState.supplierPhone,
                currentDebt: currentState.currentDebt,
                creditLimit: currentState.creditLimit,
                isAccountActive: currentState.isAccountActive,
                isAccountLoaded: currentState.isAccountLoaded,
                message: 'Error al generar PDF: ${failure.message}',
                currentMovements: currentState.movements,
                dateFilter: currentState.dateFilter,
                typeFilter: currentState.typeFilter,
                currentPage: currentState.currentPage,
                pageSize: currentState.pageSize,
                totalCount: currentState.totalCount,
                totalCharged: currentState.totalCharged,
                totalPaid: currentState.totalPaid,
                chargeCount: currentState.chargeCount,
                paymentCount: currentState.paymentCount,
              ),
            );
          },
          (pdfBytes) async {
            emit(currentState.copyWith(isExporting: false));
            await printing.loadLibrary();
            await printing.Printing.layoutPdf(
              onLayout: (format) async => pdfBytes,
            );
          },
        );
      },
    );
  }

  void clearError() {
    final currentState = state;
    if (currentState is SupplierCreditMovementsError) {
      emit(
        SupplierCreditMovementsLoaded(
          supplierId: currentState.supplierId,
          supplierName: currentState.supplierName,
          supplierTaxId: currentState.supplierTaxId,
          supplierPhone: currentState.supplierPhone,
          currentDebt: currentState.currentDebt,
          creditLimit: currentState.creditLimit,
          isAccountActive: currentState.isAccountActive,
          isAccountLoaded: currentState.isAccountLoaded,
          movements: currentState.currentMovements,
          dateFilter: currentState.dateFilter,
          typeFilter: currentState.typeFilter,
          currentPage: currentState.currentPage,
          pageSize: currentState.pageSize,
          totalCount: currentState.totalCount,
          totalCharged: currentState.totalCharged,
          totalPaid: currentState.totalPaid,
          chargeCount: currentState.chargeCount,
          paymentCount: currentState.paymentCount,
        ),
      );
    }
  }
}
