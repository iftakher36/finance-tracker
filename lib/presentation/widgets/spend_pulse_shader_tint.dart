import 'dart:math' as math;
import 'dart:ui' show FragmentProgram, FragmentShader;

import 'package:flutter/material.dart';

final class SpendPulseShaderTint extends StatefulWidget {
  const SpendPulseShaderTint({super.key, required this.child});

  final Widget child;

  @override
  State<SpendPulseShaderTint> createState() => _SpendPulseShaderTintState();
}

final class _SpendPulseShaderTintState extends State<SpendPulseShaderTint> {
  final ValueNotifier<FragmentShader?> _shader = ValueNotifier<FragmentShader?>(null);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (WidgetsBinding.instance.runtimeType.toString() ==
        'AutomatedTestWidgetsFlutterBinding') {
      return;
    }
    try {
      final program = await FragmentProgram.fromAsset('shaders/spend_pulse.frag');
      if (!mounted) return;
      _shader.value?.dispose();
      _shader.value = program.fragmentShader();
    } catch (e, st) {
      if (!mounted) return;
      debugPrint('[SpendPulseShaderTint] FragmentProgram load failed: $e\n$st');
      _shader.value?.dispose();
      _shader.value = null;
    }
  }

  @override
  void dispose() {
    _shader.value?.dispose();
    _shader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<FragmentShader?>(
      valueListenable: _shader,
      builder: (_, shader, _) {
        if (shader == null) {
          return widget.child;
        }

        return CustomPaint(
          foregroundPainter: _SpendPulseRipplePainter(shader),
          child: widget.child,
        );
      },
    );
  }
}

final class _SpendPulseRipplePainter extends CustomPainter {
  _SpendPulseRipplePainter(this.shader);

  final FragmentShader shader;

  @override
  void paint(Canvas canvas, Size size) {
    final w = math.max(size.width, 1.0);
    final h = math.max(size.height, 1.0);
    final rect = Offset.zero & size;

    shader.setFloat(0, h);
    shader.setFloat(1, w);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.plus,
    );
  }

  @override
  bool shouldRepaint(covariant _SpendPulseRipplePainter oldDelegate) =>
      oldDelegate.shader != shader;
}
