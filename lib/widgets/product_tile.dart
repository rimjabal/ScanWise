import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme.dart';

/// One product line: photo, name, brand and score.
/// Used on Home (recent scans), History and Favorites.
class ProductTile extends StatelessWidget {
  final Product product;
  final int score;
  final VoidCallback? onTap; // null = not clickable
  final String? detail; // optional small line, e.g. the scan date

  const ProductTile({
    super.key,
    required this.product,
    required this.score,
    required this.onTap,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.forScore(score);

    // No barcode = an ingredient photo scan: show a "document" icon.
    final Widget photo = product.imageUrl == null
        ? Icon(
            product.barcode.isEmpty
                ? Icons.document_scanner_outlined
                : Icons.inventory_2_outlined,
            color: AppColors.muted,
          )
        : Image.network(
            product.imageUrl!,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.inventory_2_outlined, color: AppColors.muted),
          );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              // Same tag as the product screen photo -> Hero animation.
              // (Hero tags must be unique, so no Hero without a barcode.)
              child: product.barcode.isEmpty
                  ? photo
                  : Hero(tag: 'product-photo-${product.barcode}', child: photo),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name.isEmpty ? product.barcode : product.name,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (product.brand.isNotEmpty)
                    Text(
                      product.brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: AppTheme.mono(
                        size: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$score',
              style: AppTheme.mono(
                size: 26,
                weight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 8, height: 8, color: color),
          ],
        ),
      ),
    );
  }
}
