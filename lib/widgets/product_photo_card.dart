import 'package:flutter/material.dart';

import 'effects/gyro_tilt.dart';

/// The product photo on a card that tilts with the gyroscope.
/// Its shadow moves the opposite way, which makes the card look like it
/// floats above the page (depth).
class ProductPhotoCard extends StatelessWidget {
  final String barcode;
  final String? imageUrl;
  final double width;
  final double height;

  const ProductPhotoCard({
    super.key,
    required this.barcode,
    required this.imageUrl,
    this.width = 136,
    this.height = 176,
  });

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surfaceContainerHighest;

    return GyroTilt(
      maxTilt: 0.25,
      builder: (context, tilt) {
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0015) // perspective
          ..rotateY(tilt.dx)
          ..rotateX(-tilt.dy);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x30000000),
                  blurRadius: 22,
                  // Light comes from above: the shadow falls below and
                  // slides opposite to the tilt.
                  offset: Offset(-tilt.dx * 40, 14 - tilt.dy * 40),
                ),
              ],
            ),
            padding: const EdgeInsets.all(10),
            // Hero: the photo "flies" from the list to this screen.
            child: Hero(
              tag: 'product-photo-$barcode',
              child: imageUrl == null
                  ? Container(
                      color: surface,
                      child: const Icon(Icons.image_not_supported_outlined),
                    )
                  : Image.network(
                      imageUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.image_not_supported_outlined),
                    ),
            ),
          ),
        );
      },
    );
  }
}
