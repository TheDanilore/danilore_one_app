import 'package:flutter/material.dart';

/// Badge unificado de motivo de salida para Tabla, Tarjeta y Detail Sheet.
class InventoryExitReasonBadge extends StatelessWidget {
  final String? reason;
  final bool detailed;

  const InventoryExitReasonBadge({
    super.key,
    required this.reason,
    this.detailed = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = (reason ?? 'AJUSTE').trim().toUpperCase();

    final Color bg;
    final Color border;
    final Color text;
    final IconData icon;

    if (normalized.contains('MERMA') ||
        normalized.contains('DAÑO') ||
        normalized.contains('DAMAGED')) {
      bg = const Color(0xFFFEF2F2);
      border = const Color(0xFFFECDD3);
      text = const Color(0xFFDC2626);
      icon = Icons.delete_outline_rounded;
    } else if (normalized.contains('VENC') ||
        normalized.contains('CADUC') ||
        normalized.contains('EXPIRED')) {
      bg = const Color(0xFFFFFBEB);
      border = const Color(0xFFFDE68A);
      text = const Color(0xFFB45309);
      icon = Icons.event_busy_rounded;
    } else if (normalized.contains('ROBO') ||
        normalized.contains('PÉRDIDA') ||
        normalized.contains('THEFT')) {
      bg = const Color(0xFFFFF1F2);
      border = const Color(0xFFFDA4AF);
      text = const Color(0xFF9F1239);
      icon = Icons.report_problem_outlined;
    } else if (normalized.contains('TRASLAD') ||
        normalized.contains('TRANSFER')) {
      bg = const Color(0xFFFAF5FF);
      border = const Color(0xFFE9D5FF);
      text = const Color(0xFF7E22CE);
      icon = Icons.swap_horiz_rounded;
    } else if (normalized.contains('USO') ||
        normalized.contains('CONSUMO') ||
        normalized.contains('INTERNO') ||
        normalized.contains('INTERNAL')) {
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFFA7F3D0);
      text = const Color(0xFF047857);
      icon = Icons.home_repair_service_outlined;
    } else {
      bg = const Color(0xFFEFF6FF);
      border = const Color(0xFFBFDBFE);
      text = const Color(0xFF1D4ED8);
      icon = Icons.tune_rounded;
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
          Flexible(
            child: Text(
              normalized,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: detailed ? 12 : 10.5,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
