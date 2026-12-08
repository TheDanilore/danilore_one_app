import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/utils/friendly_error_message.dart';
import 'package:danilore_one_app/features/auth/domain/entities/auth_user_entity.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/data/cache/dashboard_lru_cache.dart';
import 'package:danilore_one_app/features/dashboard/data/parsers/dashboard_json_parser.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_financial_summary_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_time_filter.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:danilore_one_app/features/dashboard/domain/usecases/get_dashboard_bundle_usecase.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:danilore_one_app/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:danilore_one_app/features/dashboard/presentation/utils/dashboard_formatters.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/add_widget_sheet/catalog/dashboard_widgets_catalog.dart';
import 'package:danilore_one_app/features/dashboard/presentation/widgets/dashboard_kpis_section.dart';

class _FakeDashboardRepository implements DashboardRepository {
  int getBundleCalls = 0;
  int getSalesBundleCalls = 0;
  int getTopCustomersCalls = 0;
  int clearCacheCalls = 0;

  Future<Either<Failure, DashboardBundleEntity>> Function({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int daysThreshold,
    int limit,
    bool forceRefresh,
  })?
  onGetDashboardBundle;

  Future<Either<Failure, DashboardSalesBundleEntity>> Function({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int limit,
    bool forceRefresh,
  })?
  onGetDashboardSalesBundle;

  Future<Either<Failure, List<CustomerEntity>>> Function({
    required TopCustomersPeriod period,
    int limit,
    bool forceRefresh,
  })?
  onGetTopCustomersForPeriod;

  @override
  Future<Either<Failure, DashboardBundleEntity>> getDashboardBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int daysThreshold = 30,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    getBundleCalls++;
    if (onGetDashboardBundle != null) {
      return onGetDashboardBundle!(
        filter: filter,
        customStartDate: customStartDate,
        customEndDate: customEndDate,
        warehouseId: warehouseId,
        daysThreshold: daysThreshold,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    return right(_makeBundle());
  }

  @override
  Future<Either<Failure, DashboardSalesBundleEntity>> getDashboardSalesBundle({
    required SalesTimeFilter filter,
    DateTime? customStartDate,
    DateTime? customEndDate,
    String? warehouseId,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    getSalesBundleCalls++;
    if (onGetDashboardSalesBundle != null) {
      return onGetDashboardSalesBundle!(
        filter: filter,
        customStartDate: customStartDate,
        customEndDate: customEndDate,
        warehouseId: warehouseId,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    return right(
      DashboardSalesBundleEntity(
        sales: _makeSales(totalRevenue: 100.0),
        overview: _makeOverview(totalRevenue: 100.0, prevRevenue: 80.0),
      ),
    );
  }

  @override
  Future<Either<Failure, List<CustomerEntity>>> getTopCustomersForPeriod({
    required TopCustomersPeriod period,
    int limit = 5,
    bool forceRefresh = false,
  }) async {
    getTopCustomersCalls++;
    if (onGetTopCustomersForPeriod != null) {
      return onGetTopCustomersForPeriod!(
        period: period,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    return right(const []);
  }

  @override
  void clearCache() {
    clearCacheCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit(AuthUserEntity user)
    : super(AuthState(authStatus: AuthStatus.authenticated, currentUser: user));

  @override
  bool get isAdmin => state.currentUser?.isAdmin ?? false;

  @override
  bool hasPermission(String permissionCode) =>
      state.currentUser?.hasPermission(permissionCode) ?? false;

  @override
  bool hasAnyPermission(Iterable<String> permissionCodes) =>
      state.currentUser?.hasAnyPermission(permissionCodes) ?? false;

  @override
  bool hasRole(String roleName) =>
      state.currentUser?.hasRole(roleName) ?? false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InventoryMetricsEntity _makeInventory({
  int totalStock = 2786,
  int lowStockProducts = 2,
  int totalProducts = 48,
}) => InventoryMetricsEntity(
  totalStock: totalStock,
  lowStockProducts: lowStockProducts,
  totalInvestment: 40000,
  retailValue: 65000,
  grossProfit: 25000,
  expectedMaxProfit: 28000,
  expectedMinProfit: 20000,
  grossMargin: 38.4,
  totalProducts: totalProducts,
);

SalesMetricsEntity _makeSales({
  int totalSales = 12,
  double totalRevenue = 1200.0,
  double totalProfit = 350.0,
  double averageTicket = 100.0,
}) => SalesMetricsEntity(
  totalSales: totalSales,
  totalRevenue: totalRevenue,
  totalProfit: totalProfit,
  replacementFund: totalRevenue - totalProfit,
  averageTicket: averageTicket,
  salesMargin: totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0.0,
);

SalesOverview _makeOverview({
  double totalRevenue = 1200.0,
  double totalProfit = 350.0,
  int totalOrders = 12,
  double prevRevenue = 1000.0,
  double prevProfit = 300.0,
  int prevOrders = 10,
}) => SalesOverview(
  from: DateTime(2026, 12, 1),
  to: DateTime(2026, 12, 1),
  days: 1,
  bucket: SalesBucket.day,
  totalRevenue: totalRevenue,
  totalProfit: totalProfit,
  totalCollected: totalRevenue,
  totalOrders: totalOrders,
  prevRevenue: prevRevenue,
  prevProfit: prevProfit,
  prevOrders: prevOrders,
  trend: const [],
  weekday: const [],
);

DashboardBundleEntity _makeBundle({
  InventoryMetricsEntity? inventory,
  SalesMetricsEntity? sales,
  SalesOverview? overview,
  List<CustomerEntity> topCustomers = const [],
}) => DashboardBundleEntity(
  inventory: inventory ?? _makeInventory(),
  sales: sales ?? _makeSales(),
  overview: overview ?? _makeOverview(),
  stagnantProducts: const <StagnantProductEntity>[],
  activeCredits: const <CustomerCreditAgingEntity>[],
  criticalBatches: const <Map<String, dynamic>>[],
  topCustomers: topCustomers,
);

DashboardCubit _createCubit(_FakeDashboardRepository repo) {
  return DashboardCubit(
    getDashboardBundle: GetDashboardBundleUseCase(repo),
    getDashboardSalesBundle: GetDashboardSalesBundleUseCase(repo),
    getTopCustomersPeriod: GetTopCustomersPeriodUseCase(repo),
    clearDashboardCache: ClearDashboardCacheUseCase(repo),
  );
}

void main() {
  group('DashboardCubit', () {
    test(
      'loadDashboardData carga el dashboard completo en 1 RTT (getDashboardBundle)',
      () async {
        final repo = _FakeDashboardRepository();
        final cubit = _createCubit(repo);

        await cubit.loadDashboardData();

        expect(repo.getBundleCalls, 1);
        expect(cubit.state, isA<DashboardLoaded>());
        final loaded = cubit.state as DashboardLoaded;
        expect(loaded.inventory.totalStock, 2786);
        expect(loaded.sales.totalRevenue, 1200.0);
        expect(loaded.isBackgroundLoading, false);

        await cubit.close();
      },
    );

    test(
      'protección anti-race-condition al cambiar rápido de almacén',
      () async {
        final repo = _FakeDashboardRepository();
        final wh1Completer =
            Completer<Either<Failure, DashboardBundleEntity>>();
        final wh2Completer =
            Completer<Either<Failure, DashboardBundleEntity>>();

        repo.onGetDashboardBundle = ({
          required SalesTimeFilter filter,
          DateTime? customStartDate,
          DateTime? customEndDate,
          String? warehouseId,
          int daysThreshold = 30,
          int limit = 5,
          bool forceRefresh = false,
        }) {
          if (warehouseId == null) {
            return Future.value(right(_makeBundle()));
          }
          if (warehouseId == 'wh-1') return wh1Completer.future;
          return wh2Completer.future;
        };

        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();

        final f1 = cubit.updateWarehouseFilter(
          warehouseId: 'wh-1',
          warehouseName: 'Almacén 1',
        );
        final f2 = cubit.updateWarehouseFilter(
          warehouseId: 'wh-2',
          warehouseName: 'Almacén 2',
        );

        // Responde primero wh-2 (el más reciente) y luego wh-1 (obsoleto)
        wh2Completer.complete(
          right(_makeBundle(inventory: _makeInventory(totalStock: 222))),
        );
        await f2;

        wh1Completer.complete(
          right(_makeBundle(inventory: _makeInventory(totalStock: 111))),
        );
        await f1;

        final loaded = cubit.state as DashboardLoaded;
        expect(loaded.selectedWarehouseId, 'wh-2');
        expect(loaded.selectedWarehouseName, 'Almacén 2');
        expect(loaded.inventory.totalStock, 222);

        await cubit.close();
      },
    );

    test(
      'protección anti-race-condition al cambiar rápido de filtro temporal',
      () async {
        final repo = _FakeDashboardRepository();
        final weekCompleter =
            Completer<Either<Failure, DashboardSalesBundleEntity>>();
        final monthCompleter =
            Completer<Either<Failure, DashboardSalesBundleEntity>>();

        repo.onGetDashboardSalesBundle = ({
          required SalesTimeFilter filter,
          DateTime? customStartDate,
          DateTime? customEndDate,
          String? warehouseId,
          int limit = 5,
          bool forceRefresh = false,
        }) {
          if (filter == SalesTimeFilter.thisWeek) return weekCompleter.future;
          return monthCompleter.future;
        };

        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();

        final fWeek = cubit.updateSalesFilter(SalesTimeFilter.thisWeek);
        final fMonth = cubit.updateSalesFilter(SalesTimeFilter.thisMonth);

        monthCompleter.complete(
          right(
            DashboardSalesBundleEntity(
              sales: _makeSales(totalRevenue: 9500.0),
              overview: _makeOverview(totalRevenue: 9500.0),
            ),
          ),
        );
        await fMonth;

        // Llega tarde la respuesta vieja de thisWeek
        weekCompleter.complete(
          right(
            DashboardSalesBundleEntity(
              sales: _makeSales(totalRevenue: 400.0),
              overview: _makeOverview(totalRevenue: 400.0),
            ),
          ),
        );
        await fWeek;

        final loaded = cubit.state as DashboardLoaded;
        expect(loaded.salesFilter, SalesTimeFilter.thisMonth);
        expect(loaded.sales.totalRevenue, 9500.0);
        expect(loaded.isSalesLoading, false);

        await cubit.close();
      },
    );

    test(
      'SWR ante error en background conserva datos existentes y expone backgroundError',
      () async {
        final repo = _FakeDashboardRepository();
        var shouldFail = false;
        repo.onGetDashboardBundle = ({
          required SalesTimeFilter filter,
          DateTime? customStartDate,
          DateTime? customEndDate,
          String? warehouseId,
          int daysThreshold = 30,
          int limit = 5,
          bool forceRefresh = false,
        }) async {
          if (shouldFail) {
            return left(
              const NetworkFailure(
                message: 'Sin conexión a internet al refrescar',
              ),
            );
          }
          return right(_makeBundle(sales: _makeSales(totalRevenue: 5432.10)));
        };

        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();
        expect(cubit.state, isA<DashboardLoaded>());

        shouldFail = true;
        await cubit.loadDashboardData(background: true);

        expect(cubit.state, isA<DashboardLoaded>());
        final loaded = cubit.state as DashboardLoaded;
        expect(loaded.sales.totalRevenue, 5432.10);
        expect(loaded.isBackgroundLoading, false);
        expect(loaded.backgroundError, 'Sin conexión a internet al refrescar');

        await cubit.close();
      },
    );

    test(
      'NetworkFailure tipado en carga inicial emite DashboardError con isNetworkError=true',
      () async {
        final repo = _FakeDashboardRepository();
        repo.onGetDashboardBundle =
            ({
              required SalesTimeFilter filter,
              DateTime? customStartDate,
              DateTime? customEndDate,
              String? warehouseId,
              int daysThreshold = 30,
              int limit = 5,
              bool forceRefresh = false,
            }) async => left(const NetworkFailure(message: 'Sin red'));

        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();

        expect(
          cubit.state,
          const DashboardError('Sin red', isNetworkError: true),
        );

        await cubit.close();
      },
    );

    test(
      'resetSession limpia la caché y reinicia el estado a DashboardInitial',
      () async {
        final repo = _FakeDashboardRepository();
        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();
        expect(cubit.state, isA<DashboardLoaded>());

        cubit.resetSession();

        expect(repo.clearCacheCalls, 1);
        expect(cubit.state, const DashboardInitial());

        await cubit.close();
      },
    );
  });

  group('DashboardFormatters y deltas reales', () {
    test(
      'formatMoney y formatInt aplican separador de miles y símbolo dinámico',
      () {
        expect(DashboardFormatters.formatMoney(81172.04), 'S/ 81,172.04');
        expect(
          DashboardFormatters.formatMoney(81172.04, symbol: r'$'),
          r'$ 81,172.04',
        );
        expect(
          DashboardFormatters.formatMoney(-120.5, symbol: '€'),
          '-€ 120.50',
        );
        expect(DashboardFormatters.formatInt(2786), '2,786');
      },
    );

    test(
      'computeRealDelta nunca inventa +15.5% ni +8.4% en período en cero',
      () {
        final zeroBoth = DashboardFormatters.computeRealDelta(
          current: 0,
          previous: 0,
        );
        expect(zeroBoth.text, 'Sin cambio');
        expect(zeroBoth.isNeutral, true);
        expect(zeroBoth.isPositive, false);

        final newSales = DashboardFormatters.computeRealDelta(
          current: 250,
          previous: 0,
        );
        expect(newSales.text, 'Nuevo');
        expect(newSales.isPositive, true);
        expect(newSales.isNeutral, false);

        final dropAll = DashboardFormatters.computeRealDelta(
          current: 0,
          previous: 500,
        );
        expect(dropAll.text, '100.0%');
        expect(dropAll.isPositive, false);
        expect(dropAll.isNeutral, false);

        final growth = DashboardFormatters.computeRealDelta(
          current: 120,
          previous: 100,
        );
        expect(growth.text, '20.0%');
        expect(growth.isPositive, true);
      },
    );
  });

  group('DashboardKpisSection (Widget)', () {
    testWidgets(
      'muestra Sin cambio en día sin ventas y formatea montos con símbolo dinámico',
      (tester) async {
        const adminUser = AuthUserEntity(
          id: 'u-1',
          authUserId: 'au-1',
          email: 'admin@test.com',
          role: 'admin',
          fullName: 'Admin Test',
          phone: '999999999',
          documentType: 'DNI',
          documentNumber: '12345678',
          isActive: true,
        );
        final authCubit = _FakeAuthCubit(adminUser);

        final emptyState = DashboardLoaded(
          inventory: _makeInventory(totalStock: 2786),
          sales: _makeSales(
            totalSales: 0,
            totalRevenue: 0,
            totalProfit: 0,
            averageTicket: 0,
          ),
          overview: _makeOverview(
            totalRevenue: 0,
            totalProfit: 0,
            totalOrders: 0,
            prevRevenue: 0,
            prevProfit: 0,
            prevOrders: 0,
          ),
          criticalBatches: const [],
          salesFilter: SalesTimeFilter.today,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AuthCubit>.value(
              value: authCubit,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: DashboardKpisSection(
                    state: emptyState,
                    currencySymbol: r'$',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('15.5%'), findsNothing);
        expect(find.text('8.4%'), findsNothing);
        expect(find.text('Sin cambio'), findsNWidgets(2));
        expect(find.text(r'$ 0.00'), findsWidgets);
        expect(find.text('2,786 unid.'), findsOneWidget);

        await authCubit.close();
      },
    );
  });

  group('Equatable, LRU Cache y Catálogo', () {
    test('SalesMetricsEntity e InventoryMetricsEntity comparan por valor', () {
      expect(_makeSales(), _makeSales());
      expect(_makeInventory(), _makeInventory());
      expect(
        _makeSales(totalRevenue: 100) == _makeSales(totalRevenue: 200),
        false,
      );
      expect(
        _makeInventory(totalStock: 10) == _makeInventory(totalStock: 20),
        false,
      );
    });

    test(
      'DashboardLruCache respeta el tope de 8 entradas y limpia en clear()',
      () {
        final cache = DashboardLruCache(maxEntries: 8);
        for (int i = 0; i < 10; i++) {
          cache.putBundle('k-$i', _makeBundle());
        }
        expect(cache.bundleCount, 8);
        expect(cache.getBundle('k-0'), isNull);
        expect(cache.getBundle('k-1'), isNull);
        expect(cache.getBundle('k-9'), isNotNull);

        cache.clear();
        expect(cache.bundleCount, 0);
      },
    );

    test(
      'DashboardLruCache.putTopCustomers guarda List<CustomerEntity> inmutable sin TypeError',
      () {
        final cache = DashboardLruCache();
        cache.putTopCustomers('allTime_5', [
          const CustomerEntity(id: 'c-1', fullName: 'Cliente VIP'),
        ]);

        final stored = cache.getTopCustomers('allTime_5');
        expect(stored, isA<List<CustomerEntity>>());
        expect(stored, hasLength(1));
        expect(stored!.first.id, 'c-1');
        expect(
          () => stored.add(const CustomerEntity(id: 'c-2', fullName: 'Otro')),
          throwsUnsupportedError,
        );
      },
    );

    test(
      'DashboardWidgetsCatalog reporta exactamente 11 widgets activos incluyendo financieros',
      () {
        expect(DashboardWidgetsCatalog.activeCount, 11);
        expect(DashboardWidgetsCatalog.defaultVisibleIds.length, 11);
        expect(
          DashboardWidgetsCatalog.defaultVisibleIds,
          containsAll(['financial_position', 'supplier_credits']),
        );
      },
    );
  });

  group('Parseo defensivo Web, Finanzas y Cuentas por Pagar', () {
    test(
      'DashboardJsonParser.parseDashboardBundle soporta LinkedMap<dynamic,dynamic>, strings numéricos y nulls sin TypeError',
      () {
        final rawPayload = <String, dynamic>{
          'inventory': <dynamic, dynamic>{
            'total_stock': '6353',
            'total_products': 45,
            'low_stock_products': '24',
            'total_investment': '12500.50',
            'retail_value': '19800.75',
            'gross_profit': null,
          },
          'overview': <dynamic, dynamic>{
            'from': '2026-12-01',
            'to': '2026-12-01',
            'days': '1',
            'bucket': 'unknown_bucket',
            'total_revenue': '1500.25',
            'total_profit': '420.10',
            'total_collected': '1100.00',
            'total_orders': '5',
            'prev_revenue': 1000,
            'prev_profit': 300,
            'prev_orders': 4,
            'trend': [
              <dynamic, dynamic>{
                'date': '2026-12-01',
                'revenue': '1500.25',
                'profit': '420.10',
                'orders': '5',
              },
            ],
            'weekday': [
              <dynamic, dynamic>{
                'iso_dow': '2',
                'revenue': '1500.25',
                'orders': '5',
              },
            ],
          },
          'best_sellers': [
            <dynamic, dynamic>{
              'product_id': 'prod-123456',
              'name': 'Urea x50kg',
              'qty': '7',
              'revenue': '840.00',
            },
          ],
          'stagnant_products': [
            <dynamic, dynamic>{
              'id': 'st-1',
              'name': 'Legos Bricks Variados',
              'current_stock': '120',
              'unit_cost': '10.5',
              'sale_price': '18.0',
              'tied_up_capital': '1260.00',
              'days_without_sale': '38',
              'last_sale_date': 'fecha-invalida',
            },
          ],
          'active_credits': [
            <dynamic, dynamic>{
              'credit_id': 'cc-1',
              'customer_id': 'cust-1',
              'customer_name': 'Danilore Cliente',
              'current_debt': '150.00',
              'credit_limit': '1000',
              'is_active': 'true',
              'days_with_debt': '46',
              'average_payment_days': '4.2',
              'total_payments_count': '3',
            },
          ],
          'supplier_credits': [
            <dynamic, dynamic>{
              'credit_id': 'sc-1',
              'supplier_id': 'sup-1',
              'supplier_name': 'Agroinsumos del Norte SAC',
              'supplier_ruc': '20601234567',
              'current_debt': '3400.50',
              'credit_limit': '5000',
              'payment_terms_days': '30',
              'days_with_debt': '12',
              'next_due_date': '2026-11-28T00:00:00Z',
              'is_overdue': 'true',
            },
          ],
          'financial_summary': <dynamic, dynamic>{
            'receivables_total': '5223.00',
            'receivables_count': '14',
            'payables_supplier_credits': '3400.50',
            'payables_supplier_count': '3',
            'payables_overdue': '1200.00',
            'payables_po_pending': '800.00',
            'payables_po_count': '2',
            'payables_total': '4200.50',
            'treasury_pen': '8900.25',
            'treasury_usd': '250.00',
            'treasury_accounts_count': '4',
            'period_expenses': '120.10',
            'period_purchases': '950.00',
            'stagnant_total_capital': '125000.00',
            'stagnant_total_count': '18',
          },
          'critical_batches': [
            <dynamic, dynamic>{
              'id': 'b-1',
              'batch_number': 'L-444',
              'expiry_date': '2026-12-10',
              'available_quantity': '15',
              'products': <dynamic, dynamic>{
                'id': 'p-1',
                'name': 'Urea saco x50g',
                'product_images': [
                  <dynamic, dynamic>{
                    'image_url': 'https://example.com/u.png',
                    'is_main': 'true',
                  },
                ],
              },
            },
          ],
          'top_customers': null,
        };

        final bundle = DashboardJsonParser.parseDashboardBundle(rawPayload);

        expect(bundle.inventory.totalStock, 6353);
        expect(bundle.inventory.grossProfit, closeTo(7300.25, 0.01));
        expect(bundle.overview?.bucket, SalesBucket.day);
        expect(bundle.sales.totalSales, 5);
        expect(bundle.stagnantProducts.first.lastSaleDate, isNull);
        expect(bundle.activeCredits.first.isActive, isTrue);
        expect(bundle.supplierCredits.length, 1);
        expect(bundle.supplierCredits.first.isOverdue, isTrue);
        expect(bundle.supplierCredits.first.statusKey, 'overdue');
        expect(bundle.financialSummary.receivablesTotal, 5223.0);
        expect(bundle.financialSummary.payablesTotal, 4200.5);
        expect(bundle.financialSummary.treasuryPen, 8900.25);
        expect(bundle.financialSummary.treasuryUsd, 250.0);
        expect(
          bundle.financialSummary.netProfitFor(420.10),
          closeTo(300.0, 0.01),
        );
        expect(
          bundle.criticalBatches.first['products'],
          isA<Map<String, dynamic>>(),
        );
      },
    );

    test('SalesOverview.fromJson tolera campos faltantes y tipos String', () {
      final overview = SalesOverview.fromJson(const {
        'total_revenue': '250.75',
        'total_profit': null,
        'total_orders': '3',
        'trend': null,
        'weekday': [
          {'iso_dow': '1', 'revenue': '100', 'orders': '1'},
        ],
      });

      expect(overview.totalRevenue, 250.75);
      expect(overview.totalProfit, 0.0);
      expect(overview.totalOrders, 3);
      expect(overview.trend, isEmpty);
      expect(overview.weekday.first.isoDow, 1);
    });

    test('FriendlyErrorMessage sanitiza Runtime type check failed de Web', () {
      final msg = FriendlyErrorMessage.format(
        'Runtime type check failed (details omitted due to --omit-error-details)',
      );
      expect(msg.toLowerCase(), isNot(contains('omit-error-details')));
      expect(msg.toLowerCase(), contains('formato'));
    });

    test(
      'SupplierCreditPayableEntity calcula statusKey y utilizationRatio',
      () {
        const overdue = SupplierCreditPayableEntity(
          creditId: 'c1',
          supplierId: 's1',
          supplierName: 'Prov A',
          currentDebt: 500,
          creditLimit: 1000,
          isOverdue: true,
        );
        const dueSoon = SupplierCreditPayableEntity(
          creditId: 'c2',
          supplierId: 's2',
          supplierName: 'Prov B',
          currentDebt: 900,
          creditLimit: 1000,
        );
        const ok = SupplierCreditPayableEntity(
          creditId: 'c3',
          supplierId: 's3',
          supplierName: 'Prov C',
          currentDebt: 200,
          creditLimit: 1000,
        );

        expect(overdue.statusKey, 'overdue');
        expect(overdue.utilizationRatio, 0.5);
        expect(dueSoon.statusKey, 'due_soon');
        expect(ok.statusKey, 'ok');
      },
    );

    test(
      'DashboardCubit propaga financialSummary, supplierCredits y actualiza gastos/compras al cambiar filtro',
      () async {
        final repo =
            _FakeDashboardRepository()
              ..onGetDashboardBundle = ({
                required SalesTimeFilter filter,
                DateTime? customStartDate,
                DateTime? customEndDate,
                String? warehouseId,
                int daysThreshold = 30,
                int limit = 5,
                bool forceRefresh = false,
              }) async {
                return right(
                  DashboardBundleEntity(
                    inventory: _makeInventory(),
                    sales: _makeSales(),
                    overview: _makeOverview(),
                    supplierCredits: const [
                      SupplierCreditPayableEntity(
                        creditId: 'sc-1',
                        supplierId: 'sup-1',
                        supplierName: 'Molinos del Sur',
                        currentDebt: 1850,
                        creditLimit: 5000,
                      ),
                    ],
                    financialSummary: const DashboardFinancialSummaryEntity(
                      receivablesTotal: 600,
                      receivablesCount: 3,
                      payablesTotal: 1850,
                      payablesSupplierCredits: 1850,
                      payablesSupplierCount: 1,
                      treasuryPen: 4500,
                      periodExpenses: 100,
                      periodPurchases: 400,
                    ),
                  ),
                );
              }
              ..onGetDashboardSalesBundle = ({
                required SalesTimeFilter filter,
                DateTime? customStartDate,
                DateTime? customEndDate,
                String? warehouseId,
                int limit = 5,
                bool forceRefresh = false,
              }) async {
                return right(
                  DashboardSalesBundleEntity(
                    sales: _makeSales(totalRevenue: 4500, totalProfit: 1400),
                    overview: _makeOverview(
                      totalRevenue: 4500,
                      totalProfit: 1400,
                    ),
                    periodExpenses: 620,
                    periodPurchases: 2100,
                  ),
                );
              };

        final cubit = _createCubit(repo);
        await cubit.loadDashboardData();

        var loaded = cubit.state as DashboardLoaded;
        expect(loaded.supplierCredits.length, 1);
        expect(loaded.financialSummary.payablesTotal, 1850);
        expect(loaded.financialSummary.periodExpenses, 100);

        await cubit.updateSalesFilter(SalesTimeFilter.thisMonth);
        loaded = cubit.state as DashboardLoaded;
        expect(loaded.financialSummary.periodExpenses, 620);
        expect(loaded.financialSummary.periodPurchases, 2100);
        expect(loaded.financialSummary.treasuryPen, 4500);

        await cubit.close();
      },
    );
  });
}
