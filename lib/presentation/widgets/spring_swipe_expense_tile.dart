import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

final class SpringSwipeExpenseTile extends StatefulWidget {
  const SpringSwipeExpenseTile({
    super.key,
    required this.child,
    required this.onCommittedDelete,
    this.threshold = -86,
    this.dismissTravel = -240,
    this.onBurstAnchor,
  });

  final Widget child;

  final Future<void> Function() onCommittedDelete;

  final void Function(Offset anchorGlobal)? onBurstAnchor;

  /// Negative distance (left) that triggers delete intent.
  final double threshold;

  /// Extra travel used for the dismissal animation kick.
  final double dismissTravel;

  @override
  State<SpringSwipeExpenseTile> createState() => _SpringSwipeExpenseTileState();
}

final class _SpringSwipeExpenseTileState extends State<SpringSwipeExpenseTile> with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  final ValueNotifier<double> _dragX = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 520),
      vsync: this,
    );
  }

  Future<void> _animateTo(double destination) async {
    final ctrl = _ctrl;
    if (ctrl == null || !mounted) {
      return;
    }
    final tween = Tween<double>(begin: _dragX.value, end: destination);
    final animation = tween.animate(CurvedAnimation(parent: ctrl, curve: Curves.elasticOut));

    void listener() {
      if (!mounted) return;
      _dragX.value = animation.value.clamp(widget.dismissTravel - 260, 0).toDouble();
    }

    animation.addListener(listener);
    ctrl.value = 0;
    await ctrl.forward();

    animation.removeListener(listener);
    ctrl.stop();
    ctrl.reset();
  }

  @override
  void dispose() {
    _dragX.dispose();
    _ctrl?.dispose();
    _ctrl = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.9)),
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 26),
                  child: Icon(Icons.delete_forever_rounded, color: Colors.white.withOpacity(0.95)),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: _dragX,
            builder: (_, dx, _) {
              return Transform.translate(
                offset: Offset(dx, 0),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) {
                    _dragX.value = (_dragX.value + d.delta.dx).clamp(widget.dismissTravel, 0).toDouble();
                  },
                  onHorizontalDragEnd: (details) async {
                    final vx = details.primaryVelocity ?? 0;
                    final fast = vx < -600;
                    final crossed = (_dragX.value <= widget.threshold) ||
                        (fast && _dragX.value <= widget.threshold / 3);

                    if (!crossed) {
                      await _animateTo(0);
                      return;
                    }

                    final rend = context.findRenderObject();
                    Offset anchor = Offset.zero;
                    if (rend is RenderBox) {
                      anchor = rend.localToGlobal(
                        Offset(rend.size.width * 0.55, rend.size.height / 2),
                      );
                    }
                    widget.onBurstAnchor?.call(anchor);

                    await _animateTo(widget.dismissTravel);

                    await widget.onCommittedDelete();

                    if (!mounted) return;
                    _dragX.value = 0;
                  },
                  child: widget.child,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
