import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_picker_tokens.dart';
import 'package:danilore_one_app/core/widgets/date_range_picker/date_range_presets.dart';

/// Columna derecha (Desktop) con atajos rápidos, tarjetas de período activo y duración.
class DateRangePresetsPanel extends StatelessWidget {
  final List<DateRangePreset> presets;
  final DateTime startDate;
  final DateTime? endDate;
  final int daysCount;
  final DateRangePickerTokens tokens;
  final ValueChanged<DateRangePreset> onPresetSelected;

  const DateRangePresetsPanel({
    super.key,
    required this.presets,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.tokens,
    required this.onPresetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Atajos rápidos',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 10),
        DateRangePresetsChips(
          presets: presets,
          startDate: startDate,
          endDate: endDate,
          tokens: tokens,
          onPresetSelected: onPresetSelected,
        ),
        const SizedBox(height: 20),
        Text(
          'Período activo',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 10),
        DateRangeInputCards(
          startDate: startDate,
          endDate: endDate,
          tokens: tokens,
        ),
        const SizedBox(height: 14),
        DateRangeDurationChip(daysCount: daysCount, tokens: tokens),
      ],
    );
  }
}

/// Chips interactivos de atajos precalculados.
class DateRangePresetsChips extends StatelessWidget {
  final List<DateRangePreset> presets;
  final DateTime startDate;
  final DateTime? endDate;
  final DateRangePickerTokens tokens;
  final ValueChanged<DateRangePreset> onPresetSelected;

  const DateRangePresetsChips({
    super.key,
    required this.presets,
    required this.startDate,
    required this.endDate,
    required this.tokens,
    required this.onPresetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children:
          presets.map((preset) {
            final isSelected =
                endDate != null &&
                DateRangeUtils.isSameDay(startDate, preset.start) &&
                DateRangeUtils.isSameDay(endDate!, preset.end);

            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onPresetSelected(preset),
                borderRadius: BorderRadius.circular(8),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? tokens.accent : tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected ? tokens.accent : tokens.border,
                    ),
                  ),
                  child: Text(
                    preset.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : tokens.presetIdleText,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
    );
  }
}

/// Tarjetas de fecha "Desde" / "Hasta" formateadas sin asignar `DateFormat`.
class DateRangeInputCards extends StatelessWidget {
  final DateTime startDate;
  final DateTime? endDate;
  final DateRangePickerTokens tokens;

  const DateRangeInputCards({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    final startStr = DateRangeFormatter.formatNumericDdMmYyyy(startDate);
    final endStr =
        endDate != null
            ? DateRangeFormatter.formatNumericDdMmYyyy(endDate!)
            : 'Selecciona fin...';

    return Row(
      children: [
        Expanded(
          child: _DateCard(
            icon: Icons.calendar_today_outlined,
            label: 'Desde',
            value: startStr,
            valueColor: tokens.textPrimary,
            borderColor: tokens.border,
            tokens: tokens,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _DateCard(
            icon: Icons.event_available_rounded,
            label: 'Hasta',
            value: endStr,
            valueColor:
                endDate == null ? tokens.accentLight : tokens.textPrimary,
            borderColor:
                endDate == null ? tokens.endInputFocusBorder : tokens.border,
            tokens: tokens,
          ),
        ),
      ],
    );
  }
}

class _DateCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;
  final Color borderColor;
  final DateRangePickerTokens tokens;

  const _DateCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.borderColor,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: tokens.textSecondary),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge con la duración total en días calendario (aritmética UTC).
class DateRangeDurationChip extends StatelessWidget {
  final int daysCount;
  final DateRangePickerTokens tokens;

  const DateRangeDurationChip({
    super.key,
    required this.daysCount,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.durationBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(Icons.timelapse_rounded, size: 16, color: tokens.accentLight),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Duración: $daysCount ${daysCount == 1 ? "día" : "días"} seleccionados',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.cancelText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
