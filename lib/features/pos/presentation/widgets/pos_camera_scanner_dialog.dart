import 'dart:async';

import 'package:flutter/material.dart';
import 'package:danilore_one_app/features/cart/presentation/bloc/cart_cubit.dart';
import 'package:danilore_one_app/features/pos/presentation/services/pos_barcode_scanner_service.dart';
import 'package:danilore_one_app/features/pos/presentation/widgets/camera_scanner/pos_camera_scanner_dialog_impl.dart'
    deferred as scanner_impl;

/// Modos de captura disponibles en el visor de cámara del POS.
enum PosScannerMode {
  /// Escaneo rápido de códigos de barra (1D) y QR tradicionales.
  barcode,

  /// Reconocimiento óptico de caracteres (OCR) para leer etiquetas, marcas y variantes.
  ocrLabel,
}

/// Fachada liviana del visor de cámara POS con carga diferida (`deferred as`),
/// manteniendo `mobile_scanner` y `google_mlkit` fuera del bundle inicial Web.
abstract final class PosCameraScannerDialog {
  /// Abre el modal de escaneo adaptado a la plataforma y garantiza
  /// el apagado total del hardware de la cámara web al salir.
  static Future<PosScanResult?> show(
    BuildContext context, {
    String? warehouseId,
    String? title,
    bool continuousMode = false,
    FutureOr<dynamic> Function(PosScanResult result)? onContinuousScan,
    bool returnRawCode = false,
    CartCubit? cartCubit,
  }) async {
    await scanner_impl.loadLibrary();
    if (!context.mounted) return null;
    return scanner_impl.showPosCameraScannerDialogImpl(
      context,
      warehouseId: warehouseId,
      title: title,
      continuousMode: continuousMode,
      onContinuousScan: onContinuousScan,
      returnRawCode: returnRawCode,
      cartCubit: cartCubit,
    );
  }

  /// Escanea un código de barras o QR físico directamente y retorna su texto plano (raw code).
  static Future<String?> showForRawCode(
    BuildContext context, {
    String? title,
  }) async {
    final result = await show(
      context,
      title: title ?? 'Escanear Código de Barras / QR',
      returnRawCode: true,
    );
    return result?.rawCode;
  }
}
