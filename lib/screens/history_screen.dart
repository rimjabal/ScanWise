import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/storage_service.dart';
import '../widgets/effects/depth_stack_list.dart';
import '../widgets/saved_product_card.dart';
import '../widgets/undo_snack_bar.dart';

/// Every scanned product, newest first (SQLite).
/// Swipe a card to delete it (with Undo); pull down to sync.
/// Cards stack in depth when scrolling.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SavedProduct>? _items; // null = loading

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Syncs with Supabase first (when online), then reads the local cache.
  /// Offline, the history simply comes from the cache.
  Future<void> _load({bool refresh = true}) async {
    final items = await StorageService.instance.getHistory(refresh: refresh);
    if (mounted) setState(() => _items = items);
  }

  /// Removes the card from the screen at once, and from the history only
  /// if the user doesn't tap "Undo" in the next seconds.
  Future<void> _delete(SavedProduct item) async {
    final t = AppLocalizations.of(context);
    final index = _items!.indexOf(item);
    setState(() => _items!.remove(item));
    final undone = await showUndoSnackBar(context, t.deleted);
    if (!undone) {
      await StorageService.instance.deleteScan(item);
    } else if (mounted) {
      setState(() => _items!.insert(index.clamp(0, _items!.length), item));
    }
  }

  Future<void> _clearAll() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.clearHistory),
        content: Text(t.clearHistoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await StorageService.instance.clearHistory();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = _items;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.history),
        actions: [
          if (items != null && items.isNotEmpty)
            IconButton(
              tooltip: t.clearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAll,
            ),
        ],
      ),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(t.noScansYet, style: theme.textTheme.bodyLarge),
                      ],
                    )
                  : _list(items),
            ),
    );
  }

  Widget _list(List<SavedProduct> items) {
    return DepthStackList(
      itemCount: items.length,
      itemExtent: 104,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemBuilder: (context, i) => SavedProductCard(
        key: ValueKey(items[i].key),
        item: items[i],
        onDelete: () => _delete(items[i]),
        onReturn: () => _load(refresh: false),
      ),
    );
  }
}
