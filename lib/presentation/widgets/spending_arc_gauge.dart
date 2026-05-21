import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Half-arc gauge (CustomPainter) used for weekly budget pacing.
final class SpendingArcGauge extends StatelessWidget {
  const SpendingArcGauge({
    super.key,
    required this.valueClamped,
    this.secondaryLabel,
  });

  /// 0.0 … 1.2 — anything above visually pins at rim.
  final double valueClamped;

  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    final v = valueClamped.clamp(0.0, 1.08).toDouble();
    final labelStyle = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);

    return SizedBox(
      height: 180,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: const Size(double.infinity, 180),
            painter: _ArcMeterPainter(progress: v, color: palette.primary),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Text(
              secondaryLabel ??
                  '${math.min(math.max((v * 100).round(), 0), 999)}% of weekly budget',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 46,
            child: Text(
              'Spend gauge',
              textAlign: TextAlign.center,
              style: labelStyle,
            ),
          ),
        ],
      ),
    );
  }
}

final class _ArcMeterPainter extends CustomPainter {
  _ArcMeterPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = Offset(rect.center.dx, rect.bottom - 22);
    final radius = math.min(size.width / 2, size.height - 36);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(0.12);

    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(math.min(progress + .25, 1));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      track,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi * progress,
      false,
      fill,
    );

    final knobAngle = math.pi + math.pi * progress;
    final knob = Offset(
      center.dx + radius * math.cos(knobAngle),
      center.dy + radius * math.sin(knobAngle),
    );
    canvas.drawCircle(knob, 9, Paint()..color = Colors.white);
    canvas.drawCircle(
      knob,
      9,
      Paint()
        ..color = color.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcMeterPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
