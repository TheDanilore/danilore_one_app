import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Banner preventivo cuando una cuenta de tipo `CAJA` no tiene turno abierto
/// o cuando se intenta transferir entre cuentas de monedas distintas.
class MovementShiftWarningBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const MovementShiftWarningBanner({
    super.key,
    required this.message,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    final accent =
        isError
            ? (dark ? AppColors.darkDangerText : AppColors.dangerDark)
            : (dark ? AppColors.darkWarningText : AppColors.warningDark);
    final baseColor = isError ? AppColors.danger : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: dark ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: baseColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.block_rounded : Icons.warning_amber_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
