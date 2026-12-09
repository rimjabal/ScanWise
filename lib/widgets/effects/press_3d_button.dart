import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'motion.dart';

/// A big button that feels physical:
///  - it sits on a colored "base" (like a real key),
///  - when pressed it sinks onto the base, shrinks a bit and tilts toward
///    the finger,
///  - when released a spring pushes it back up with a small bounce.
///
/// The math:
///  - `_press` goes from 0 (up) to 1 (fully pressed).
///  - `setEntry(3, 2, 0.001)` = perspective, so the tilt looks 3D.
///  - Tilt angle = finger position (-1..1 from the center) × 0.2 rad × press.
///  - Release: a SpringSimulation (mass 1, stiffness 500, damping 14)
///    animates `_press` back to 0. Low damping = it overshoots below 0
///    a little = the bounce.
class Press3DButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final Color color;
  final Color baseColor;
  final double height;

  const Press3DButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.color,
    required this.baseColor,
    this.height = 88,
  });

  @override
  State<Press3DButton> createState() => _Press3DButtonState();
}

class _Press3DButtonState extends State<Press3DButton>
    with SingleTickerProviderStateMixin {
  // "unbounded" because the spring can go a little below 0.
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );
  Offset _finger = Offset.zero; // -1..1 on each axis
  static const _depth = 6.0; // height of the base in pixels

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _down(TapDownDetails d) {
    final size = context.size ?? Size.zero;
    if (!size.isEmpty) {
      _finger = Offset(
        (d.localPosition.dx / size.width) * 2 - 1,
        (d.localPosition.dy / size.height) * 2 - 1,
      );
    }
    if (Motion.isReduced(context)) return;
    _press.animateTo(1, duration: const Duration(milliseconds: 90));
  }

  void _release() {
    if (Motion.isReduced(context)) return;
    const spring = SpringDescription(mass: 1, stiffness: 500, damping: 14);
    _press.animateWith(SpringSimulation(spring, _press.value, 0, -2));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _down,
      onTapUp: (_) => _release(),
      onTapCancel: _release,
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onPressed();
      },
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) {
          final p = _press.value;
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..translateByDouble(0, _depth * p, 0, 1) // sink onto the base
            ..rotateX(-_finger.dy * 0.2 * p)
            ..rotateY(_finger.dx * 0.2 * p)
            ..scaleByDouble(1 - 0.04 * p, 1 - 0.04 * p, 1, 1);

          return SizedBox(
            height: widget.height + _depth,
            child: Stack(
              children: [
                // The base, always at the bottom.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: widget.height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.baseColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                // The button itself, on top of the base.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: widget.height,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: matrix,
                    child: child,
                  ),
                ),
              ],
            ),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}
