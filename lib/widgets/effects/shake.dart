import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

/// Shakes its child left-right each time [trigger] changes
/// (used when a product is rated "Bad").
///
/// The math: offsetX = sin(t × 4 turns) × 12 px × (1 - t)
///  - sin(...) makes it go left/right 4 times,
///  - (1 - t) makes each swing smaller until it stops at t = 1.
class Shake extends StatefulWidget {
  final Widget child;
  final int trigger;

  const Shake({super.key, required this.child, required this.trigger});

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && !Motion.isReduced(context)) {
      _controller.forward(from: 0);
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
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final dx = math.sin(t * math.pi * 2 * 4) * 12 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}
