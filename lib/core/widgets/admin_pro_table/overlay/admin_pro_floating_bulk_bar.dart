import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Acción personalizada para la barra flotante de selección.
class AdminBulkBarActionItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;
  final Color? color;

  const AdminBulkBarActionItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
    this.color,
  });
}

class _BarInsets {
  final double left;
  final double right;
  const _BarInsets(this.left, this.right);

  bool closeTo(_BarInsets o) =>
      (left - o.left).abs() < 0.5 && (right - o.right).abs() < 0.5;
}

/// Barra flotante ejecutiva de acciones en lote y exportación (Overlay).
///
/// Optimizada sin ticker continuo de vsync: reacciona únicamente ante cambios
/// de visibilidad, tamaño de pantalla y acciones del usuario.
class AdminProFloatingBulkBar extends StatefulWidget {
  final bool visible;
  final int count;
  final int pageCount;
  final GlobalKey anchorKey;
  final List<AdminBulkBarActionItem> actions;
  final VoidCallback onClear;
  final VoidCallback? onSelectPage;
  final VoidCallback? onExportExcel;
  final VoidCallback? onExportPdf;

  /// `'excel'`, `'pdf'` o `null` cuando no hay exportación activa.
  final String? exportingFormat;

  const AdminProFloatingBulkBar({
    super.key,
    required this.visible,
    required this.count,
    required this.pageCount,
    required this.anchorKey,
    required this.actions,
    required this.onClear,
    this.onSelectPage,
    this.onExportExcel,
    this.onExportPdf,
    this.exportingFormat,
  });

  @override
  State<AdminProFloatingBulkBar> createState() =>
      _AdminProFloatingBulkBarState();
}

class _AdminProFloatingBulkBarState extends State<AdminProFloatingBulkBar>
    with WidgetsBindingObserver {
  _BarInsets? _insets;
  int _shownCount = 0;

  @override
  void initState() {
    super.initState();
    _shownCount = widget.count;
    WidgetsBinding.instance.addObserver(this);
    if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateMeasure());
    }
  }

  @override
  void didChangeMetrics() {
    if (widget.visible && mounted) {
      _updateMeasure();
    }
  }

  @override
  void didUpdateWidget(covariant AdminProFloatingBulkBar old) {
    super.didUpdateWidget(old);
    if (widget.count > 0) _shownCount = widget.count;
    if (widget.visible && (!old.visible || old.count != widget.count)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _updateMeasure();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _updateMeasure() {
    final m = _measure();
    if (m != null && (_insets == null || !m.closeTo(_insets!))) {
      setState(() => _insets = m);
    }
  }

  /// Distancia (en coordenadas del Overlay) entre los bordes de la tabla y los del Overlay.
  _BarInsets? _measure() {
    final anchor = widget.anchorKey.currentContext?.findRenderObject();
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
    if (anchor is! RenderBox ||
        overlay is! RenderBox ||
        !anchor.attached ||
        !overlay.attached ||
        !anchor.hasSize ||
        !overlay.hasSize) {
      return null;
    }
    final topLeft = anchor.localToGlobal(Offset.zero, ancestor: overlay);
    final left = topLeft.dx.clamp(0.0, overlay.size.width);
    final right = (overlay.size.width - (topLeft.dx + anchor.size.width)).clamp(
      0.0,
      overlay.size.width,
    );
    return _BarInsets(left, right);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.count > 0) _shownCount = widget.count;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final insets = _insets ?? _measure() ?? const _BarInsets(0, 0);
    final available = (screenWidth - insets.left - insets.right).clamp(
      280.0,
      screenWidth,
    );
    final compact = available < 720;
    final bottom = 22.0 + MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: insets.left,
        right: insets.right,
        bottom: bottom,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: IgnorePointer(
          ignoring: !widget.visible,
          child: AnimatedSlide(
            duration: Duration(milliseconds: widget.visible ? 260 : 170),
            curve: widget.visible ? Curves.easeOutCubic : Curves.easeInCubic,
            offset: widget.visible ? Offset.zero : const Offset(0, 0.75),
            child: AnimatedOpacity(
              duration: Duration(milliseconds: widget.visible ? 200 : 140),
              curve: Curves.easeOut,
              opacity: widget.visible ? 1 : 0,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (available - 24).clamp(260.0, screenWidth),
                ),
                child: _buildBar(context, compact),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBar(BuildContext context, bool compact) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A);
    final border = isDark ? const Color(0xFF475569) : const Color(0xFF334155);
    const dividerColor = Color(0xFF334155);
    final hasExport =
        widget.onExportExcel != null || widget.onExportPdf != null;
    final isBusy = widget.exportingFormat != null;

    return Material(
      type: MaterialType.transparency,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 7 : 8,
        ),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1.15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _countPill(compact),
              if (widget.onSelectPage != null) ...[
                const SizedBox(width: 6),
                TextButton(
                  onPressed: widget.onSelectPage,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF93C5FD),
                    backgroundColor: const Color(
                      0xFF3B82F6,
                    ).withValues(alpha: 0.12),
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 8 : 10,
                      vertical: 5,
                    ),
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                    textStyle: TextStyle(
                      fontSize: compact ? 11.5 : 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(
                    compact
                        ? 'Todos (${widget.pageCount})'
                        : 'Seleccionar todos (${widget.pageCount})',
                  ),
                ),
              ],
              if (widget.actions.isNotEmpty) ...[
                _barDivider(dividerColor),
                for (int i = 0; i < widget.actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _actionButton(widget.actions[i], compact),
                ],
              ],
              if (hasExport) ...[
                _barDivider(dividerColor),
                if (widget.onExportExcel != null)
                  _exportButton(
                    label: compact ? 'XLS' : 'Excel',
                    tooltip: 'Exportar seleccionados a Excel (.xlsx)',
                    icon: Icons.table_view_rounded,
                    accent: const Color(0xFF10B981),
                    isLoading: widget.exportingFormat == 'excel',
                    disabled: isBusy,
                    compact: compact,
                    onTap: widget.onExportExcel!,
                  ),
                if (widget.onExportExcel != null && widget.onExportPdf != null)
                  const SizedBox(width: 5),
                if (widget.onExportPdf != null)
                  _exportButton(
                    label: 'PDF',
                    tooltip: 'Exportar seleccionados a PDF (.pdf)',
                    icon: Icons.picture_as_pdf_rounded,
                    accent: const Color(0xFFF87171),
                    isLoading: widget.exportingFormat == 'pdf',
                    disabled: isBusy,
                    compact: compact,
                    onTap: widget.onExportPdf!,
                  ),
              ],
              _barDivider(dividerColor),
              Tooltip(
                message: 'Deseleccionar todo (Esc)',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  hoverColor: Colors.white.withValues(alpha: 0.12),
                  onTap: widget.onClear,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 7 : 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: Color(0xFFCBD5E1),
                        ),
                        if (!compact) ...[
                          const SizedBox(width: 4),
                          const Text(
                            'Limpiar',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFCBD5E1),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barDivider(Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: 22,
        child: VerticalDivider(color: color, width: 1, thickness: 1.1),
      ),
    );
  }

  Widget _countPill(bool compact) {
    final suffix =
        compact
            ? 'sel.'
            : (_shownCount == 1 ? 'seleccionado' : 'seleccionados');
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: 5.5,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.6),
          width: 1.1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 15,
            color: Color(0xFF60A5FA),
          ),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            transitionBuilder:
                (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
            child: Text(
              '$_shownCount',
              key: ValueKey(_shownCount),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            suffix,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.15,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(AdminBulkBarActionItem a, bool compact) {
    final color =
        a.isDestructive ? const Color(0xFFFCA5A5) : (a.color ?? Colors.white);

    final button = InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: a.onTap,
      hoverColor: Colors.white.withValues(alpha: 0.1),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: 6.5,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(a.icon, size: 15, color: color),
            const SizedBox(width: 5.5),
            Text(
              a.label,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );

    return Tooltip(message: a.label, child: button);
  }

  Widget _exportButton({
    required String label,
    required String tooltip,
    required IconData icon,
    required Color accent,
    required bool isLoading,
    required bool disabled,
    required bool compact,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: disabled ? null : onTap,
        hoverColor: accent.withValues(alpha: 0.2),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 11,
            vertical: 6.5,
          ),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accent,
                  ),
                )
              else
                Icon(icon, size: 15, color: accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 11.5 : 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(
                    alpha: disabled && !isLoading ? 0.55 : 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
