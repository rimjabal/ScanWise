import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme.dart';
import 'product_photo_card.dart';

/// Top of the product screen: photo on one side, brand + name on the other.
/// While loading ([product] is null) we show the barcode and an empty card,
/// so the layout doesn't jump when the data arrives.
class ProductHeader extends StatelessWidget {
  final String barcode;
  final Product? product;
  final String? note; // e.g. "Offline copy"

  const ProductHeader({
    super.key,
    required this.barcode,
    this.product,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = product;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ProductPhotoCard(barcode: barcode, imageUrl: p?.imageUrl),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p != null && p.brand.isNotEmpty)
                Text(
                  p.brand.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                p == null ? '…' : (p.name.isEmpty ? barcode : p.name),
                style: theme.textTheme.headlineMedium,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              if (p != null && p.categoryName.isNotEmpty)
                Text(p.categoryName, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                barcode,
                style: AppTheme.mono(
                  size: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.poor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
