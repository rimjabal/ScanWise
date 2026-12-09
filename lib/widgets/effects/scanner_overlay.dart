import 'package:flutter/material.dart';

import '../../theme.dart';
import 'motion.dart';

/// Draws on top of the camera:
///  - a dark mask with a clear "window" in the middle,
///  - 4 corner brackets around the window,
///  - a red laser line moving up and down.
///
/// When a barcode is found, the screen gives us its rectangle ([target]):
/// the brackets "snap" onto it with a small overshoot (Curves.easeOutBack)
/// and turn green ([locked]).
class ScannerOverlay extends StatefulWidget {
  final Rect? target; // barcode position on screen, null = default window
  final bool locked;

  const ScannerOverlay({super.key, this.target, this.locked = false});

  @override
  State<ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<ScannerOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _laser = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _snap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  Rect? _from; // where the brackets were when the snap started
  Rect? _current; // where the brackets are drawn right now

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Laser goes down then up forever (unless "reduce motion").
    if (Motion.isReduced(context)) {
      _laser.value = 0.5;
    } else if (!_laser.isAnimating) {
      _laser.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(ScannerOverlay old) {
    super.didUpdateWidget(old);
    if (widget.target != old.target) {
      _from = _current; // start the snap from the current position
      _snap.forward(from: Motion.isReduced(context) ? 1 : 0);
    }
  }

  @override
  void dispose() {
    _laser.dispose();
    _snap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // Default window: 75% of the width, barcode-shaped, a bit above center.
        final window = Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 0.42),
          width: size.width * 0.75,
          height: size.width * 0.42,
        );

        return AnimatedBuilder(
          animation: Listenable.merge([_laser, _snap]),
          builder: (context, _) {
            final to = widget.target ?? window;
            final t = Curves.easeOutBack.transform(_snap.value);
            // Rect.lerp moves each side from the old rect to the new one.
            // easeOutBack goes slightly past 1.0 -> the brackets overshoot
            // a little then settle: that's the "snap" feeling.
            _current = Rect.lerp(_from ?? window, to, t);
            return CustomPaint(
              size: size,
              painter: _OverlayPainter(
                window: _current!,
                laser: _laser.value,
                locked: widget.locked,
              ),
            );
          },
        );
      },
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Rect window;
  final double laser; // 0 = top of the window, 1 = bottom
  final bool locked;

  _OverlayPainter({
    required this.window,
    required this.laser,
    required this.locked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Dark mask everywhere except the window.
    //    evenOdd: the inner rectangle "cuts a hole" in the outer one.
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(window, const Radius.circular(8)));
    canvas.drawPath(mask, Paint()..color = const Color(0x99000000));

    // 2. Corner brackets: an "L" shape at each corner.
    final bracket = Paint()
      ..color = locked ? AppColors.excellent : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const len = 26.0;
    final r = window;
    final corners = [
      [r.topLeft, const Offset(1, 0), const Offset(0, 1)],
      [r.topRight, const Offset(-1, 0), const Offset(0, 1)],
      [r.bottomLeft, const Offset(1, 0), const Offset(0, -1)],
      [r.bottomRight, const Offset(-1, 0), const Offset(0, -1)],
    ];
    for (final c in corners) {
      final p = c[0];
      canvas.drawLine(p, p + c[1] * len, bracket);
      canvas.drawLine(p, p + c[2] * len, bracket);
    }

    // 3. Laser line (hidden once the barcode is locked).
    if (!locked) {
      final y = r.top + 8 + (r.height - 16) * laser;
      canvas.drawLine(
        Offset(r.left + 12, y),
        Offset(r.right - 12, y),
        Paint()
          ..color = AppColors.bad
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.window != window || old.laser != laser || old.locked != locked;
}
