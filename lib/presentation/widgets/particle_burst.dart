import 'dart:math' as math;

import 'package:flutter/material.dart';

typedef BurstFinished = VoidCallback;

final class ParticleBurstSpark extends StatefulWidget {
  const ParticleBurstSpark({
    super.key,
    required this.anchor,
    required this.onFinished,
  });

  final Offset anchor;

  final BurstFinished onFinished;

  @override
  State<ParticleBurstSpark> createState() => _ParticleBurstSparkState();
}

final class _ParticleBurstSparkState extends State<ParticleBurstSpark> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    duration: const Duration(milliseconds: 540),
    vsync: this,
  );

  final math.Random _rnd = math.Random();

  late final List<_BurstSpec> specs = List.generate(
    24,
    (i) => _BurstSpec(
      angle: math.pi / 120 * i + _rnd.nextDouble(),
      radius: 80 + _rnd.nextDouble() * 180,
      size: 2.4 + _rnd.nextDouble() * 5,
      hueSpin: _rnd.nextDouble(),
    ),
  );

  late final Animation<double> _anim =
      CurvedAnimation(parent: _ctrl, curve: Curves.fastOutSlowIn);

  @override
  void initState() {
    super.initState();
    _ctrl
      ..addStatusListener(_status)
      ..forward();
  }

  void _status(AnimationStatus s) {
    if (s == AnimationStatus.completed) {
      Future.microtask(widget.onFinished);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, __) {
          return CustomPaint(
            painter: _SparkPainter(progress: _anim.value, specs: specs, anchor: widget.anchor),
            child: SizedBox.expand(),
          );
        },
      ),
    );
  }
}

final class _BurstSpec {
  _BurstSpec({required this.angle, required this.radius, required this.size, required this.hueSpin});

  final double angle;
  final double radius;
  final double size;
  final double hueSpin;
}

final class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.progress, required this.specs, required this.anchor});

  final double progress;

  final List<_BurstSpec> specs;

  final Offset anchor;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.decelerate.transform(progress.clamp(0, 1).toDouble());
    final paintCache = Paint()..blendMode = BlendMode.plus;
    final center = Offset(anchor.dx, anchor.dy.clamp(-40, size.height + 240));

    for (final spec in specs) {
      final travel = eased * spec.radius;
      final x = math.cos(spec.angle + spec.hueSpin * eased) * travel;
      final y = math.sin(spec.angle + spec.hueSpin * eased) * travel;
      final opacity = ((1 - eased) * 0.94).clamp(0, 1).toDouble();
      paintCache
        .color = HSVColor.fromAHSV(opacity, ((spec.angle * 57).toDouble()).clamp(30, 300), .78, .99).toColor();
      canvas.drawCircle(center + Offset(x, y), spec.size + eased * .6, paintCache);
      canvas.drawCircle(center + Offset(x * .45, -y), spec.size / 3, Paint()..color = Colors.white.withOpacity(opacity));
    }

    canvas.drawCircle(
      center + Offset(18, -34),
      eased * 9,
      Paint()..color = Colors.white.withOpacity(.72 * (1 - eased)),
    );
    canvas.drawCircle(
      center + Offset(-14, -20),
      eased * 6,
      Paint()..color = Colors.yellowAccent.withOpacity(.55 * (1 - eased)),
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.anchor != anchor ||
      oldDelegate.specs != specs;
}
