import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';

/// Botón iconográfico unificado para la barra superior (Móvil, Tablet y Desktop).
///
/// - Tamaño adaptativo: 44×44pt en móvil/tablet (< 1024px) según Apple HIG,
///   y 38×38pt en desktop/web (>= 1024px) para densidad Pro.
/// - Microinteracciones orgánicas: hover 120ms, scale press 110ms y háptica.
class TopBarIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final String? shortcut;
  final double? size;
  final double iconSize;
  final Color? iconColor;
  final bool filled;
  final Widget? badge;

  const TopBarIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.shortcut,
    this.size,
    this.iconSize = 18.5,
    this.iconColor,
    this.filled = false,
    this.badge,
  });

  @override
  State<TopBarIconButton> createState() => _TopBarIconButtonState();
}

class _TopBarIconButtonState extends State<TopBarIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isWideDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final resolvedSize = widget.size ?? (isWideDesktop ? 38.0 : 44.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(isWideDesktop ? 10 : 12);

    final bgColor =
        _hovered
            ? AppColors.topBarControlHover(context)
            : (widget.filled
                ? AppColors.topBarControlBg(context)
                : Colors.transparent);
    final borderColor =
        _hovered
            ? AppColors.brdSubtle(context)
            : AppColors.topBarControlBorder(context);
    final fgColor =
        widget.iconColor ??
        (_hovered
            ? AppColors.txtPrimary(context)
            : AppColors.txtSecondary(context));

    Widget button = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          AppFeedbackService.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration:
              disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration:
                disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            width: resolvedSize,
            height: resolvedSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Icon(widget.icon, size: widget.iconSize, color: fgColor),
          ),
        ),
      ),
    );

    if (widget.badge != null) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(top: -4, right: -4, child: widget.badge!),
        ],
      );
    }

    if (widget.tooltip != null) {
      return HoverShortcutTooltip(
        message: widget.tooltip!,
        shortcut: widget.shortcut,
        fallbackToTooltip: true,
        child: button,
      );
    }

    return button;
  }
}
