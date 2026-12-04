import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Tokens visuales estáticos (`const`) para el selector de fechas.
///
/// Evita asignaciones repetidas de objetos de color/estilo en cada frame.
class DateRangePickerTokens {
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;
  final Color accent;
  final Color accentLight;
  final Color accentBg;
  final Color rangeBandBg;
  final Color rangeBandText;
  final Color iconBadgeBg;
  final Color durationBg;
  final Color navIcon;
  final Color navIconDisabled;
  final Color successIcon;
  final Color cancelText;
  final Color endInputFocusBorder;
  final Color dayShadowColor;
  final Color presetIdleText;

  const DateRangePickerTokens({
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.accent,
    required this.accentLight,
    required this.accentBg,
    required this.rangeBandBg,
    required this.rangeBandText,
    required this.iconBadgeBg,
    required this.durationBg,
    required this.navIcon,
    required this.navIconDisabled,
    required this.successIcon,
    required this.cancelText,
    required this.endInputFocusBorder,
    required this.dayShadowColor,
    required this.presetIdleText,
  });

  static const DateRangePickerTokens light = DateRangePickerTokens(
    surface: Colors.white,
    surfaceElevated: Color(0xFFF8FAFC),
    border: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
    textMuted: Color(0xFF475569),
    textDisabled: Color(0xFFCBD5E1),
    accent: Color(0xFF2563EB),
    accentLight: Color(0xFF2563EB),
    accentBg: Color(0xFFEFF6FF),
    rangeBandBg: Color(0xFFEEF2FF),
    rangeBandText: Color(0xFF1E40AF),
    iconBadgeBg: Color(0xFFEFF6FF),
    durationBg: Color(0xFFF1F5F9),
    navIcon: Color(0xFF334155),
    navIconDisabled: Color(0xFFCBD5E1),
    successIcon: Color(0xFF10B981),
    cancelText: Color(0xFF64748B),
    endInputFocusBorder: Color(0xFF93C5FD),
    dayShadowColor: Color(0x4D2563EB),
    presetIdleText: Color(0xFF334155),
  );

  static const DateRangePickerTokens dark = DateRangePickerTokens(
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkSurfaceElevated,
    border: AppColors.darkBorder,
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF94A3B8),
    textDisabled: Color(0xFF475569),
    accent: Color(0xFF2563EB),
    accentLight: Color(0xFF60A5FA),
    accentBg: Color(0x4D1E3A8A),
    rangeBandBg: Color(0x591E3A8A),
    rangeBandText: Color(0xFF93C5FD),
    iconBadgeBg: Color(0x4D1E3A8A),
    durationBg: AppColors.darkSurfaceElevated,
    navIcon: Color(0xFFE2E8F0),
    navIconDisabled: Color(0xFF475569),
    successIcon: Color(0xFF10B981),
    cancelText: Color(0xFFCBD5E1),
    endInputFocusBorder: Color(0xFF3B82F6),
    dayShadowColor: Color(0x4D2563EB),
    presetIdleText: Color(0xFFE2E8F0),
  );

  static DateRangePickerTokens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
