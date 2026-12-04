import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/hover_shortcut_tooltip.dart';

/// Cabecera de Página Ejecutiva Estilo Stripe / Linear / Apple HIG.
///
/// Se ubica en la parte superior de las pantallas administrativas (arriba de las métricas).
/// En Desktop / Tablet (>= 720dp):
/// - Título de sección en tipografía de alto impacto (26dp)
/// - Subtítulo descriptivo de contexto (14dp)
/// - Acciones principales a la derecha con botones simétricos de 44dp de altura
///
/// En Móvil (< 720dp):
/// - Oculta la cabecera por defecto para evitar duplicar el AppBar del Scaffold.
class AdminPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool isDesktop;
  final bool showOnMobile;
  final EdgeInsetsGeometry? padding;

  const AdminPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    required this.isDesktop,
    this.showOnMobile = true,
    this.padding,
    // Parámetro obsoleto mantenido temporalmente por retrocompatibilidad
    String? breadcrumb,
  });

  @override
  Widget build(BuildContext context) {
    if (!isDesktop && !showOnMobile) {
      return const SizedBox.shrink();
    }

    final effectivePadding =
        padding ??
        EdgeInsets.fromLTRB(
          isDesktop ? 24 : 16,
          isDesktop ? 18 : 12,
          isDesktop ? 24 : 16,
          isDesktop ? 12 : 8,
        );

    return Padding(
      padding: effectivePadding,
      child:
          isDesktop
              ? _buildDesktopHeader(context)
              : _buildMobileHeader(context),
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Columna Izquierda: Título + Subtítulo
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.txtPrimary(context),
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.txtSecondary(context),
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),

        // Columna Derecha: Acciones ampliadas y simétricas
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(width: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                actions![i],
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildMobileHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.txtPrimary(context),
            letterSpacing: -0.4,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.txtSecondary(context),
              fontWeight: FontWeight.w400,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

/// Botones de acción ejecutivos con ergonomía de 44dp y micro-hover reactivo para [AdminPageHeader].
class AdminHeaderButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;
  final Color? iconColor;
  final String? tooltip;
  final String? shortcutHint;

  const AdminHeaderButton.outlined({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.iconColor,
    this.tooltip,
    this.shortcutHint,
  }) : isPrimary = false;

  const AdminHeaderButton.primary({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.iconColor,
    this.tooltip,
    this.shortcutHint,
  }) : isPrimary = true;

  @override
  State<AdminHeaderButton> createState() => _AdminHeaderButtonState();
}

class _AdminHeaderButtonState extends State<AdminHeaderButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final Widget button;

    if (widget.isPrimary) {
      final primaryBg = AppColors.brandPrimary(context);
      button = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: primaryBg.withValues(alpha: _isHovered ? 0.34 : 0.22),
                blurRadius: _isHovered ? 12 : 8,
                offset: Offset(0, _isHovered ? 4 : 2),
              ),
            ],
          ),
          child: FilledButton.icon(
            onPressed: widget.onPressed,
            icon: Icon(widget.icon, size: 19, color: Colors.white),
            label: Text(
              widget.label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                letterSpacing: -0.2,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor:
                  _isHovered
                      ? Color.alphaBlend(
                        Colors.white.withValues(alpha: 0.08),
                        primaryBg,
                      )
                      : primaryBg,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    } else {
      final borderColor =
          _isHovered
              ? AppColors.brandPrimary(context).withValues(alpha: 0.4)
              : AppColors.controlBorder(context);
      button = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow:
                isDark
                    ? null
                    : [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(
                          alpha: _isHovered ? 0.05 : 0.02,
                        ),
                        blurRadius: _isHovered ? 8 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
          ),
          child: OutlinedButton.icon(
            onPressed: widget.onPressed,
            icon: Icon(
              widget.icon,
              size: 18,
              color: widget.iconColor ?? AppColors.controlIcon(context),
            ),
            label: Text(
              widget.label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                color: AppColors.txtPrimary(context),
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor:
                  _isHovered
                      ? AppColors.surfHover(context)
                      : AppColors.surf(context),
              side: BorderSide(color: borderColor, width: 1.1),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    }

    final tooltipText = widget.tooltip ?? widget.label;
    if (widget.tooltip != null || widget.shortcutHint != null) {
      return HoverShortcutTooltip(
        message: tooltipText,
        shortcut: widget.shortcutHint,
        fallbackToTooltip: true,
        child: button,
      );
    }
    return button;
  }
}
