import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_picker_tokens.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';

/// Cabecera corporativa del modal de selección de rango de fechas.
class DateRangePickerHeader extends StatelessWidget {
  final DateRangePickerTokens tokens;
  final VoidCallback onClose;

  const DateRangePickerHeader({
    super.key,
    required this.tokens,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tokens.iconBadgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.date_range_rounded,
              color: tokens.accentLight,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rango de Fechas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Selecciona el período para filtrar las métricas y registros',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: Icon(
              Icons.close_rounded,
              size: 20,
              color: tokens.textSecondary,
            ),
            tooltip: 'Cerrar',
            splashRadius: 20,
          ),
        ],
      ),
    );
  }
}

/// Pie del modal con resumen del rango activo y botones Cancelar / Aplicar.
class DateRangePickerFooter extends StatelessWidget {
  final DateTime startDate;
  final DateTime? endDate;
  final DateRangePickerTokens tokens;
  final VoidCallback onCancel;
  final VoidCallback onApply;

  const DateRangePickerFooter({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.tokens,
    required this.onCancel,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final summaryText = DateRangeFormatter.formatFooterSummary(
      startDate,
      endDate,
    );

    final summaryWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.check_circle_outline_rounded,
          size: 16,
          color: tokens.successIcon,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            summaryText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.cancelText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final cancelButton = OutlinedButton(
      onPressed: onCancel,
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.cancelText,
        side: BorderSide(color: tokens.border),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      child: const Text('Cancelar'),
    );

    final applyButton = FilledButton.icon(
      onPressed: onApply,
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.check_rounded, size: 16),
      label: const Text('Aplicar filtro'),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460;
        if (isCompact) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summaryWidget,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: cancelButton),
                    const SizedBox(width: 8),
                    Expanded(child: applyButton),
                  ],
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Row(
            children: [
              Expanded(child: summaryWidget),
              const SizedBox(width: 12),
              cancelButton,
              const SizedBox(width: 8),
              applyButton,
            ],
          ),
        );
      },
    );
  }
}
