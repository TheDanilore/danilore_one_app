import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Diálogo modal post-venta POS.
/// Muestra comprobante, vuelto entregado, resumen de pago electrónico y opción de impresión térmica.
class PosSuccessDialog extends StatefulWidget {
  final bool isDraft;
  final Future<void> Function() onPrint;
  final double totalAmount;
  final double? amountReceived;
  final String paymentMethod;
  final String? customerName;
  final String? documentType;
  final String? documentSeries;
  final String? paymentReference;
  final String currencySymbol;

  const PosSuccessDialog({
    super.key,
    required this.isDraft,
    required this.onPrint,
    this.totalAmount = 0.0,
    this.amountReceived,
    this.paymentMethod = 'EFECTIVO',
    this.customerName,
    this.documentType,
    this.documentSeries,
    this.paymentReference,
    this.currencySymbol = 'S/',
  });

  @override
  State<PosSuccessDialog> createState() => _PosSuccessDialogState();
}

class _PosSuccessDialogState extends State<PosSuccessDialog> {
  bool _isGenerating = false;

  bool get _isCashPayment {
    final method = widget.paymentMethod.toUpperCase();
    return method.contains('EFECTIVO') || method.contains('CAJA');
  }

  double get _montoRecibido => widget.amountReceived ?? widget.totalAmount;

  @override
  Widget build(BuildContext context) {
    final vuelto = _montoRecibido - widget.totalAmount;
    final faltaDinero = _isCashPayment && vuelto < -0.01;

    final docType =
        (widget.documentType ?? 'NOTA_VENTA')
            .replaceAll('_', ' ')
            .toUpperCase();
    final docSeries = widget.documentSeries;
    final docLabel =
        docSeries != null && docSeries.isNotEmpty
            ? '$docType • $docSeries'
            : docType;

    final surfaceColor = AppColors.surf(context);
    final subtleBg = AppColors.surfSubtle(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): () {
          Navigator.pop(context, true);
        },
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: surfaceColor,
          titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
          contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
          actionsPadding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (widget.isDraft ? AppColors.warning : AppColors.teal)
                      .withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  widget.isDraft
                      ? Icons.bookmark_added_rounded
                      : Icons.check_circle_rounded,
                  color: widget.isDraft ? AppColors.warning : AppColors.teal,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isDraft ? 'Borrador Guardado' : '¡Venta Exitosa!',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.isDraft
                          ? 'La orden ha sido guardada en borradores.'
                          : 'El pedido fue procesado y el stock actualizado.',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 4),

                  // ── Barra informativa de Comprobante y Cliente ──
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: subtleBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            docLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teal,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 14,
                                color: mutedColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  widget.customerName?.isNotEmpty == true
                                      ? widget.customerName!
                                      : 'Cliente Varios',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: titleColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Si es Borrador
                  if (widget.isDraft) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'TOTAL DEL BORRADOR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: mutedColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.currencySymbol} ${widget.totalAmount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: titleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]
                  // Si es Efectivo: Mostrar la tarjeta HERO DE VUELTO
                  else if (_isCashPayment) ...[
                    _buildCashVueltoHero(vuelto, faltaDinero),
                  ]
                  // Si es otro método (Yape, Plin, Banco, Crédito)
                  else ...[
                    _buildDigitalPaymentSummary(),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            Builder(
              builder: (context) {
                final isNarrow = MediaQuery.sizeOf(context).width < 440;

                final printBtn =
                    widget.isDraft
                        ? null
                        : OutlinedButton.icon(
                          onPressed:
                              _isGenerating
                                  ? null
                                  : () async {
                                    setState(() => _isGenerating = true);
                                    try {
                                      await widget.onPrint();
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isGenerating = false);
                                      }
                                    }
                                  },
                          icon:
                              _isGenerating
                                  ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Icon(Icons.print_rounded, size: 18),
                          label: Text(
                            _isGenerating ? 'Generando...' : 'Imprimir Ticket',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.teal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );

                final newSaleBtn = FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: const Text(
                    'Nueva Venta',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );

                if (isNarrow && printBtn != null) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [printBtn, const SizedBox(height: 8), newSaleBtn],
                  );
                }

                return Row(
                  children: [
                    if (printBtn != null) ...[
                      Expanded(child: printBtn),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: newSaleBtn),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashVueltoHero(double vuelto, bool faltaDinero) {
    final successBg = AppColors.successBg(context);
    final successBorder = AppColors.successBorder(context);
    final successText = AppColors.successText(context);
    final dangerText = AppColors.dangerText(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: faltaDinero ? AppColors.dangerBg(context) : successBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: faltaDinero ? AppColors.dangerBorder(context) : successBorder,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    faltaDinero
                        ? Icons.warning_amber_rounded
                        : Icons.currency_exchange_rounded,
                    size: 16,
                    color: faltaDinero ? dangerText : successText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    faltaDinero ? 'MONTO INSUFICIENTE' : 'VUELTO A ENTREGAR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: faltaDinero ? dangerText : successText,
                    ),
                  ),
                ],
              ),
              if (!faltaDinero && vuelto.abs() < 0.01)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: successBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: successBorder),
                  ),
                  child: Text(
                    'PAGO EXACTO',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: successText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            faltaDinero
                ? 'Faltan ${widget.currencySymbol} ${(-vuelto).toStringAsFixed(2)}'
                : '${widget.currencySymbol} ${(vuelto >= 0 ? vuelto : 0.0).toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
              color: faltaDinero ? dangerText : successText,
            ),
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color:
                faltaDinero ? AppColors.dangerBorder(context) : successBorder,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${widget.currencySymbol} ${widget.totalAmount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: mutedColor,
                ),
              ),
              Text(
                'Pagó con: ${widget.currencySymbol} ${_montoRecibido.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDigitalPaymentSummary() {
    final method = widget.paymentMethod.toUpperCase();
    final isYape = method.contains('YAPE');
    final isPlin = method.contains('PLIN');
    final isCredit = method.contains('CRÉDITO') || method.contains('CREDITO');

    Color badgeColor;
    IconData badgeIcon;
    if (isYape) {
      badgeColor = const Color(0xFF732282); // Yape purple
      badgeIcon = Icons.phone_android_rounded;
    } else if (isPlin) {
      badgeColor = const Color(0xFF00A3E0); // Plin cyan
      badgeIcon = Icons.bolt_rounded;
    } else if (isCredit) {
      badgeColor = AppColors.warning;
      badgeIcon = Icons.credit_score_rounded;
    } else {
      badgeColor = const Color(0xFF2563EB); // Bank/card blue
      badgeIcon = Icons.credit_card_rounded;
    }

    final subtleBg = AppColors.surfSubtle(context);
    final surfaceColor = AppColors.surf(context);
    final borderColor = AppColors.brd(context);
    final titleColor = AppColors.txtPrimary(context);
    final mutedColor = AppColors.txtSecondary(context);
    final faintColor = AppColors.txtMuted(context);
    final successBg = AppColors.successBg(context);
    final successText = AppColors.successText(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 14, color: badgeColor),
                    const SizedBox(width: 5),
                    Text(
                      widget.paymentMethod,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: successBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 12,
                      color: successText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'PAGADO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: successText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'TOTAL COBRADO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${widget.currencySymbol} ${widget.totalAmount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: titleColor,
            ),
          ),
          if (widget.paymentReference?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.receipt_rounded, size: 14, color: mutedColor),
                  const SizedBox(width: 6),
                  Text(
                    'N° Operación: ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: mutedColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.paymentReference!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 13, color: faintColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Pago electrónico confirmado sin cambio de efectivo.',
                  style: TextStyle(fontSize: 11, color: faintColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
