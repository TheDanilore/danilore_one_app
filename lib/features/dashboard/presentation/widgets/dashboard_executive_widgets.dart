import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Componente ligero para mostrar cifras de métricas con transición sutil.
/// Memoiza `NumberFormat` para evitar asignaciones en cada frame de animación.
class AnimatedCounterText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const AnimatedCounterText({
    super.key,
    required this.text,
    required this.style,
  });

  static final NumberFormat _intFmt = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _decFmt = NumberFormat('#,##0.00', 'en_US');

  @override
  Widget build(BuildContext context) {
    final match = RegExp(
      r'^(.*?)([\d,]+(?:\.\d+)?)(.*)$',
    ).firstMatch(text.trim());
    if (match == null) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final prefix = match.group(1) ?? '';
    final rawNumber = (match.group(2) ?? '0').replaceAll(',', '');
    final suffix = match.group(3) ?? '';
    final targetValue = double.tryParse(rawNumber) ?? 0.0;
    final hasDecimals = match.group(2)!.contains('.');

    // Si es 0, renderizado estático inmediato sin crear Ticker.
    if (targetValue == 0.0) {
      return Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween<double>(begin: 0.0, end: targetValue),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        final formattedNumber =
            hasDecimals ? _decFmt.format(val) : _intFmt.format(val.round());

        return Text(
          '$prefix$formattedNumber$suffix',
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// Tarjeta KPI estándar del Dashboard optimizada (sin animaciones infinitas a 60fps).
class DashboardKpiStripCard extends StatefulWidget {
  final String title;
  final String value;
  final String deltaText;
  final bool isPositiveDelta;
  final bool isNeutralDelta;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  const DashboardKpiStripCard({
    super.key,
    required this.title,
    required this.value,
    required this.deltaText,
    this.isPositiveDelta = true,
    this.isNeutralDelta = false,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  @override
  State<DashboardKpiStripCard> createState() => _DashboardKpiStripCardState();
}

class _DashboardKpiStripCardState extends State<DashboardKpiStripCard> {
  final ValueNotifier<bool> _hoveredNotifier = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _hoveredNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color badgeBg;
    final Color badgeFg;
    final IconData badgeIcon;

    if (widget.isNeutralDelta) {
      badgeBg =
          isDark
              ? const Color(0xFF334155).withValues(alpha: 0.6)
              : const Color(0xFFF1F5F9);
      badgeFg = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);
      badgeIcon = Icons.remove_rounded;
    } else if (widget.isPositiveDelta) {
      badgeBg =
          isDark
              ? const Color(0xFF064E3B).withValues(alpha: 0.6)
              : const Color(0xFFDCFCE7);
      badgeFg = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
      badgeIcon = Icons.arrow_drop_up_rounded;
    } else {
      badgeBg =
          isDark
              ? const Color(0xFF881337).withValues(alpha: 0.6)
              : const Color(0xFFFFE4E6);
      badgeFg = isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
      badgeIcon = Icons.arrow_drop_down_rounded;
    }

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color:
                      isDark
                          ? AppColors.darkTextSecondary
                          : const Color(0xFF64748B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(
                  alpha: isDark ? 0.25 : 0.14,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, size: 18, color: widget.accentColor),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedCounterText(
          text: widget.value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A),
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    badgeIcon,
                    size: widget.isNeutralDelta ? 12 : 15,
                    color: badgeFg,
                  ),
                  if (widget.isNeutralDelta) const SizedBox(width: 2),
                  Text(
                    widget.deltaText,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color:
                        isDark
                            ? AppColors.darkTextSecondary
                            : const Color(0xFF94A3B8),
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => _hoveredNotifier.value = true,
        onExit: (_) => _hoveredNotifier.value = false,
        cursor:
            widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: widget.onTap,
          child: ValueListenableBuilder<bool>(
            valueListenable: _hoveredNotifier,
            builder: (context, isHovered, child) {
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color:
                        isHovered
                            ? widget.accentColor.withValues(alpha: 0.6)
                            : (isDark
                                ? AppColors.darkBorder
                                : const Color(0xFFE2E8F0)),
                    width: isHovered ? 1.5 : 1.2,
                  ),
                  boxShadow:
                      isDark
                          ? null
                          : [
                            BoxShadow(
                              color:
                                  isHovered
                                      ? widget.accentColor.withValues(
                                        alpha: 0.14,
                                      )
                                      : Colors.black.withValues(alpha: 0.03),
                              blurRadius: isHovered ? 14 : 8,
                              offset: Offset(0, isHovered ? 5 : 3),
                            ),
                          ],
                ),
                child: child,
              );
            },
            child: cardContent,
          ),
        ),
      ),
    );
  }
}

/// Menú de opciones contextuales para widgets del Dashboard
class DashboardCardOptionsMenu extends StatelessWidget {
  final String title;
  final VoidCallback onHide;

  const DashboardCardOptionsMenu({
    super.key,
    required this.title,
    required this.onHide,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<String>(
      tooltip: 'Opciones de $title',
      icon: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color:
              isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8FAFC),
          shape: BoxShape.circle,
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0),
          ),
        ),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 16,
          color: isDark ? AppColors.darkTextSecondary : const Color(0xFF64748B),
        ),
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 150),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      onSelected: (val) {
        if (val == 'hide') onHide();
      },
      itemBuilder:
          (ctx) => const [
            PopupMenuItem(
              value: 'hide',
              height: 38,
              child: Row(
                children: [
                  Icon(
                    Icons.visibility_off_outlined,
                    size: 16,
                    color: Color(0xFFE11D48),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Ocultar widget',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE11D48),
                    ),
                  ),
                ],
              ),
            ),
          ],
    );
  }
}
