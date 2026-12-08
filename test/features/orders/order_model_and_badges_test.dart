import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:danilore_one_app/core/utils/app_date_formats.dart';
import 'package:danilore_one_app/features/orders/data/models/order_model.dart';
import 'package:danilore_one_app/features/orders/domain/entities/orders_page_bundle.dart';
import 'package:danilore_one_app/features/orders/presentation/bloc/orders/orders_state.dart';
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_badges.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  group('OrderModel & OrderBadges', () {
    test(
      'OrderModel.fromJson parses customer_record_id, profiles and warehouses',
      () {
        final model = OrderModel.fromJson(const {
          'id': '77b11c92-7fe3-433a-8243-5eb8c9bfe19c',
          'customer_id': 'prof-1',
          'customer_record_id': 'cust-1',
          'customer_name': 'Fallback Name',
          'total_amount': 125.0,
          'payment_method': 'CRÉDITO',
          'payment_status': 'PARTIAL',
          'amount_paid': 50.0,
          'status': 'COMPLETED',
          'created_at': '2026-12-01T01:00:00Z',
          'document_type': 'NOTA_VENTA',
          'document_number': 'NV01-00000019',
          'profiles': {
            'id': 'prof-1',
            'full_name': 'Jordan Inga',
            'phone': '999',
          },
          'warehouses': {'id': 'wh-1', 'name': 'Tienda Principal'},
        });

        expect(model.customerId, 'prof-1');
        expect(model.customerRecordId, 'cust-1');
        expect(model.displayCustomerName, 'Jordan Inga');
        expect(model.warehouseName, 'Tienda Principal');
        expect(model.isCreditOrder, isTrue);
        expect(model.pendingAmount, 75.0);
      },
    );

    test('isCreditPayment handles accented and unaccented CRÉDITO', () {
      expect(isCreditPayment('CRÉDITO'), isTrue);
      expect(isCreditPayment('credito'), isTrue);
      expect(isCreditPayment('EFECTIVO'), isFalse);
    });

    test(
      'OrderPaymentInfo returns null for cancelled/returned and Sin cobrar for drafts',
      () {
        const cancelled = OrderModel(
          id: '1',
          status: 'CANCELLED',
          totalAmount: 100,
        );
        expect(OrderPaymentInfo.from(cancelled), isNull);

        const draft = OrderModel(
          id: '2',
          status: 'PENDING',
          paymentStatus: 'PAID',
          totalAmount: 100,
        );
        final info = OrderPaymentInfo.from(draft);
        expect(info?.label, 'Sin cobrar');
        expect(info?.paid, 0);
        expect(info?.remaining, 100);
      },
    );

    test('OrdersState exposes server-computed global KPIs', () {
      const state = OrdersState(
        totalRecords: 80,
        kpis: OrdersKpis(
          totalBilled: 12450.75,
          pendingCount: 7,
          pendingDebt: 450.25,
        ),
      );
      expect(state.totalBilled, 12450.75);
      expect(state.globalPendingCount, 7);
      expect(state.globalPendingDebt, 450.25);
    });

    test('AppDateFormats formats dates without throwing', () {
      final dt = DateTime(2026, 11, 30, 20, 0);
      expect(AppDateFormats.formatShortDate(dt), isNotEmpty);
      expect(
        AppDateFormats.formatShortDateTime(dt, currentYear: 2026),
        isNotEmpty,
      );
    });
  });
}
