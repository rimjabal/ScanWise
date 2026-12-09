import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../theme.dart';
import 'motion.dart';

/// A ring split in 3 colored parts: protein / carbs / fat, sized by the
/// CALORIES each one brings (protein 4 kcal/g, carbs 4, fat 9).
///
/// Same 3D trick as the score gauge: each part is drawn twice, a darker
/// copy a few pixels lower (the "side") and the colored part on top, plus a
/// thin light line on the inner edge (a "reflection"). The ring fills
/// with a spring when it appears.
class MacroRing extends StatefulWidget {
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double size;

  const MacroRing({
    super.key,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.size = 180,
  });

  @override
  State<MacroRing> createState() => _MacroRingState();
}

class _MacroRingState extends State<MacroRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fill.value != 0) return; // already started
    if (Motion.isReduced(context)) {
      _fill.value = 1;
    } else {
      // Under-damped spring: fills slightly too far, then settles.
      const spring = SpringDescription(mass: 1, stiffness: 90, damping: 11);
      _fill.animateWith(SpringSimulation(spring, 0, 1, 0));
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Share of calories of each macro.
    final p = widget.proteinG * 4, c = widget.carbsG * 4, f = widget.fatG * 9;
    final total = p + c + f;
    final shares = total == 0
        ? [0.0, 0.0, 0.0]
        : [p / total, c / total, f / total];

    return AnimatedBuilder(
      animation: _fill,
      builder: (context, _) => SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _RingPainter(
            shares: shares,
            progress: _fill.value,
            track: theme.dividerColor,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // "30%" "45%" "25%" in the macro colors.
                for (var i = 0; i < 3; i++)
                  Text(
                    '${(shares[i] * 100).round()}%',
                    style: AppTheme.mono(
                      size: widget.size * 0.11,
                      weight: FontWeight.w600,
                      color: _RingPainter._colors[i],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final List<double> shares; // protein, carbs, fat (sum = 1)
  final double progress; // 0 -> ~1.05 (spring)
  final Color track;

  _RingPainter({
    required this.shares,
    required this.progress,
    required this.track,
  });

  static const _colors = [AppColors.protein, AppColors.carbs, AppColors.fat];
  static const _gap = 0.05; // small empty space between parts (radians)
  static const _depth = 4.0; // thickness of the 3D side

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final side = rect.shift(const Offset(0, _depth));

    Paint brush(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;

    canvas.drawArc(rect, 0, math.pi * 2, false, brush(track, stroke));

    // The parts are drawn one after the other, starting at the top
    // (−π/2), each one taking its share of the full turn (2π).
    var start = -math.pi / 2;
    final visible = math.pi * 2 * progress.clamp(0.0, 1.0);
    var drawn = 0.0;
    for (var i = 0; i < 3; i++) {
      final full = math.pi * 2 * shares[i];
      final sweep = math.min(full, visible - drawn) - _gap;
      if (sweep > 0) {
        final c = _colors[i];
        canvas.drawArc(
          side,
          start,
          sweep,
          false,
          brush(Color.lerp(c, Colors.black, 0.35)!, stroke),
        ); // side
        canvas.drawArc(rect, start, sweep, false, brush(c, stroke)); // top
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - stroke / 2 + 3),
          start,
          sweep,
          false,
          brush(Color.lerp(c, Colors.white, 0.35)!, 2), // reflection
        );
      }
      start += full;
      drawn += full;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.shares != shares || old.track != track;
}
