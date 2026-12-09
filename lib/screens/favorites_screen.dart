import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/storage_service.dart';
import '../widgets/saved_product_card.dart';

/// Products the user hearted on the product screen (SQLite).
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

  Future<void> _remove(SavedProduct item) async {
    final t = AppLocalizations.of(context);
    setState(() => _items!.remove(item));
    await StorageService.instance.removeFavorite(item.product.barcode);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.removedFromFavorites)));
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
          : items.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Text(t.noFavorites, style: theme.textTheme.bodyLarge),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                for (final item in items)
                  SavedProductCard(
                    key: ValueKey(item.product.barcode),
                    item: item,
                    onDelete: () => _remove(item),
                    onReturn: () => _load(refresh: false),
                  ),
              ],
            ),
    );
  }
}
