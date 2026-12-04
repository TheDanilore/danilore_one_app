import 'package:flutter/material.dart';

/// Badge unificado de condición de pago / origen para Tabla, Tarjeta y Detail Sheet.
/// Garantiza que valores como `NINGUNO` o `ORDEN_COMPRA` nunca se muestren como `Contado`.
class InventoryEntryPaymentBadge extends StatelessWidget {
  final String? paymentMode;
  final bool detailed;

  const InventoryEntryPaymentBadge({
    super.key,
    required this.paymentMode,
    this.detailed = false,
  });

  @override
  Widget build(BuildContext context) {
    final mode = (paymentMode ?? '').trim().toUpperCase();

    final Color bg;
    final Color border;
    final Color text;
    final String label;
    final IconData icon;

    if (mode == 'CONTADO') {
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFFA7F3D0);
      text = const Color(0xFF047857);
      label = detailed ? 'Al Contado' : 'Contado';
      icon = Icons.payments_rounded;
    } else if (mode.contains('CREDIT') || mode.contains('CRÉDITO')) {
      bg = const Color(0xFFEFF6FF);
      border = const Color(0xFFBFDBFE);
      text = const Color(0xFF1D4ED8);
      label = detailed ? 'Al Crédito' : 'Crédito';
      icon = Icons.credit_card_rounded;
    } else if (mode == 'AJUSTE' || mode.contains('AJUSTE')) {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      text = const Color(0xFFB45309);
      label = detailed ? 'Ajuste de Stock' : 'Ajuste';
      icon = Icons.tune_rounded;
    } else if (mode == 'ORDEN_COMPRA' || mode == 'OC') {
      bg = const Color(0xFFFAF5FF);
      border = const Color(0xFFE9D5FF);
      text = const Color(0xFF7E22CE);
      label = detailed ? 'Orden de Compra' : 'Orden Compra';
      icon = Icons.receipt_long_rounded;
    } else if (mode == 'DONACION' || mode == 'DONACIÓN') {
      bg = const Color(0xFFFDF4FF);
      border = const Color(0xFFF0ABFC);
      text = const Color(0xFF86198F);
      label = 'Donación';
      icon = Icons.volunteer_activism_rounded;
    } else if (mode == 'TRANSFERENCIA') {
      bg = const Color(0xFFF0F9FF);
      border = const Color(0xFFBAE6FD);
      text = const Color(0xFF0369A1);
      label = 'Transferencia';
      icon = Icons.sync_alt_rounded;
    } else {
      // NINGUNO, vacío o nulo -> estilo neutro sin insinuar pago en efectivo
      bg = const Color(0xFFF1F5F9);
      border = const Color(0xFFCBD5E1);
      text = const Color(0xFF475569);
      label = 'Sin pago';
      icon = Icons.remove_circle_outline_rounded;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: detailed ? 10 : 7,
        vertical: detailed ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(detailed ? 8 : 6),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: detailed ? 12 : 11, color: text),
          SizedBox(width: detailed ? 5 : 4),
          Text(
            label,
            style: TextStyle(
              fontSize: detailed ? 12 : 10.5,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}
