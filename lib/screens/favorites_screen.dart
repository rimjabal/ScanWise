import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/storage_service.dart';
import '../widgets/saved_product_card.dart';
import '../widgets/undo_snack_bar.dart';

/// Products the user hearted on the product screen (SQLite).
/// Swipe a card to remove it (with Undo); pull down to sync.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<SavedProduct>? _items; // null = loading

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Syncs with Supabase first (when online), then reads the local cache.
  Future<void> _load({bool refresh = true}) async {
    final items = await StorageService.instance.getFavorites(refresh: refresh);
    if (mounted) setState(() => _items = items);
  }

  /// Hides the card at once; removes the favorite unless "Undo" is tapped.
  Future<void> _remove(SavedProduct item) async {
    final t = AppLocalizations.of(context);
    final index = _items!.indexOf(item);
    setState(() => _items!.remove(item));
    final undone = await showUndoSnackBar(context, t.removedFromFavorites);
    if (!undone) {
      await StorageService.instance.removeFavorite(item.product.barcode);
    } else if (mounted) {
      setState(() => _items!.insert(index.clamp(0, _items!.length), item));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = _items;

    return Scaffold(
      appBar: AppBar(title: Text(t.favorites)),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (items.isEmpty)
                    Text(t.noFavorites, style: theme.textTheme.bodyLarge),
                  for (final item in items)
                    SavedProductCard(
                      key: ValueKey(item.product.barcode),
                      item: item,
                      onDelete: () => _remove(item),
                      onReturn: () => _load(refresh: false),
                    ),
                ],
              ),
            ),
    );
  }
}
