import 'package:flutter/material.dart';

import '../../theme.dart';
import 'gyro_tilt.dart';
import 'motion.dart';

/// Data for one card of the stack.
class StackCardData {
  final int score;
  final String verdict; // "Excellent", "Bad"…
  final String name;
  const StackCardData(this.score, this.verdict, this.name);
}

/// Home hero: product cards stacked in 3D that tilt with the phone,
/// in front of background layers that move less (parallax).
///
/// Swipe left to see older scans, right to come back; tap the front card
/// to open its product ([onTap] gets the index of that card).
///
/// Parallax = things far away move less than things close to you.
///  - layer 1 (far):  big "100" number   -> moves tilt × 10 px
///  - layer 2:        thin grid lines    -> moves tilt × 22 px
///  - cards (close):  front card         -> moves tilt × 44 px
///                    back cards move a bit less (they are further away).
/// The cards also rotate (rotateX / rotateY) with perspective, so they
/// look like real cards held in front of you.
class TiltCardStack extends StatefulWidget {
  final List<StackCardData> cards; // newest first; 3 are drawn at a time
  final ValueChanged<int>? onTap; // null = the cards can't be opened
  final double height;

  const TiltCardStack({
    super.key,
    required this.cards,
    this.onTap,
    this.height = 280,
  });

  @override
  State<TiltCardStack> createState() => _TiltCardStackState();
}

class _TiltCardStackState extends State<TiltCardStack> {
  int _front = 0; // index of the front card in widget.cards

  // Each back card is slightly turned so the stack looks hand-placed.
  static const _baseAngles = [0.0, -0.07, 0.06];

  @override
  void didUpdateWidget(TiltCardStack old) {
    super.didUpdateWidget(old);
    // The list changed (a new scan, a deleted one): stay inside it.
    if (_front >= widget.cards.length) _front = 0;
  }

  /// A quick horizontal swipe: left = older card, right = newer card.
  void _onSwipe(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed < -200 && _front < widget.cards.length - 1) {
      setState(() => _front++);
    } else if (speed > 200 && _front > 0) {
      setState(() => _front--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = widget.cards.skip(_front).take(3).toList();
    final reduced = Motion.isReduced(context);

    final stack = SizedBox(
      height: widget.height,
      child: GyroTilt(
        maxTilt: 0.35,
        builder: (context, tilt) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Layer 1: huge number, far away.
              Positioned.fill(
                child: Transform.translate(
                  offset: tilt * -10,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      '100',
                      style: AppTheme.mono(
                        size: 150,
                        weight: FontWeight.w700,
                        color: theme.dividerColor,
                      ),
                    ),
                  ),
                ),
              ),
              // Layer 2: thin horizontal lines, like a magazine grid.
              Positioned.fill(
                child: Transform.translate(
                  offset: tilt * -22,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      4,
                      (_) => Container(height: 1, color: theme.dividerColor),
                    ),
                  ),
                ),
              ),
              // Layer 3: the cards, back to front (the front is drawn last).
              for (var i = shown.length - 1; i >= 0; i--)
                Center(
                  child: AnimatedSwitcher(
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(_front + i),
                      child: _buildCard(shown[i], i, tilt),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: _onSwipe,
          onTap: widget.onTap == null ? null : () => widget.onTap!(_front),
          child: stack,
        ),
        // "3 / 12": where we are in the scans (only when there are several).
        if (widget.cards.length > 1) ...[
          const SizedBox(height: 12),
          Text(
            '${_front + 1} / ${widget.cards.length}',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ],
    );
  }

  Widget _buildCard(StackCardData data, int depth, Offset tilt) {
    // depth 0 = front card. Cards further back move and rotate less.
    final closeness = 1 - depth * 0.25;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012) // perspective
      ..translateByDouble(
        tilt.dx * 44 * closeness - depth * 26, // back cards peek out left
        tilt.dy * 30 * closeness - depth * 14, // …and up
        0,
        1,
      )
      ..rotateY(tilt.dx * 0.9 * closeness)
      ..rotateX(-tilt.dy * 0.9 * closeness)
      ..rotateZ(_baseAngles[depth])
      ..scaleByDouble(1 - depth * 0.07, 1 - depth * 0.07, 1, 1);

    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: _StackCard(data: data),
    );
  }
}

/// One flat colored card: big score, verdict, product name.
class _StackCard extends StatelessWidget {
  final StackCardData data;
  const _StackCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final serif = Theme.of(context).textTheme.headlineSmall;
    return Container(
      width: 200,
      height: 230,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.forScore(data.score),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${data.score}',
            style: AppTheme.mono(
              size: 64,
              weight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(data.verdict, style: serif?.copyWith(color: Colors.white)),
          const Spacer(),
          Text(
            data.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
