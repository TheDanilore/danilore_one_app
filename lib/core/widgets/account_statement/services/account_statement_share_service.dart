import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:danilore_one_app/core/widgets/account_statement/statement_item_model.dart';
import 'package:danilore_one_app/features/customers/domain/entities/customer_credit_report_entity.dart';

/// Resultado del intento de compartir estado de cuenta por canales externos.
enum StatementShareResult { launched, copiedToClipboard, failed }

/// Servicio para construir resúmenes de texto y compartir estados de cuenta.
class AccountStatementShareService {
  const AccountStatementShareService._();

  static const int _maxWhatsAppEncodedChars = 3500;

  /// Construye el texto enriquecido para compartir por mensajería o portapapeles.
  static String buildStatementShareText({
    required String titularName,
    required bool isSupplier,
    required String currencySymbol,
    required double currentBalance,
    required double totalCharged,
    required double totalPaid,
    required List<StatementItem> items,
    CustomerCreditReportEntity? customerReport,
  }) {
    final buffer = StringBuffer();
    final role = isSupplier ? 'PROVEEDOR' : 'CLIENTE';
    final account = customerReport?.account;
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es');
    final shortDateFmt = DateFormat('dd/MM/yy', 'es');

    buffer.writeln('📋 *REPORTE DE ESTADO DE CUENTA ($role)*');
    buffer.writeln('👤 *Titular:* $titularName');
    if (account?.customerDocument != null &&
        account!.customerDocument!.trim().isNotEmpty) {
      buffer.writeln('🪪 *Documento:* ${account.customerDocument!.trim()}');
    }
    if (account?.customerPhone != null &&
        account!.customerPhone!.trim().isNotEmpty) {
      buffer.writeln('📱 *Teléfono:* ${account.customerPhone!.trim()}');
    }
    buffer.writeln('📅 *Fecha:* ${dateFmt.format(DateTime.now())}');
    buffer.writeln('--------------------------------');
    buffer.writeln(
      '💰 *Saldo / Deuda Actual:* $currencySymbol ${currentBalance.toStringAsFixed(2)}',
    );
    if (account != null) {
      final limitLabel =
          account.isUnlimited
              ? 'Sin límite (∞)'
              : '$currencySymbol ${account.creditLimit.toStringAsFixed(2)}';
      final availLabel =
          account.isUnlimited
              ? 'Ilimitado'
              : '$currencySymbol ${account.availableCredit.toStringAsFixed(2)}';
      buffer.writeln('🏦 *Límite:* $limitLabel | *Disponible:* $availLabel');
    }
    buffer.writeln(
      '📈 *Total Cargos:* $currencySymbol ${totalCharged.toStringAsFixed(2)}',
    );
    buffer.writeln(
      '📉 *Total Abonos:* $currencySymbol ${totalPaid.toStringAsFixed(2)}',
    );
    if (customerReport != null && customerReport.totalRefunded > 0) {
      buffer.writeln(
        '↩️ *Reversiones:* $currencySymbol ${customerReport.totalRefunded.toStringAsFixed(2)}',
      );
    }

    if (customerReport != null && customerReport.orders.isNotEmpty) {
      buffer.writeln('--------------------------------');
      buffer.writeln(
        '🧾 *PEDIDOS, BOLETAS Y PRODUCTOS (${customerReport.orders.length}):*',
      );
      for (final order in customerReport.orders) {
        final oDate =
            order.effectiveDate != null
                ? shortDateFmt.format(order.effectiveDate!)
                : '-';
        final oSym = order.currencySymbol;
        buffer.writeln(
          '\n• *${order.displayDocumentTitle}* ($oDate) · ${order.paymentStatusLabel}',
        );
        buffer.writeln(
          '  Total: $oSym ${order.totalAmount.toStringAsFixed(2)} | '
          'Pagado: $oSym ${order.amountPaid.toStringAsFixed(2)} | '
          'Pendiente: $oSym ${order.pendingAmount.toStringAsFixed(2)}',
        );
        if (order.items.isNotEmpty) {
          for (final prod in order.items) {
            buffer.writeln(
              '  - ${prod.formattedQuantity} x ${prod.fullDescription} '
              '@ $oSym ${prod.unitPrice.toStringAsFixed(2)} = '
              '$oSym ${prod.subtotal.toStringAsFixed(2)}',
            );
          }
        } else {
          buffer.writeln('  - (Sin detalle de productos registrado)');
        }
      }
    }

    buffer.writeln('--------------------------------');
    buffer.writeln('📝 *MOVIMIENTOS REGISTRADOS (${items.length}):*');
    if (items.isEmpty) {
      buffer.writeln('• Sin movimientos registrados.');
    } else {
      for (final it in items) {
        final date = it.date != null ? shortDateFmt.format(it.date!) : '-';
        final ref =
            it.orderNumber != null && it.orderNumber!.trim().isNotEmpty
                ? ' · ${it.orderNumber!.trim()}'
                : '';
        final detail =
            it.notes != null && it.notes!.trim().isNotEmpty
                ? it.notes!.trim()
                : (it.method ?? 'N/A');
        buffer.writeln(
          '• $date [${it.typeBadgeLabel}]$ref: '
          '$currencySymbol ${it.amount.toStringAsFixed(2)} ($detail)',
        );
      }
    }
    buffer.writeln('--------------------------------');
    buffer.writeln('Comprobante emitido para control de créditos.');
    return buffer.toString();
  }

  /// Comparte por WhatsApp abriendo la aplicación externa o copiando si es muy extenso.
  static Future<StatementShareResult> shareViaWhatsApp({
    required String text,
    String? phone,
  }) async {
    String cleanPhone = phone ?? '';
    cleanPhone = cleanPhone.replaceAll(RegExp(r'\D'), '');

    final encodedText = Uri.encodeComponent(text);
    if (encodedText.length > _maxWhatsAppEncodedChars) {
      await Clipboard.setData(ClipboardData(text: text));
      return StatementShareResult.copiedToClipboard;
    }

    final urlStr =
        cleanPhone.isNotEmpty
            ? 'https://wa.me/$cleanPhone?text=$encodedText'
            : 'https://wa.me/?text=$encodedText';

    final uri = Uri.parse(urlStr);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return StatementShareResult.launched;
      } else {
        await Clipboard.setData(ClipboardData(text: text));
        return StatementShareResult.copiedToClipboard;
      }
    } catch (e, st) {
      LoggerService.w(
        'No se pudo abrir WhatsApp, copiando al portapapeles',
        tag: 'STATEMENT_SHARE_SERVICE',
        error: e,
        stackTrace: st,
      );
      await Clipboard.setData(ClipboardData(text: text));
      return StatementShareResult.copiedToClipboard;
    }
  }

  /// Comparte por Correo Electrónico (mailto:) o recae en portapapeles.
  static Future<StatementShareResult> shareViaEmail({
    required String text,
    required String titularName,
    required String businessName,
  }) async {
    final subject = Uri.encodeComponent(
      'Reporte de Crédito: $titularName - $businessName',
    );
    final body = Uri.encodeComponent(text);
    final uri = Uri.parse('mailto:?subject=$subject&body=$body');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return StatementShareResult.launched;
      } else {
        await Clipboard.setData(ClipboardData(text: text));
        return StatementShareResult.copiedToClipboard;
      }
    } catch (e, st) {
      LoggerService.w(
        'No se pudo abrir cliente de correo, copiando al portapapeles',
        tag: 'STATEMENT_SHARE_SERVICE',
        error: e,
        stackTrace: st,
      );
      await Clipboard.setData(ClipboardData(text: text));
      return StatementShareResult.copiedToClipboard;
    }
  }

  /// Copia el resumen de texto al portapapeles.
  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }
}
