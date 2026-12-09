import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../theme.dart';
import 'motion.dart';

/// Circular gauge with a huge score number in the middle.
///
///  - The arc is drawn in layers to look 3D: a dark "side" a few pixels
///    lower, the colored arc on top, then a thin light "reflection".
///  - When [start] becomes true, the arc fills with a spring
///    (it goes slightly too far, then settles) and the number counts up.
class ScoreGauge extends StatefulWidget {
  final int score; // 0-100
  final Color color;
  final double size;
  final bool start;

  const ScoreGauge({
    super.key,
    required this.score,
    required this.color,
    this.size = 200,
    this.start = true,
  });

  @override
  State<ScoreGauge> createState() => _ScoreGaugeState();
}

class _ScoreGaugeState extends State<ScoreGauge>
    with SingleTickerProviderStateMixin {
  // Unbounded: the spring may go a bit over 1.0 (the overshoot).
  late final AnimationController _progress = AnimationController.unbounded(
    vsync: this,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeStart();
  }

  @override
  void didUpdateWidget(ScoreGauge old) {
    super.didUpdateWidget(old);
    _maybeStart();
  }

  void _maybeStart() {
    if (!widget.start || _started) return;
    _started = true;
    if (Motion.isReduced(context)) {
      _progress.value = 1;
      return;
    }
    // Spring from 0 to 1. Damping 12 < critical damping (2×√120 ≈ 22),
    // so the arc overshoots a little before settling: a "springy" fill.
    const spring = SpringDescription(mass: 1, stiffness: 120, damping: 12);
    _progress.animateWith(SpringSimulation(spring, 0, 1, 0));
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final p = _progress.value;
        // The number never shows more than the real score.
        final shown = (widget.score * p.clamp(0.0, 1.0)).round();
        return SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: _GaugePainter(
              fraction: widget.score / 100 * p,
              color: widget.color,
              track: theme.dividerColor,
              ink: theme.colorScheme.onSurface,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$shown',
                    style: AppTheme.mono(
                      size: widget.size * 0.34,
                      weight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '/100',
                    style: AppTheme.mono(
                      size: widget.size * 0.07,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double fraction; // 0..~1.05 (can overshoot)
  final Color color;
  final Color track;
  final Color ink;

  _GaugePainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.ink,
  });

  // The gauge is an open circle: 270° long, the gap at the bottom.
  static const _start = math.pi * 0.75; // 135°, bottom-left
  static const _sweep = math.pi * 1.5; // 270°
  static const _depth = 5.0; // thickness of the 3D "side"

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sideRect = rect.shift(const Offset(0, _depth));
    final valueSweep = _sweep * fraction.clamp(0.0, 1.05);

    Paint arcPaint(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    // Layer 1: the side of the track (drawn lower = looks like thickness).
    canvas.drawArc(
      sideRect,
      _start,
      _sweep,
      false,
      arcPaint(Color.lerp(track, ink, 0.18)!, stroke),
    );
    // Layer 2: the track.
    canvas.drawArc(rect, _start, _sweep, false, arcPaint(track, stroke));

    if (valueSweep > 0.001) {
      // Layer 3: the side of the colored arc (same color, darker).
      canvas.drawArc(
        sideRect,
        _start,
        valueSweep,
        false,
        arcPaint(Color.lerp(color, Colors.black, 0.35)!, stroke),
      );
      // Layer 4: the colored arc.
      canvas.drawArc(rect, _start, valueSweep, false, arcPaint(color, stroke));
      // Layer 5: a thin lighter line on the inner edge (a "reflection").
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - stroke / 2 + 3),
        _start,
        valueSweep,
        false,
        arcPaint(Color.lerp(color, Colors.white, 0.35)!, 2),
      );
    }

    // Small ticks at 25, 50 and 75 (the level limits), outside the arc.
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 1.5;
    for (final limit in [0.25, 0.5, 0.75]) {
      final a = _start + _sweep * limit;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        center + dir * (radius + stroke / 2 + 4),
        center + dir * (radius + stroke / 2 + 10),
        tick,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
