import 'package:danilore_one_app/features/customers/domain/entities/customer_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/customer_credit_aging_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_bundle_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/dashboard_financial_summary_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/inventory_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_metrics_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/stagnant_product_entity.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/supplier_credit_payable_entity.dart';

/// Capa de parseo defensivo contra variaciones de tipos en runtime (Flutter Web
/// `JSArray`/`LinkedMap`, números serializados como `String` o `null`).
///
/// Prohíbe casts directos (`as Map`, `as List`, `as num`, `as String`) para
/// erradicar `Runtime type check failed` en builds compilados con
/// `--omit-error-details`.
class DashboardJsonParser {
  const DashboardJsonParser._();

  // ── Primitivas seguras ────────────────────────────────────────────────────

  static Map<String, dynamic> safeMap(dynamic raw) {
    if (raw == null) return const <String, dynamic>{};
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      final out = <String, dynamic>{};
      for (final entry in raw.entries) {
        out[entry.key?.toString() ?? ''] = entry.value;
      }
      return out;
    }
    return const <String, dynamic>{};
  }

  static Map<String, dynamic> safeDeepMap(dynamic raw) {
    if (raw == null) return const <String, dynamic>{};
    if (raw is Map) {
      final out = <String, dynamic>{};
      for (final entry in raw.entries) {
        final key = entry.key?.toString() ?? '';
        final val = entry.value;
        if (val is Map) {
          out[key] = safeDeepMap(val);
        } else if (val is Iterable) {
          out[key] = safeDeepList(val);
        } else {
          out[key] = val;
        }
      }
      return out;
    }
    return const <String, dynamic>{};
  }

  static List<dynamic> safeDeepList(dynamic raw) {
    if (raw is! Iterable) return const <dynamic>[];
    return raw.map((item) {
      if (item is Map) return safeDeepMap(item);
      if (item is Iterable) return safeDeepList(item);
      return item;
    }).toList();
  }

  static List<Map<String, dynamic>> safeMapList(dynamic raw) {
    if (raw is! Iterable) return const <Map<String, dynamic>>[];
    final out = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is Map) {
        out.add(safeMap(item));
      }
    }
    return out;
  }

  static double safeDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw == null) return fallback;
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      final cleaned = raw.trim();
      if (cleaned.isEmpty) return fallback;
      return double.tryParse(cleaned) ?? fallback;
    }
    return fallback;
  }

  static int safeInt(dynamic raw, [int fallback = 0]) {
    if (raw == null) return fallback;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final cleaned = raw.trim();
      if (cleaned.isEmpty) return fallback;
      return int.tryParse(cleaned) ??
          double.tryParse(cleaned)?.toInt() ??
          fallback;
    }
    return fallback;
  }

  static bool safeBool(dynamic raw, [bool fallback = false]) {
    if (raw == null) return fallback;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final s = raw.trim().toLowerCase();
      if (s == 'true' || s == '1' || s == 't' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'f' || s == 'no') return false;
    }
    return fallback;
  }

  static String safeString(dynamic raw, [String fallback = '']) {
    if (raw == null) return fallback;
    final s = raw.toString();
    return s.isEmpty ? fallback : s;
  }

  static String? safeNullableString(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    return s.isEmpty ? null : s;
  }

  static DateTime? safeDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  // ── Parseadores de Entidades del Dashboard ────────────────────────────────

  static DashboardBundleEntity parseDashboardBundle(Map<String, dynamic> raw) {
    final root = safeMap(raw);
    final inventory = parseInventoryMetrics(safeMap(root['inventory']));

    final salesBundle = parseSalesBundle({
      'overview': root['overview'],
      'best_sellers': root['best_sellers'],
      'period_expenses': root['period_expenses'],
      'period_purchases': root['period_purchases'],
    });

    final stagnantList =
        safeMapList(root['stagnant_products']).map((m) {
          return StagnantProductEntity(
            id: safeString(m['id']),
            name: safeString(m['name'], 'Producto'),
            category: safeString(m['category'], 'General'),
            imageUrl: safeNullableString(m['image_url']),
            currentStock: safeInt(m['current_stock']),
            unitCost: safeDouble(m['unit_cost']),
            salePrice: safeDouble(m['sale_price']),
            tiedUpCapital: safeDouble(m['tied_up_capital']),
            daysWithoutSale: safeInt(m['days_without_sale']),
            lastSaleDate: safeDate(m['last_sale_date']),
          );
        }).toList();

    final creditsList =
        safeMapList(root['active_credits']).map((m) {
          return CustomerCreditAgingEntity(
            creditId: safeString(m['credit_id']),
            customerId: safeString(m['customer_id']),
            customerName: safeString(m['customer_name'], 'Cliente'),
            customerPhone: safeNullableString(m['customer_phone']),
            customerDocument: safeNullableString(m['customer_document']),
            creditLimit: safeDouble(m['credit_limit']),
            currentDebt: safeDouble(m['current_debt']),
            isActive: safeBool(m['is_active'], true),
            daysWithDebt: safeInt(m['days_with_debt']),
            averagePaymentDays: safeDouble(m['average_payment_days']),
            totalPaymentsCount: safeInt(m['total_payments_count']),
            lastChargeDate: safeDate(m['last_charge_date']),
            lastPaymentDate: safeDate(m['last_payment_date']),
          );
        }).toList();

    final supplierCredits = parseSupplierCreditsList(root['supplier_credits']);
    final financialSummary = parseFinancialSummary(
      safeMap(root['financial_summary']),
    );

    final batchesRaw = root['critical_batches'];
    final batchesList =
        batchesRaw is Iterable
            ? batchesRaw.whereType<Map>().map((e) => safeDeepMap(e)).toList()
            : const <Map<String, dynamic>>[];

    final topCustomers = parseTopCustomersList(root['top_customers']);

    return DashboardBundleEntity(
      inventory: inventory,
      sales: salesBundle.sales,
      overview: salesBundle.overview,
      stagnantProducts: stagnantList,
      activeCredits: creditsList,
      supplierCredits: supplierCredits,
      financialSummary: financialSummary,
      criticalBatches: batchesList,
      topCustomers: topCustomers,
    );
  }

  static DashboardSalesBundleEntity parseSalesBundle(Map<String, dynamic> raw) {
    final root = safeMap(raw);
    final overviewMap = safeMap(root['overview']);
    final SalesOverview? overview =
        overviewMap.isNotEmpty ? SalesOverview.fromJson(overviewMap) : null;

    final periodExpenses = safeDouble(root['period_expenses']);
    final periodPurchases = safeDouble(root['period_purchases']);

    final bestSellers =
        safeMapList(root['best_sellers']).map<Map<String, dynamic>>((m) {
          final prodId = safeString(m['product_id']);
          final qty = safeInt(m['qty']);
          final revenue = safeDouble(m['revenue']);
          final shortId = prodId.length > 5 ? prodId.substring(0, 5) : prodId;
          return {
            'id': '#$shortId',
            'productId': prodId,
            'name': safeString(m['name'], 'Producto'),
            'imageUrl': safeNullableString(m['image_url']),
            'category': safeString(m['category'], 'General'),
            'qty': qty,
            'sold': '$qty unid.',
            'revenueAmount': revenue,
            'revenue': 'S/ ${revenue.toStringAsFixed(2)}',
            'rating': '★ 5.0',
            'status': qty >= 5 ? 'Alta Rotación' : 'Estable',
          };
        }).toList();

    if (overview == null) {
      return DashboardSalesBundleEntity(
        sales: SalesMetricsEntity.empty(),
        overview: null,
        periodExpenses: periodExpenses,
        periodPurchases: periodPurchases,
      );
    }

    const dayLabels = <int, String>{
      7: 'Dom',
      1: 'Lun',
      2: 'Mar',
      3: 'Mié',
      4: 'Jue',
      5: 'Vie',
      6: 'Sáb',
    };
    const fullDayNames = <int, String>{
      7: 'Domingo',
      1: 'Lunes',
      2: 'Martes',
      3: 'Miércoles',
      4: 'Jueves',
      5: 'Viernes',
      6: 'Sábado',
    };

    final byDow = <int, WeekdayActivity>{
      for (final w in overview.weekday) w.isoDow: w,
    };
    int? peakDow;
    double maxDowVal = 0.0;
    for (final w in overview.weekday) {
      if (w.revenue > maxDowVal) {
        maxDowVal = w.revenue;
        peakDow = w.isoDow;
      }
    }

    final weeklyActivity =
        const [7, 1, 2, 3, 4, 5, 6].map((dow) {
          final w = byDow[dow];
          return {
            'day': dayLabels[dow]!,
            'val': w?.revenue ?? 0.0,
            'orders': w?.orders ?? 0,
            'active': peakDow == dow && maxDowVal > 0,
          };
        }).toList();

    final peakDayLabel =
        peakDow != null && maxDowVal > 0
            ? '${fullDayNames[peakDow]} (S/ ${maxDowVal.toStringAsFixed(0)})'
            : 'Sin ventas';

    final trendPoints =
        overview.trend.isEmpty
            ? const [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
            : overview.trend.map((p) => p.revenue).toList();

    final sales = SalesMetricsEntity(
      totalSales: overview.totalOrders,
      totalRevenue: overview.totalRevenue,
      totalProfit: overview.totalProfit,
      replacementFund: overview.costOfGoods,
      averageTicket: overview.averageTicket,
      salesMargin: overview.margin,
      bestSellers: bestSellers,
      weeklyActivity: weeklyActivity,
      peakDayLabel: peakDayLabel,
      revenueTrendPoints: trendPoints,
    );

    return DashboardSalesBundleEntity(
      sales: sales,
      overview: overview,
      periodExpenses: periodExpenses,
      periodPurchases: periodPurchases,
    );
  }

  static InventoryMetricsEntity parseInventoryMetrics(
    Map<String, dynamic> raw,
  ) {
    final map = safeMap(raw);
    final totalStock = safeInt(map['total_stock']);
    final totalProducts = safeInt(map['total_products']);
    final lowStock = safeInt(map['low_stock_products']);
    final totalInvestment = safeDouble(map['total_investment']);
    final retailValue = safeDouble(map['retail_value']);
    final hasGross =
        map.containsKey('gross_profit') && map['gross_profit'] != null;
    final grossProfit =
        hasGross
            ? safeDouble(map['gross_profit'])
            : (retailValue - totalInvestment);
    final expectedMaxProfit =
        map['expected_max_profit'] != null
            ? safeDouble(map['expected_max_profit'], grossProfit)
            : grossProfit;
    final expectedMinProfit =
        map['expected_min_profit'] != null
            ? safeDouble(map['expected_min_profit'], grossProfit)
            : grossProfit;
    final grossMargin =
        retailValue > 0 ? (grossProfit / retailValue) * 100.0 : 0.0;

    return InventoryMetricsEntity(
      totalStock: totalStock,
      lowStockProducts: lowStock,
      totalInvestment: totalInvestment,
      retailValue: retailValue,
      grossProfit: grossProfit,
      expectedMaxProfit: expectedMaxProfit,
      expectedMinProfit: expectedMinProfit,
      grossMargin: grossMargin,
      totalProducts: totalProducts,
    );
  }

  static DashboardFinancialSummaryEntity parseFinancialSummary(
    Map<String, dynamic> raw,
  ) {
    if (raw.isEmpty) return const DashboardFinancialSummaryEntity();
    final m = safeMap(raw);
    return DashboardFinancialSummaryEntity(
      receivablesTotal: safeDouble(m['receivables_total']),
      receivablesCount: safeInt(m['receivables_count']),
      payablesSupplierCredits: safeDouble(m['payables_supplier_credits']),
      payablesSupplierCount: safeInt(m['payables_supplier_count']),
      payablesOverdue: safeDouble(m['payables_overdue']),
      payablesPoPending: safeDouble(m['payables_po_pending']),
      payablesPoCount: safeInt(m['payables_po_count']),
      payablesTotal: safeDouble(m['payables_total']),
      treasuryPen: safeDouble(m['treasury_pen']),
      treasuryUsd: safeDouble(m['treasury_usd']),
      treasuryAccountsCount: safeInt(m['treasury_accounts_count']),
      periodExpenses: safeDouble(m['period_expenses']),
      periodPurchases: safeDouble(m['period_purchases']),
      stagnantTotalCapital: safeDouble(m['stagnant_total_capital']),
      stagnantTotalCount: safeInt(m['stagnant_total_count']),
    );
  }

  static List<SupplierCreditPayableEntity> parseSupplierCreditsList(
    dynamic raw,
  ) {
    return safeMapList(raw).map((m) {
      return SupplierCreditPayableEntity(
        creditId: safeString(m['credit_id']),
        supplierId: safeString(m['supplier_id']),
        supplierName: safeString(m['supplier_name'], 'Proveedor'),
        supplierRuc: safeNullableString(m['supplier_ruc']),
        supplierPhone: safeNullableString(m['supplier_phone']),
        currentDebt: safeDouble(m['current_debt']),
        creditLimit: safeDouble(m['credit_limit']),
        paymentTermsDays: safeInt(m['payment_terms_days'], 30),
        daysWithDebt: safeInt(m['days_with_debt']),
        nextDueDate: safeDate(m['next_due_date']),
        isOverdue: safeBool(m['is_overdue']),
      );
    }).toList();
  }

  static List<CustomerEntity> parseTopCustomersList(dynamic rows) {
    return safeMapList(rows).map((m) {
      return CustomerEntity(
        id: safeString(m['id']),
        fullName: safeString(m['full_name'], 'Cliente'),
        phone: safeNullableString(m['phone']),
        documentNumber: safeNullableString(m['document_number']),
        documentType: safeNullableString(m['document_type']),
        avatarUrl: safeNullableString(m['avatar_url']),
        walletBalance: safeDouble(m['wallet_balance']),
        isActive: safeBool(m['is_active'], true),
        createdAt: safeDate(m['created_at']),
        currentDebt: safeDouble(m['current_debt']),
        creditLimit: safeDouble(m['credit_limit']),
        totalRevenue: safeDouble(m['total_revenue']),
        orderCount: safeInt(m['order_count']),
        lastOrderAt: safeDate(m['last_order_at']),
      );
    }).toList();
  }
}
