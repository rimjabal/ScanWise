import 'package:flutter/material.dart';

import 'motion.dart';

/// Horizontal carousel where side cards turn away in 3D, like a
/// cover-flow. Built on a normal PageView.
///
/// The math, for each card:
///  - `delta = cardIndex - currentPage`
///      0 = the card in the center, -1 = one card to the left, +1 right.
///      (currentPage is a double while scrolling: 0.0 → 0.37 → 1.0…)
///  - rotation = -delta × 0.5 rad (≈ 28°): left cards face right, right
///    cards face left, the center card faces us.
///  - scale = 1 - |delta| × 0.12: side cards look further away.
class Carousel3D extends StatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;

  const Carousel3D({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 280,
  });

  @override
  State<Carousel3D> createState() => _Carousel3DState();
}

class _Carousel3DState extends State<Carousel3D> {
  // viewportFraction < 1: we see a part of the next and previous cards.
  final _controller = PageController(viewportFraction: 0.64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.isReduced(context);
    // In Arabic the pages go right-to-left, so the rotation is mirrored.
    final direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;

    return SizedBox(
      height: widget.height,
      child: PageView.builder(
        controller: _controller,
        itemCount: widget.itemCount,
        itemBuilder: (context, index) {
          final card = widget.itemBuilder(context, index);
          if (reduced) return card;

          return AnimatedBuilder(
            animation: _controller,
            child: card,
            builder: (context, child) {
              // Before the first layout, page is unknown: use 0.
              final page =
                  _controller.hasClients && _controller.position.haveDimensions
                  ? _controller.page!
                  : 0.0;
              final delta = (index - page).clamp(-1.5, 1.5);
              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(-delta * 0.5 * direction)
                ..scaleByDouble(
                  1 - delta.abs() * 0.12,
                  1 - delta.abs() * 0.12,
                  1,
                  1,
                );
              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: child,
              );
            },
          );
        },
      ),
    );
  }
}
