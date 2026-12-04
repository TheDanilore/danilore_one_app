import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Tooltip estilo Linear/Stripe que muestra la combinación de atajo de teclado
/// exclusivamente al hacer hover en Desktop/Web, manteniendo limpio el tacto en móvil.
class HoverShortcutTooltip extends StatelessWidget {
  final String message;
  final String? shortcut;
  final Widget child;
  final bool enabled;
  final bool preferBelow;
  final Duration waitDuration;
  final double? verticalOffset;
  final bool fallbackToTooltip;

  const HoverShortcutTooltip({
    super.key,
    required this.message,
    required this.child,
    this.shortcut,
    this.enabled = true,
    this.preferBelow = true,
    this.waitDuration = const Duration(milliseconds: 350),
    this.verticalOffset,
    this.fallbackToTooltip = false,
  });

  bool get _supportsHoverShortcuts {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    final hasShortcut = shortcut != null && shortcut!.trim().isNotEmpty;
    final showShortcut = _supportsHoverShortcuts && hasShortcut;

    if (!showShortcut && !fallbackToTooltip) {
      return child;
    }

    final isDark = AppColors.isDark(context);
    final bgColor =
        isDark ? AppColors.darkSurfaceElevated : AppColors.primaryDark;
    final borderColor =
        isDark
            ? AppColors.darkBorderSubtle
            : AppColors.darkBorderSubtle.withValues(alpha: 0.35);
    final decoration = BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.18),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );

    if (!showShortcut) {
      return Tooltip(
        message: message,
        preferBelow: preferBelow,
        waitDuration: waitDuration,
        verticalOffset: verticalOffset,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: decoration,
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        child: child,
      );
    }

    final keyBgColor =
        isDark
            ? AppColors.darkBackground
            : Colors.white.withValues(alpha: 0.14);
    final keyBorderColor =
        isDark
            ? AppColors.darkBorderSubtle
            : Colors.white.withValues(alpha: 0.24);

    return Tooltip(
      preferBelow: preferBelow,
      waitDuration: waitDuration,
      verticalOffset: verticalOffset,
      showDuration: const Duration(milliseconds: 1800),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: decoration,
      richMessage: TextSpan(
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        children: [
          TextSpan(text: message),
          const WidgetSpan(child: SizedBox(width: 8)),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: keyBgColor,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: keyBorderColor),
              ),
              child: Text(
                shortcut!.trim(),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppColors.tabularFigures,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
      child: child,
    );
  }
}
