import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scratch-built polyline chart (CustomPainter): no charts package dependency.
final class SpendingScratchLineChart extends StatelessWidget {
  const SpendingScratchLineChart({
    super.key,
    required this.points,
    this.padding = const EdgeInsets.fromLTRB(10, 10, 10, 8),
    this.surfaceColor = Colors.white,
  });

  final List<double> points;
  final EdgeInsetsGeometry padding;

  /// Card-like backdrop behind plotting area.
  final Color surfaceColor;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.secondary;
    final fill = LinearGradient(
      colors: [
        accent.withOpacity(0.28),
        Colors.transparent,
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    return Padding(
      padding: padding,
      child: AspectRatio(
        aspectRatio: 16 / 7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceColor.withOpacity(.92),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 26),
            child: CustomPaint(
              painter: _LineChartPainter(
                series: points,
                lineColor: accent,
                axisColor: accent.withOpacity(0.32),
                fillGradient: fill,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.series,
    required this.lineColor,
    required this.axisColor,
    required this.fillGradient,
  });

  final List<double> series;
  final Color lineColor;
  final Color axisColor;
  final Gradient fillGradient;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty || size.shortestSide < 8) {
      return;
    }

    final maxY = math.max(series.reduce(math.max), 1e-9);
    final leftPad = 4.0;
    final drawableW = size.width - leftPad - 16;
    final drawableH = size.height;

    final grid = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke
      ..color = axisColor;
    final step = drawableH / 3;
    for (var i = 0; i <= 3; i++) {
      final y = step * i;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + drawableW, y), grid);
    }

    final path = Path();
    final pts = <Offset>[];

    final n = series.length;
    final dx = n <= 1 ? 0 : drawableW / (n - 1);
    for (var i = 0; i < n; i++) {
      final x = leftPad + dx * i;
      final yRaw = drawableH - (series[i] / maxY * drawableH);
      final pt = Offset(x, yRaw.clamp(6, drawableH - 8));
      pts.add(pt);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(leftPad + drawableW, drawableH)
      ..lineTo(leftPad, drawableH)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = fillGradient.createShader(
          Rect.fromLTWH(leftPad, 0, drawableW, drawableH),
        ),
    );

    canvas.drawPath(
      path,
      Paint()
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..color = lineColor,
    );

    for (final p in pts) {
      canvas.drawCircle(p, 3.8, Paint()..color = Colors.white);
      canvas.drawCircle(
        p,
        3.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = lineColor.withOpacity(.82)
          ..strokeWidth = 1.25,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.series != series || oldDelegate.lineColor != lineColor;
}
