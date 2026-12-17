import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the AI server's good answers on the phone, so opening a product
/// again shows its analysis at once instead of asking the AI again.
///
/// Each answer is saved with the exact request that produced it: if the
/// profile, the language or the product's data change, the request is
/// different and a new answer is asked.
class AiCacheService {
  AiCacheService._();

  static const _prefix = 'ai_cache_';
  static const _indexKey = 'ai_cache_index';
  static const maxEntries = 100; // the oldest answers are forgotten

  /// The saved answer for [kind] ("explain", "ideas") of this product,
  /// or null when there is none for this exact [request].
  static Future<Map<String, dynamic>?> get(
    String kind,
    String barcode,
    Map<String, dynamic> request,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key(kind, barcode));
      if (saved == null) return null;
      final entry = jsonDecode(saved) as Map<String, dynamic>;
      if (entry['request'] != jsonEncode(request)) return null;
      return entry['answer'] as Map<String, dynamic>;
    } catch (_) {
      return null; // no storage (tests) or an old format: ask again
    }
  }

  /// Saves a good answer. Errors are ignored: the cache is only a bonus.
  static Future<void> put(
    String kind,
    String barcode,
    Map<String, dynamic> request,
    Map<String, dynamic> answer,
  ) async {
    if (barcode.isEmpty) return; // photographed labels have no barcode
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _key(kind, barcode);
      await prefs.setString(
        key,
        jsonEncode({'request': jsonEncode(request), 'answer': answer}),
      );
      // Newest last; above the limit, the oldest one is removed.
      final index = prefs.getStringList(_indexKey) ?? [];
      index
        ..remove(key)
        ..add(key);
      while (index.length > maxEntries) {
        await prefs.remove(index.removeAt(0));
      }
      await prefs.setStringList(_indexKey, index);
    } catch (_) {}
  }

  static String _key(String kind, String barcode) => '$_prefix${kind}_$barcode';
}
