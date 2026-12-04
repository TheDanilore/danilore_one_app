import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:danilore_one_app/core/di/injection_container.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_order_form/purchase_order_form_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/purchase_orders/purchase_orders_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credit_movements/supplier_credit_movements_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/supplier_credits/supplier_credits_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/bloc/suppliers/suppliers_cubit.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/purchase_order_form_screen.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/purchase_orders_screen.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/supplier_credit_movements_screen.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/supplier_credits_screen.dart';
import 'package:danilore_one_app/features/purchases/presentation/screens/suppliers_screen.dart';

class PurchasesRoutes {
  static List<RouteBase> get adminRoutes => [
    GoRoute(
      path: '/purchase-orders/form',
      builder: (context, state) {
        final editOrderId = state.uri.queryParameters['editOrderId'];
        return BlocProvider(
          create: (_) => sl<PurchaseOrderFormCubit>(),
          child: PurchaseOrderFormScreen(editOrderId: editOrderId),
        );
      },
    ),
    GoRoute(
      path: '/purchase-orders',
      builder: (context, state) {
        final orderId =
            state.uri.queryParameters['selectedId'] ??
            state.uri.queryParameters['orderId'];
        return BlocProvider.value(
          value: sl<PurchaseOrdersCubit>(),
          child: PurchaseOrdersScreen(targetOrderId: orderId),
        );
      },
    ),
    GoRoute(
      path: '/supplier-credit-movements/:creditId',
      builder: (context, state) {
        final creditId = state.pathParameters['creditId'] ?? '';
        final args = state.extra as Map<String, dynamic>? ?? {};
        final supplierName =
            args['supplierName'] as String? ??
            state.uri.queryParameters['name'] ??
            '';
        final currentDebt =
            (args['currentDebt'] as num?)?.toDouble() ??
            double.tryParse(state.uri.queryParameters['debt'] ?? '0') ??
            0.0;
        final creditLimit =
            (args['creditLimit'] as num?)?.toDouble() ??
            double.tryParse(state.uri.queryParameters['limit'] ?? '0') ??
            0.0;
        final initialPoId =
            state.uri.queryParameters['poId'] ??
            state.uri.queryParameters['selectedId'];
        return BlocProvider(
          create:
              (_) => sl<SupplierCreditMovementsCubit>(
                param1: creditId,
                param2: supplierName,
              )..seedAccountHeader(
                supplierName: supplierName,
                currentDebt: currentDebt,
                creditLimit: creditLimit,
              ),
          child: SupplierCreditMovementsScreen(
            creditId: creditId,
            supplierName: supplierName,
            currentDebt: currentDebt,
            creditLimit: creditLimit,
            initialPoId: initialPoId,
          ),
        );
      },
    ),
    GoRoute(
      path: '/supplier-credits',
      builder:
          (context, state) => BlocProvider(
            create: (_) => sl<SupplierCreditsCubit>(),
            child: const SupplierCreditsScreen(),
          ),
    ),
    GoRoute(
      path: '/suppliers',
      builder:
          (context, state) => BlocProvider(
            create: (_) => sl<SuppliersCubit>(),
            child: const SuppliersScreen(),
          ),
    ),
  ];
}
