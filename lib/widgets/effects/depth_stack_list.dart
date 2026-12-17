import 'package:flutter/material.dart';

import 'motion.dart';

/// A list where cards leaving the top of the screen don't simply scroll
/// away: they stay pinned at the top and sink back (smaller, tilted),
/// while the next card slides over them, like a stack of paper cards.
///
/// The math, for the card at [index] (all items have the same height):
///  - `top = index × itemExtent - scrollOffset`: the card's top position
///    in the visible area. Negative = it is going out at the top.
///  - `progress = clamp(-top / itemExtent, 0, 1)`: 0 = fully visible,
///    1 = scrolled out by one full card.
///  - translateY(-top): we move the card down by exactly
///    the amount it went up (`-top`), so it stays pinned at the top.
///  - scale 1 → 0.9 and rotateX 0 → 0.4 rad (with perspective):
///    it sinks back into the stack.
/// Later items are painted on top of earlier ones, so the next card
/// naturally covers the pinned one.
class DepthStackList extends StatefulWidget {
  final int itemCount;
  final double itemExtent;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets padding;

  const DepthStackList({
    super.key,
    required this.itemCount,
    required this.itemExtent,
    required this.itemBuilder,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<DepthStackList> createState() => _DepthStackListState();
}

class _DepthStackListState extends State<DepthStackList> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.isReduced(context);

    return ListView.builder(
      // always scrollable, so pull-to-refresh works with a few items too
      physics: const AlwaysScrollableScrollPhysics(),
      controller: _controller,
      padding: widget.padding,
      itemExtent: widget.itemExtent,
      itemCount: widget.itemCount,
      itemBuilder: (context, index) {
        final item = widget.itemBuilder(context, index);
        if (reduced) return item;

        return AnimatedBuilder(
          animation: _controller,
          child: item,
          builder: (context, child) {
            final scroll = _controller.hasClients ? _controller.offset : 0.0;
            final top = widget.padding.top + index * widget.itemExtent - scroll;
            if (top >= 0) return child!; // fully visible: no effect

            final progress = (-top / widget.itemExtent).clamp(0.0, 1.0);
            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..translateByDouble(0, -top, 0, 1) // stay pinned at the top
              ..rotateX(0.4 * progress)
              ..scaleByDouble(1 - 0.1 * progress, 1 - 0.1 * progress, 1, 1);
            return Transform(
              alignment: Alignment.topCenter,
              transform: matrix,
              child: child,
            );
          },
        );
      },
    );
  }
}
