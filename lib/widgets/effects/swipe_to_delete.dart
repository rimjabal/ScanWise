import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';
import 'motion.dart';

/// Drag a card sideways to delete it, with real physics:
///  - while dragging, the card follows the finger;
///  - released far enough (40% of the width) or thrown fast (velocity
///    above 900 px/s) -> a stiff spring throws it off screen, then
///    [onDelete] is called;
///  - otherwise a bouncy spring brings it back to its place, keeping the
///    finger's speed so the motion feels continuous.
class SwipeToDelete extends StatefulWidget {
  final Widget child;
  final VoidCallback onDelete;

  const SwipeToDelete({super.key, required this.child, required this.onDelete});

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete>
    with SingleTickerProviderStateMixin {
  // Horizontal offset of the card in pixels (unbounded: can be negative).
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  );
  double _width = 1;

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    _offset.stop();
    _offset.value += d.primaryDelta ?? 0;
  }

  Future<void> _onDragEnd(DragEndDetails d) async {
    final velocity = d.primaryVelocity ?? 0;
    final farEnough = _offset.value.abs() > _width * 0.4;
    final fastEnough = velocity.abs() > 900;
    final reduced = Motion.isReduced(context);

    if (farEnough || fastEnough) {
      // Which side? The finger's speed wins, else the current position.
      final direction = fastEnough ? velocity.sign : _offset.value.sign;
      HapticFeedback.mediumImpact();
      if (!reduced) {
        const stiff = SpringDescription(mass: 1, stiffness: 400, damping: 40);
        await _offset.animateWith(
          SpringSimulation(
            stiff,
            _offset.value,
            direction * _width * 1.1,
            velocity,
          ),
        );
      }
      if (mounted) widget.onDelete();
    } else {
      if (reduced) {
        _offset.value = 0;
        return;
      }
      // Low damping = it overshoots a little = a small bounce.
      const bouncy = SpringDescription(mass: 1, stiffness: 300, damping: 18);
      _offset.animateWith(SpringSimulation(bouncy, _offset.value, 0, velocity));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: Stack(
            children: [
              // Red layer revealed under the card.
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _offset,
                  // Hidden at rest so no red shows around the rounded corners.
                  builder: (context, _) => _offset.value == 0
                      ? const SizedBox.shrink()
                      : Container(
                          decoration: BoxDecoration(
                            color: AppColors.bad,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          // Show the icon on the side the card is leaving.
                          alignment: _offset.value > 0
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              AnimatedBuilder(
                animation: _offset,
                child: widget.child,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_offset.value, 0),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
