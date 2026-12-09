import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

/// A card that flips in 3D (around the vertical axis) from [front] to
/// [back] when [flipped] becomes true.
///
/// The math:
///  - angle goes from 0 to π (0° to 180°) with `rotateY(angle)`.
///  - Before 90° we draw the front. After 90° the card shows its "back",
///    so we draw [back] instead — but it would appear mirrored, so we
///    rotate it by another π to put it the right way round.
///  - `setEntry(3, 2, 0.0015)` adds perspective: the edge coming toward
///    us looks bigger, the far edge smaller.
class FlipReveal extends StatefulWidget {
  final Widget front;
  final Widget back;
  final bool flipped;
  final VoidCallback? onFlipped; // called when the back is fully visible

  const FlipReveal({
    super.key,
    required this.front,
    required this.back,
    required this.flipped,
    this.onFlipped,
  });

  @override
  State<FlipReveal> createState() => _FlipRevealState();
}

class _FlipRevealState extends State<FlipReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFlipped?.call();
    });
    if (widget.flipped) _controller.value = 1;
  }

  @override
  void didUpdateWidget(FlipReveal old) {
    super.didUpdateWidget(old);
    if (widget.flipped && !old.flipped) {
      if (Motion.isReduced(context)) {
        _controller.value = 1;
        widget.onFlipped?.call();
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_controller.value);
        final angle = t * math.pi;
        final showBack = angle > math.pi / 2;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(angle),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi), // un-mirror
                  child: widget.back,
                )
              : widget.front,
        );
      },
    );
  }
}
