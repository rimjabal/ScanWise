import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product.dart';
import 'score_service.dart';

/// Talks to the free Open Food Facts API (no key).
/// Docs: https://openfoodfacts.github.io/openfoodfacts-server/api/
class FoodApiService {
  static const _food = 'https://world.openfoodfacts.org';

  // Open Food Facts asks every app to send a User-Agent with its name.
  static const _headers = {
    'User-Agent': 'ScanWise/1.0 (university lab project)',
  };

  // Only ask for the fields we use: the answer is much smaller and faster.
  static const _fields =
      'code,product_name,product_name_fr,product_name_en,'
      'brands,image_front_url,image_url,ingredients_text,ingredients_text_fr,'
      'ingredients_text_en,nutriments,nutriscore_grade,additives_tags,'
      'labels_tags,categories_tags,allergens_tags,traces_tags,ingredients_analysis_tags,'
      'countries_tags';

  // Alternatives already found, by barcode and language. Open Food Facts
  // limits how often its search can be called: asking again for the same
  // product (scrolling back, opening it twice) would be refused.
  static final _alternatives = <String, List<Product>>{};

  /// Looks for a barcode in Open Food Facts.
  /// Returns null if the product doesn't exist.
  /// Throws an exception if there is no internet.
  static Future<Product?> fetchProduct(
    String barcode, {
    String lang = 'fr',
  }) async {
    final url = Uri.parse(
      '$_food/api/v2/product/$barcode.json?fields=$_fields',
    );
    final response = await http
        .get(url, headers: _headers)
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    // status = 1 means "product found".
    if (body['status'] != 1 || body['product'] == null) return null;
    return Product.fromApi(body['product'], lang: lang);
  }

  /// Healthier alternatives: same category, better general score.
  ///
  /// 1. We search the most specific category, products sold in Morocco first.
  /// 2. If we find less than 3, we also search worldwide.
  /// 3. We compute OUR score for each one and keep the better ones.
  ///
  /// The result is kept in memory, so the same product is searched once.
  /// Throws an exception if Open Food Facts can't answer (no internet, too
  /// many searches): a failure must not look like "no better product".
  static Future<List<Product>> searchAlternatives(
    Product product, {
    String lang = 'fr',
  }) async {
    final key = '${product.barcode}/$lang';
    final saved = _alternatives[key];
    if (saved != null) return saved;

    final category = product.mainCategory;
    if (category == null) return [];
    final currentScore = ScoreService.score(product, null).general;

    final results = <String, Product>{};
    for (final country in ['en:morocco', null]) {
      List<Product> found;
      try {
        found = await _search(category, country, lang);
      } catch (_) {
        // The worldwide search failed but Morocco gave some: keep those.
        if (results.isEmpty) rethrow;
        break;
      }
      for (final p in found) {
        if (p.barcode != product.barcode && p.name.isNotEmpty) {
          results.putIfAbsent(p.barcode, () => p);
        }
      }
      if (results.length >= 3) break;
    }

    // Compute our score once per product.
    final scores = {
      for (final p in results.values)
        p.barcode: ScoreService.score(p, null).general,
    };
    final better = results.values
        .where((p) => scores[p.barcode]! > currentScore)
        .toList();
    // Best score first; at equal score, products sold in Morocco first.
    better.sort((a, b) {
      final diff = scores[b.barcode]! - scores[a.barcode]!;
      if (diff != 0) return diff;
      return (b.isSoldInMorocco ? 1 : 0) - (a.isSoldInMorocco ? 1 : 0);
    });
    return _alternatives[key] = better.take(8).toList();
  }

  static Future<List<Product>> _search(
    String category,
    String? country,
    String lang,
  ) async {
    final params = {
      'categories_tags': category,
      // "?country": the key is only added when country is not null.
      'countries_tags': ?country,
      'fields': _fields,
      'page_size': '30',
      'sort_by': 'popularity_key',
    };
    final url = Uri.parse('$_food/api/v2/search')
        .replace(queryParameters: params);
    final response = await http
        .get(url, headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final list = (body['products'] as List?) ?? [];
    return list.map((json) => Product.fromApi(json, lang: lang)).toList();
  }
}
