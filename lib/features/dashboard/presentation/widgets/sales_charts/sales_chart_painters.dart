import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:danilore_one_app/features/dashboard/domain/entities/sales_overview.dart';

const Color kSalesRevenueColor = Color(0xFF2563EB);
const Color kSalesProfitColor = Color(0xFF10B981);

const List<String> kMonthsShort = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String formatCompactMetric(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 10000) return '${(v / 1000).toStringAsFixed(0)}k';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
  return v.toStringAsFixed(0);
}

String formatDayMonth(DateTime d) => '${d.day} ${kMonthsShort[d.month - 1]}';

/// Painter de curva suave (Bezier) para ingresos y ganancias en el Dashboard.
class SalesTrendPainter extends CustomPainter {
  static const double left = 46;
  static const double right = 10;
  static const double top = 8;
  static const double bottom = 26;

  final List<SalesTrendPoint> points;
  final SalesBucket bucket;
  final bool showRevenue;
  final bool showProfit;
  final int? hovered;
  final double maxY;
  final Color gridColor;
  final Color labelColor;
  final Color surface;
  final bool isDark;

  const SalesTrendPainter({
    required this.points,
    required this.bucket,
    required this.showRevenue,
    required this.showProfit,
    required this.hovered,
    required this.maxY,
    required this.gridColor,
    required this.labelColor,
    required this.surface,
    required this.isDark,
  });

  double _niceMax(double v) {
    if (v <= 0) return 4;
    final exp = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    final f = v / exp;
    final double nf =
        f <= 1
            ? 1.0
            : (f <= 2 ? 2.0 : (f <= 2.5 ? 2.5 : (f <= 5 ? 5.0 : 10.0)));
    return nf * exp;
  }

  void _text(
    Canvas canvas,
    String s,
    Offset at, {
    TextAlign align = TextAlign.left,
    double maxWidth = 80,
    FontWeight w = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontSize: 11, color: labelColor, fontWeight: w),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: maxWidth);
    final dx =
        align == TextAlign.right
            ? at.dx - tp.width
            : (align == TextAlign.center ? at.dx - tp.width / 2 : at.dx);
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  String _xLabel(SalesTrendPoint p) {
    switch (bucket) {
      case SalesBucket.day:
      case SalesBucket.week:
        return formatDayMonth(p.date);
      case SalesBucket.month:
        return '${kMonthsShort[p.date.month - 1]} ${p.date.year % 100}';
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final niceMax = _niceMax(maxY * 1.05);
    final n = points.length;

    double xAt(int i) =>
        n == 1 ? plot.center.dx : plot.left + plot.width * i / (n - 1);
    double yAt(double v) =>
        plot.bottom - plot.height * (v / niceMax).clamp(0.0, 1.0);

    final grid =
        Paint()
          ..color = gridColor
          ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = plot.bottom - plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(
        canvas,
        formatCompactMetric(niceMax * i / 4),
        Offset(plot.left - 8, y),
        align: TextAlign.right,
        maxWidth: left - 10,
      );
    }

    final maxLabels = plot.width > 520 ? 7 : 4;
    final labelCount = math.min(n, maxLabels);
    final shown = <int>{};
    if (labelCount == 1) {
      shown.add(0);
    } else {
      for (var k = 0; k < labelCount; k++) {
        shown.add((k * (n - 1) / (labelCount - 1)).round());
      }
    }
    for (final i in shown) {
      var x = xAt(i);
      x = x.clamp(plot.left + 18, plot.right - 18).toDouble();
      _text(
        canvas,
        _xLabel(points[i]),
        Offset(x, size.height - 8),
        align: TextAlign.center,
        maxWidth: 60,
      );
    }

    if (hovered != null) {
      final x = xAt(hovered!);
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = labelColor.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
    }

    void drawSeries(
      double Function(SalesTrendPoint) v,
      Color color,
      bool fill,
    ) {
      final coords = [
        for (var i = 0; i < n; i++) Offset(xAt(i), yAt(v(points[i]))),
      ];

      if (n >= 2) {
        final line = Path()..moveTo(coords.first.dx, coords.first.dy);
        for (var i = 0; i < n - 1; i++) {
          final a = coords[i];
          final b = coords[i + 1];
          final mid = (b.dx - a.dx) / 2;
          line.cubicTo(a.dx + mid, a.dy, b.dx - mid, b.dy, b.dx, b.dy);
        }
        if (fill) {
          final area =
              Path.from(line)
                ..lineTo(coords.last.dx, plot.bottom)
                ..lineTo(coords.first.dx, plot.bottom)
                ..close();
          canvas.drawPath(
            area,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: isDark ? 0.28 : 0.18),
                  color.withValues(alpha: 0.0),
                ],
              ).createShader(plot),
          );
        }
        canvas.drawPath(
          line,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      for (var i = 0; i < n; i++) {
        final isHover = hovered == i;
        final hasSales = points[i].orders > 0;
        final draw = isHover || (n <= 14) || (hasSales && n <= 45);
        if (!draw) continue;
        final r = isHover ? 5.5 : 3.6;
        canvas.drawCircle(coords[i], r, Paint()..color = surface);
        canvas.drawCircle(
          coords[i],
          r,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    if (showRevenue) {
      drawSeries((p) => p.revenue, kSalesRevenueColor, true);
    }
    if (showProfit) {
      drawSeries((p) => p.profit, kSalesProfitColor, !showRevenue);
    }
  }

  @override
  bool shouldRepaint(covariant SalesTrendPainter old) =>
      old.points != points ||
      old.showRevenue != showRevenue ||
      old.showProfit != showProfit ||
      old.hovered != hovered ||
      old.maxY != maxY ||
      old.isDark != isDark;
}
