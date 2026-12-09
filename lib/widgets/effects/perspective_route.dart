import 'package:flutter/material.dart';

import 'motion.dart';

/// A page transition with real perspective.
///
/// The new page starts slightly turned around the vertical (Y) axis and
/// pushed to the side, then rotates flat. The old page moves back a little.
///
/// The math:
///  - `setEntry(3, 2, 0.001)` adds perspective: points further away (z)
///    look smaller, so a rotation around Y looks 3D instead of a flat squash.
///  - `rotateY(angle)`: angle goes from 18° (0.31 rad) to 0°.
///  - the side offset goes from 25% of the screen width to 0.
class PerspectivePageRoute<T> extends PageRouteBuilder<T> {
  PerspectivePageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: _buildTransition,
      );

  static Widget _buildTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Respect "reduce motion": show the page directly.
    if (Motion.isReduced(context)) return child;

    // In Arabic (RTL) the page comes from the left instead of the right.
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final side = isRtl ? -1.0 : 1.0;
    final width = MediaQuery.sizeOf(context).width;

    final inCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    final outCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([inCurve, outCurve]),
      child: child,
      builder: (context, child) {
        final t = 1 - inCurve.value; // 1 = start, 0 = finished
        final back = outCurve.value; // how much this page is pushed back

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..translateByDouble(side * width * 0.25 * t, 0, 0, 1)
          ..rotateY(side * -0.31 * t)
          ..scaleByDouble(1 - 0.06 * back, 1 - 0.06 * back, 1, 1);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: child,
        );
      },
    );
  }
}
