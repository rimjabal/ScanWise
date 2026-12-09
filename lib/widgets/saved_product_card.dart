import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../routes.dart';
import '../services/storage_service.dart';
import 'effects/swipe_to_delete.dart';
import 'product_tile.dart';

/// A history / favorite item: a flat card you can swipe away.
class SavedProductCard extends StatelessWidget {
  final SavedProduct item;
  final VoidCallback onDelete;
  final VoidCallback onReturn; // called when we come back from the product

  const SavedProductCard({
    super.key,
    required this.item,
    required this.onDelete,
    required this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.yMMMd(locale).add_Hm().format(item.date);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SwipeToDelete(
        onDelete: onDelete,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ProductTile(
            product: item.product,
            score: item.score,
            detail: date,
            // Ingredient photos have no barcode: nothing to open.
            onTap: item.isPhoto
                ? null
                : () async {
                    await Navigator.pushNamed(
                      context,
                      AppRoutes.product,
                      arguments: item.product.barcode,
                    );
                    onReturn();
                  },
          ),
        ),
      ),
    );
  }
}
