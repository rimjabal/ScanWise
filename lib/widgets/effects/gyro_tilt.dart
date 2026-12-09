import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'motion.dart';

/// Gives its child a "tilt" value that follows the phone's movements,
/// using the gyroscope (sensors_plus).
///
/// The math:
///  - The gyroscope gives a rotation SPEED (radians per second) around
///    each axis, not an angle.
///  - Speed × time = angle. Events arrive about every 20 ms, so each event
///    we add `speed × 0.02` to our angle ("integration").
///  - We multiply by 0.95 each time ("damping"): when the phone stops
///    moving, the tilt slowly returns to 0 instead of drifting forever.
///  - We clamp to ±[maxTilt] so the card never flips over.
///
/// `tilt.dx` = rotation around the vertical axis (phone turned left/right)
/// `tilt.dy` = rotation around the horizontal axis (phone tipped forward/back)
class GyroTilt extends StatefulWidget {
  final double maxTilt; // in radians (0.3 rad ≈ 17°)
  final Widget Function(BuildContext context, Offset tilt) builder;

  const GyroTilt({super.key, required this.builder, this.maxTilt = 0.3});

  @override
  State<GyroTilt> createState() => _GyroTiltState();
}

class _GyroTiltState extends State<GyroTilt> {
  final _tilt = ValueNotifier<Offset>(Offset.zero);
  StreamSubscription<GyroscopeEvent>? _subscription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = Motion.isReduced(context);
    if (reduced) {
      _subscription?.cancel();
      _subscription = null;
      _tilt.value = Offset.zero;
    } else {
      _subscription ??= gyroscopeEventStream(
        samplingPeriod: SensorInterval.gameInterval, // ~20 ms
      ).listen(_onGyro, onError: (_) {}); // no gyroscope (emulator): ignore
    }
  }

  void _onGyro(GyroscopeEvent e) {
    const dt = 0.02; // seconds between two events
    const damping = 0.95;
    final m = widget.maxTilt;
    final x = ((_tilt.value.dx + e.y * dt) * damping).clamp(-m, m);
    final y = ((_tilt.value.dy + e.x * dt) * damping).clamp(-m, m);
    _tilt.value = Offset(x, y);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _tilt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only the builder is rebuilt at each sensor event, not the whole screen.
    return ValueListenableBuilder<Offset>(
      valueListenable: _tilt,
      builder: (context, tilt, _) => widget.builder(context, tilt),
    );
  }
}
