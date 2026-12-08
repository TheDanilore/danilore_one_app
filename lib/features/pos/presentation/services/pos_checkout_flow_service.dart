import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/services/pos_printer_settings_service.dart';
import 'package:danilore_one_app/core/widgets/app_snackbar.dart';
import 'package:danilore_one_app/core/widgets/batch_edit_sheet.dart';
import 'package:danilore_one_app/features/app_config/presentation/bloc/app_config_cubit.dart';
import 'package:danilore_one_app/features/cart/domain/entities/cart_item_entity.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:danilore_one_app/features/orders/data/utils/order_pdf_generator.dart'
    deferred as order_pdf;
import 'package:danilore_one_app/features/orders/presentation/widgets/admin/orders/order_receipt_export_sheet.dart';
import 'package:danilore_one_app/features/pos/presentation/bloc/pos/pos_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/pos_checkout/pos_dialogs.dart';

/// Servicio de coordinación para los flujos compartidos del Checkout POS
/// (Móvil y Escritorio), evitando duplicación de código y acceso directo a repositorios.
class PosCheckoutFlowService {
  const PosCheckoutFlowService._();

  /// Actualiza el stock disponible de los ítems en el carrito para el almacén seleccionado.
  static Future<void> updateCartItemsStockForWarehouse(
    BuildContext context, {
    required String warehouseId,
    bool showErrorSnackbar = false,
  }) async {
    final cartCubit = context.read<CartCubit>();
    final items = cartCubit.state.items.values.toList();
    if (items.isEmpty) return;

    final variantIds =
        items
            .where((i) => i.variantId != null && i.variantId!.isNotEmpty)
            .map((i) => i.variantId!)
            .toSet()
            .toList();
    if (variantIds.isEmpty) return;

    final posCubit = context.read<PosCubit>();
    final res = await posCubit.fetchVariantStocks(
      variantIds,
      warehouseId: warehouseId,
    );

    res.fold(
      (failure) {
        LoggerService.e(
          'Error al verificar stock de carrito por almacén: ${failure.message}',
          tag: 'PosCheckoutFlowService',
          error: failure.message,
        );
        if (showErrorSnackbar && context.mounted) {
          AppSnackbar.show(
            context,
            message: 'Alerta al verificar stock: ${failure.message}',
            type: SnackbarType.warning,
          );
        }
      },
      (stockMap) {
        cartCubit.updateBatchAvailableStock(stockMap);
      },
    );
  }

  /// Selecciona un cliente en el POS leyendo de forma unificada `wallet_balance` y datos fiscales.
  static Future<void> selectClient(
    BuildContext context, {
    required Map<String, dynamic> client,
    required TextEditingController clientCtrl,
    TextEditingController? pointsCtrl,
  }) async {
    final posCubit = context.read<PosCubit>();
    final id = client['id'] as String?;
    if (id == null || id.isEmpty) return;

    final fullName = (client['full_name'] as String?) ?? '';
    final rawBalance =
        client['wallet_balance'] ?? client['points_balance'] ?? 0;
    final saldo = rawBalance is num ? rawBalance.toInt() : 0;

    posCubit.setClient(
      id,
      fullName,
      saldo,
      docNumber: client['document_number'] as String?,
      docType: client['document_type'] as String?,
      address: client['address'] as String?,
    );

    clientCtrl.text = fullName;
    if (pointsCtrl != null) {
      pointsCtrl.text = '0';
    }
    FocusScope.of(context).unfocus();

    await posCubit.fetchClientCredit(id);
  }

  /// Abre la hoja modal de selección manual de lotes (override sobre FEFO).
  static Future<void> showBatchEditSheet(
    BuildContext context, {
    required CartItemEntity item,
  }) async {
    if (item.variantId == null || item.variantId!.isEmpty) return;
    final posCubit = context.read<PosCubit>();
    final warehouseId = posCubit.state.selectedWarehouseId;
    if (warehouseId == null) {
      AppSnackbar.show(
        context,
        message: 'Selecciona un almacén primero',
        type: SnackbarType.warning,
      );
      return;
    }

    try {
      final batchesResult = await posCubit.fetchBatchesForVariant(
        item.variantId!,
        warehouseId,
      );

      await batchesResult.fold<Future<void>>(
        (failure) async {
          if (!context.mounted) return;
          AppSnackbar.show(
            context,
            message: 'Error cargando lotes: ${failure.message}',
            type: SnackbarType.error,
          );
        },
        (batches) async {
          if (batches.isEmpty) {
            if (!context.mounted) return;
            AppSnackbar.show(
              context,
              message: 'No hay lotes con stock para este producto.',
              type: SnackbarType.warning,
            );
            return;
          }

          final saved = posCubit.state.batchOverrides[item.cartKey];
          if (saved != null) {
            for (final s in saved) {
              final idx = batches.indexWhere((b) => b.batchId == s.batchId);
              if (idx >= 0) batches[idx].assigned = s.assigned;
            }
          } else {
            int remaining = item.quantity;
            for (final b in batches) {
              if (remaining <= 0) break;
              b.assigned = (remaining > b.available) ? b.available : remaining;
              remaining -= b.assigned;
            }
          }

          if (!context.mounted) return;
          final result = await BatchEditSheet.show(
            context,
            productName: item.productName,
            variantLabel: item.variantLabel,
            totalRequired: item.quantity,
            batches: batches,
          );

          if (result != null && context.mounted) {
            if (result.isEmpty) {
              posCubit.clearBatchOverride(item.cartKey);
              AppSnackbar.show(
                context,
                message: 'Restablecido a FEFO automático',
                type: SnackbarType.info,
              );
            } else {
              posCubit.setBatchOverride(item.cartKey, result);
            }
          }
        },
      );
    } catch (e, st) {
      LoggerService.e(
        'Error cargando lotes',
        tag: 'PosCheckoutFlowService',
        error: e,
        stackTrace: st,
      );
      if (context.mounted) {
        AppSnackbar.show(
          context,
          message: 'Error cargando lotes: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  /// Ejecuta limpieza post-venta, actualización de saldo local (solo no-crédito),
  /// auto-impresión térmica si está activada en preferencias, y diálogo de éxito.
  static Future<void> handleSaleSuccess(
    BuildContext context, {
    required PosCubit posCubit,
    required CartCubit cartCubit,
    required String orderId,
    required bool isDraft,
    required double totalAmount,
    required double? amountReceived,
    required String paymentMethod,
    required String customerName,
    required String documentType,
    required String? documentSeries,
    required String? paymentReference,
    required String currencySymbol,
    required String? accountId,
    TextEditingController? clientCtrl,
    TextEditingController? pointsCtrl,
    TextEditingController? discountCtrl,
  }) async {
    posCubit.removeClient();
    posCubit.setPuntosAUsar(0);
    posCubit.setDiscountText('');
    posCubit.setPaymentReference(null);
    cartCubit.clearCart();
    posCubit.clearAllBatchOverrides();

    clientCtrl?.clear();
    if (pointsCtrl != null) pointsCtrl.text = '0';
    discountCtrl?.clear();

    // Solo sumar saldo a la cuenta si fue pago inmediato (no borrador ni crédito)
    final isCredito = paymentMethod.toUpperCase() == 'CRÉDITO';
    if (accountId != null && !isDraft && !isCredito) {
      posCubit.updateAccountBalanceLocal(
        accountId: accountId,
        deltaAmount: totalAmount,
      );
    }

    // Disparo automático de impresión térmica si el usuario lo activó en Configuración
    if (!isDraft) {
      unawaited(
        _tryAutoPrintTicket(
          context,
          posCubit: posCubit,
          orderId: orderId,
          amountReceived: amountReceived,
        ),
      );
    }

    if (!context.mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => PosSuccessDialog(
            isDraft: isDraft,
            totalAmount: totalAmount,
            amountReceived: amountReceived,
            paymentMethod: paymentMethod,
            customerName: customerName,
            documentType: documentType,
            documentSeries: documentSeries,
            paymentReference: paymentReference,
            currencySymbol: currencySymbol,
            onPrint: () async {
              try {
                final detailsRes = await posCubit.fetchOrderDetailsForTicket(
                  orderId,
                );
                await detailsRes.fold<Future<void>>(
                  (failure) async {
                    if (dialogContext.mounted) {
                      AppSnackbar.show(
                        dialogContext,
                        message:
                            'Error cargando comprobante: ${failure.message}',
                        type: SnackbarType.error,
                      );
                    }
                  },
                  (details) async {
                    if (dialogContext.mounted) {
                      await OrderReceiptExportSheet.show(
                        dialogContext,
                        order: details.order,
                        initialItems: details.items,
                        isSaleSuccess: true,
                        amountReceived: amountReceived,
                      );
                    }
                  },
                );
              } catch (e, st) {
                LoggerService.e(
                  'Error generando comprobante',
                  tag: 'PosCheckoutFlowService',
                  error: e,
                  stackTrace: st,
                );
                if (dialogContext.mounted) {
                  AppSnackbar.show(
                    dialogContext,
                    message: 'Error generando comprobante: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
          ),
    );
  }

  static Future<void> _tryAutoPrintTicket(
    BuildContext context, {
    required PosCubit posCubit,
    required String orderId,
    required double? amountReceived,
  }) async {
    try {
      await PosPrinterSettingsService.init();
      if (!PosPrinterSettingsService.autoPrintNotifier.value) return;

      final config = context.mounted ? context.read<AppConfigCubit>() : null;
      final detailsRes = await posCubit.fetchOrderDetailsForTicket(orderId);
      await detailsRes.fold<Future<void>>(
        (failure) async {
          LoggerService.w(
            'Auto-impresión omitida: ${failure.message}',
            tag: 'PosCheckoutFlowService',
          );
        },
        (details) async {
          await order_pdf.loadLibrary();
          await order_pdf.OrderPdfGenerator.printTicket(
            details.order,
            items: details.items,
            businessName: config?.businessName ?? 'Danilore One',
            taxId: config?.businessTaxId ?? '',
            address: config?.businessAddress ?? '',
            phone: config?.businessPhone ?? '',
            amountReceived: amountReceived,
          );
        },
      );
    } catch (e, st) {
      LoggerService.w(
        'Error en auto-impresión térmica: $e',
        tag: 'PosCheckoutFlowService',
        error: e,
        stackTrace: st,
      );
    }
  }
}
