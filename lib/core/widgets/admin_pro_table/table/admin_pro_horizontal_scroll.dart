import 'package:flutter/material.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';

/// Contenedor de tabla con scroll horizontal, scrollbar visible e indicador sutil de desbordamiento lateral.
class HorizontalScrollableTable extends StatefulWidget {
  final double minTableWidth;
  final Widget header;
  final Widget rows;
  final bool expandRows;

  const HorizontalScrollableTable({
    super.key,
    required this.minTableWidth,
    required this.header,
    required this.rows,
    this.expandRows = false,
  });

  @override
  State<HorizontalScrollableTable> createState() =>
      _HorizontalScrollableTableState();
}

class _HorizontalScrollableTableState extends State<HorizontalScrollableTable> {
  final _scrollController = ScrollController();
  bool _canScrollRight = false;
  double? _lastViewportWidth;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateScrollIndicator);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateScrollIndicator(),
    );
  }

  @override
  void didUpdateWidget(covariant HorizontalScrollableTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minTableWidth != widget.minTableWidth) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _updateScrollIndicator(),
      );
    }
  }

  void _updateScrollIndicator() {
    if (!mounted || !_scrollController.hasClients) return;
    final canScroll =
        _scrollController.position.maxScrollExtent > 0 &&
        _scrollController.offset <
            _scrollController.position.maxScrollExtent - 2;
    if (canScroll != _canScrollRight) {
      setState(() => _canScrollRight = canScroll);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollIndicator);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceFade = isDark ? AppColors.darkSurface : AppColors.surface;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth.isFinite &&
            _lastViewportWidth != constraints.maxWidth) {
          _lastViewportWidth = constraints.maxWidth;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _updateScrollIndicator(),
          );
        }

        final tableWidth =
            constraints.maxWidth.isFinite &&
                    constraints.maxWidth > widget.minTableWidth
                ? constraints.maxWidth
                : widget.minTableWidth;

        return Stack(
          children: [
            Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              trackVisibility: true,
              thickness: 5,
              radius: const Radius.circular(4),
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: SizedBox(
                  width: tableWidth,
                  height:
                      widget.expandRows && constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : null,
                  child: Column(
                    mainAxisSize:
                        widget.expandRows ? MainAxisSize.max : MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      widget.header,
                      if (widget.expandRows)
                        Expanded(child: widget.rows)
                      else
                        widget.rows,
                    ],
                  ),
                ),
              ),
            ),
            // Degradado sutil del mismo color de superficie (evita interpolación a negro de Colors.transparent en Web/CanvasKit)
            if (_canScrollRight)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 20,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          surfaceFade.withValues(alpha: 0.0),
                          surfaceFade.withValues(alpha: 0.90),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
