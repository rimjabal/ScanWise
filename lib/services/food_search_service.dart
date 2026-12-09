import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/food_item.dart';
import 'ai_service.dart';

/// What the user typed, split into a food name and a quantity.
/// "2 eggs" -> name "eggs", count 2 · "150 g riz" -> name "riz", grams 150
class FoodQuery {
  final String name;
  final double? grams; // "150 g"
  final double? count; // "2" (pieces)
  const FoodQuery(this.name, {this.grams, this.count});
}

/// The answer of a search: the best food + other close matches.
class FoodSearchResult {
  final FoodItem food;
  final List<FoodItem> otherMatches;
  const FoodSearchResult(this.food, {this.otherMatches = const []});
}

/// "Type eggs -> see carbs and protein". Sources, in this order:
///  1. our local file assets/data/foods.json (instant, offline)
///  2. Open Food Facts text search (online)
///  3. a Gemini estimate (online, shown as "Estimated by AI")
class FoodSearchService {
  static List<FoodItem>? _local;

  /// Loads assets/data/foods.json once.
  static Future<List<FoodItem>> localFoods() async {
    if (_local != null) return _local!;
    final raw = await rootBundle.loadString('assets/data/foods.json');
    _local = (jsonDecode(raw) as List)
        .map((j) => FoodItem.fromJson(j as Map<String, dynamic>))
        .toList();
    return _local!;
  }

  /// Full search. Returns null when nothing was found anywhere.
  static Future<FoodSearchResult?> search(String name, String lang) async {
    final local = await searchLocal(name);
    if (local.isNotEmpty) {
      return FoodSearchResult(
        local.first,
        otherMatches: local.skip(1).toList(),
      );
    }
    final off = await _searchOpenFoodFacts(name, lang);
    if (off != null) return FoodSearchResult(off);
    final ai = await AiService.estimateFood(name);
    if (ai != null) return FoodSearchResult(ai);
    return null;
  }

  // ---------------------------------------------------------- quantity

  /// Splits "2 eggs", "150g riz", "riz 150 g", "٢ بيض" into name + quantity.
  static FoodQuery parseQuery(String input) {
    var text = _westernDigits(input.trim().toLowerCase());
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|grammes?|grams?|ml|غ|غرام|كلغ)?(?![\p{L}\d])',
      unicode: true,
    ).firstMatch(text);
    if (match == null) return FoodQuery(text);

    final number = double.parse(match.group(1)!.replaceAll(',', '.'));
    final unit = match.group(2);
    text = text.replaceRange(match.start, match.end, ' ').trim();
    text = text.replaceAll(RegExp(r'\s+'), ' ');

    if (unit == null) return FoodQuery(text, count: number);
    final isKilo = unit == 'kg' || unit == 'كلغ';
    return FoodQuery(text, grams: isKilo ? number * 1000 : number);
  }

  /// "٢٥٠" (Arabic-Indic digits) -> "250".
  static String _westernDigits(String s) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    return s.split('').map((c) {
      final i = arabic.indexOf(c);
      return i == -1 ? c : '$i';
    }).join();
  }

  // ------------------------------------------------------------- local

  /// Local foods matching the name, best first.
  /// Points: same name 100 · name starts with it 80 · a word starts
  /// with it 60 · contains it 40. All names (EN/FR/AR) + aliases count.
  static Future<List<FoodItem>> searchLocal(String name) async {
    final query = normalize(name);
    if (query.length < 2) return [];
    final foods = await localFoods();

    final scored = <FoodItem, int>{};
    for (final food in foods) {
      var best = 0;
      for (final candidate in [...food.names.values, ...food.aliases]) {
        final c = normalize(candidate);
        var points = 0;
        if (c == query || c == _singular(query)) {
          points = 100;
        } else if (c.startsWith(query)) {
          points = 80;
        } else if (c.split(' ').any((w) => w.startsWith(query))) {
          points = 60;
        } else if (c.contains(query)) {
          points = 40;
        }
        if (points > best) best = points;
      }
      if (best > 0) scored[food] = best;
    }
    final sorted = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    return sorted.take(6).toList();
  }

  /// Lowercase, no accents, no Arabic vowel marks: "Œufs" -> "oeufs",
  /// "أَرز" -> "ارز". Makes the search forgiving.
  static String normalize(String s) {
    const from = 'àâäáãéèêëíìîïóòôöõúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    var out = s.toLowerCase().replaceAll('œ', 'oe').replaceAll('æ', 'ae');
    for (var i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    out = out
        .replaceAll(RegExp('[ً-ْ]'), '') // Arabic vowel marks
        .replaceAll(RegExp('[أإآ]'), 'ا');
    return out.replaceAll(RegExp(r"[^\p{L}\d ]", unicode: true), ' ').trim();
  }

  /// "eggs" -> "egg", "oeufs" -> "oeuf" (simple plural removal).
  static String _singular(String s) =>
      s.length > 3 && (s.endsWith('s') || s.endsWith('x'))
      ? s.substring(0, s.length - 1)
      : s;

  // --------------------------------------------------- Open Food Facts

  static Future<FoodItem?> _searchOpenFoodFacts(
    String name,
    String lang,
  ) async {
    try {
      final url = Uri.https('world.openfoodfacts.org', '/cgi/search.pl', {
        'search_terms': name,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '10',
        'fields':
            'code,product_name,product_name_$lang,nutriments,allergens_tags',
      });
      final response = await http
          .get(
            url,
            headers: {'User-Agent': 'ScanWise/1.0 (university lab project)'},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final products = (jsonDecode(response.body)['products'] as List?) ?? [];
      for (final p in products) {
        final n = (p['nutriments'] ?? {}) as Map;
        final kcal = n['energy-kcal_100g'];
        if (kcal is! num) continue; // skip products without nutrition data
        double v(String key) => (n[key] as num?)?.toDouble() ?? 0;
        final title = (p['product_name_$lang'] ?? p['product_name'] ?? name)
            .toString();
        return FoodItem(
          id: 'off-${p['code']}',
          names: {lang: title.isEmpty ? name : title},
          per100g: FoodNutrients(
            kcal: kcal.toDouble(),
            protein: v('proteins_100g'),
            carbs: v('carbohydrates_100g'),
            fat: v('fat_100g'),
            fiber: v('fiber_100g'),
            sugar: v('sugars_100g'),
            salt: v('salt_100g'),
          ),
          allergens: [
            for (final tag in (p['allergens_tags'] as List? ?? []))
              _allergenFromTag(tag.toString()),
          ].whereType<String>().toList(),
          source: FoodSource.openFoodFacts,
        );
      }
    } catch (_) {
      // offline: try the next source
    }
    return null;
  }

  /// "en:soybeans" -> "soy" (our Allergen names).
  static String? _allergenFromTag(String tag) {
    const map = {
      'en:gluten': 'gluten',
      'en:crustaceans': 'crustaceans',
      'en:eggs': 'eggs',
      'en:fish': 'fish',
      'en:peanuts': 'peanuts',
      'en:soybeans': 'soy',
      'en:milk': 'milk',
      'en:nuts': 'nuts',
      'en:celery': 'celery',
      'en:mustard': 'mustard',
      'en:sesame-seeds': 'sesame',
      'en:sulphur-dioxide-and-sulphites': 'sulphites',
      'en:lupin': 'lupin',
      'en:molluscs': 'molluscs',
    };
    return map[tag];
  }
}
