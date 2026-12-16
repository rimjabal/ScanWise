import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/ai_results.dart';
import '../models/food_item.dart';
import '../models/meal_plan.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';
import 'nutrition_calc_service.dart';
import 'settings_service.dart';

/// Client of the ScanWise AI server (folder server/ of the project).
///
/// - The server runs on a machine of the team: an open-source model that
///   answers ONLY from a validated knowledge base, with its sources.
///   No data goes to an external AI service (cahier, objective O5).
/// - Its address is RAG_SERVER_URL in .env (never hard-coded), plus an
///   optional shared key RAG_SERVER_KEY.
/// - We send only what the server needs: diseases, allergies, diets,
///   language and the product. Never the user's name, email or id.
/// - Scores and allergy alerts are computed on the phone, never here.
/// - Every method returns null when the server can't be used (no URL,
///   offline, too slow, error…). The screens then show "AI unavailable"
///   and keep everything computed locally (BF23).
class AiService {
  static String get _url => (dotenv.maybeGet('RAG_SERVER_URL') ?? '')
      .trim()
      .replaceAll(RegExp(r'/+$'), '');
  static String get _key => (dotenv.maybeGet('RAG_SERVER_KEY') ?? '').trim();

  static bool get isConfigured => _url.isNotEmpty;

  /// The HTTP client. Tests replace it with a fake one (MockClient).
  @visibleForTesting
  static http.Client client = http.Client();

  /// Tests make every wait shorter (null = the normal waits below).
  @visibleForTesting
  static Duration? timeoutOverride;

  // A local model is slower than a cloud API: we wait longer than before.
  static const _explainTimeout = Duration(seconds: 45);
  static const _chatTimeout = Duration(seconds: 60);

  // ---------------------------------------------------------- public API

  /// Explanation + healthier ideas for a scanned product.
  /// Two calls at the same time: /explain and /alternatives.
  static Future<ProductInsight?> analyzeProduct(
    Product product,
    ScoreResult score,
    UserProfile? profile,
  ) async {
    final body = {
      'profile': profileJson(profile),
      'product': productJson(product, score),
    };
    final answers = await Future.wait([
      _post('/explain', body, _explainTimeout),
      _post('/alternatives', body, _explainTimeout),
    ]);
    final explain = answers[0];
    if (explain == null) return null;
    return ProductInsight.fromJson(explain, ideas: answers[1]);
  }

  /// Answers a nutrition question. [product] is optional context
  /// (the chat can be opened from a product page or on its own).
  static Future<ChatReply?> chat(
    Product? product,
    ScoreResult? score,
    UserProfile? profile,
    List<ChatMessage> history,
    String question,
  ) async {
    // The last messages give the server the context of the conversation.
    final recent = history.skip(history.length > 6 ? history.length - 6 : 0);
    final json = await _post('/chat', {
      'profile': profileJson(profile),
      'question': question,
      'history': [
        for (final m in recent)
          {'role': m.fromUser ? 'user' : 'assistant', 'text': m.text},
      ],
      if (product != null) 'product': productJson(product, score),
    }, _chatTimeout);
    if (json == null) return null;
    return ChatReply(
      json['text']?.toString() ?? '',
      sources: AiSource.listFrom(json['sources']),
    );
  }

  /// Explains an ingredient list read by OCR (product without barcode).
  /// The estimated score is computed on the phone (ScoreService).
  static Future<IngredientAnalysis?> analyzeIngredients(
    String ingredientsText,
    UserProfile? profile,
  ) async {
    final json = await _post('/explain', {
      'profile': profileJson(profile),
      'product': {'ingredients': _cut(ingredientsText, 3000)},
    }, _explainTimeout);
    return json == null ? null : IngredientAnalysis.fromJson(json);
  }

  /// The AI no longer invents nutrition values: food values come only
  /// from our foods.json table and Open Food Facts (answers must come from
  /// validated data). Kept so that the public API stays the same.
  static Future<FoodItem?> estimateFood(String name) async => null;

  /// A 1-day meal plan (breakfast, lunch, snack, dinner) for the daily
  /// targets, respecting the user's diseases, diets and allergies.
  /// When the server gives no plan, the result has no meals and its
  /// [MealPlan.notice] explains why.
  static Future<MealPlan?> generateMealPlan(
    NutritionTargets targets,
    UserProfile? profile,
  ) async {
    final json = await _post('/meal-plan', {
      'profile': profileJson(profile),
      'targets': {
        'kcal': targets.kcal,
        'protein': targets.proteinG,
        'carbs': targets.carbsG,
        'fat': targets.fatG,
      },
    }, _chatTimeout);
    if (json == null) return null;
    if (json['status'] != 'ok') {
      return MealPlan(
        title: '',
        meals: const [],
        notice: json['text']?.toString() ?? '',
      );
    }
    return MealPlan.fromJson(json);
  }

  // ----------------------------------------------- what we send (privacy)

  /// The health profile, WITHOUT name, email or id.
  @visibleForTesting
  static Map<String, dynamic> profileJson(UserProfile? profile) {
    const diseases = {
      DietTag.diabetic: 'diabetes',
      DietTag.hypertension: 'hypertension',
      DietTag.highCholesterol: 'cholesterol',
    };
    final tags = profile?.tags ?? const <DietTag>{};
    return {
      'diseases': [
        for (final t in tags)
          if (diseases[t] != null) diseases[t],
      ],
      // The other tags are diets: "halal", "gluten_free"…
      'diets': [
        for (final t in tags)
          if (diseases[t] == null) t.column,
      ],
      'allergies': [
        ...?profile?.allergies.map((a) => a.name),
        ...?profile?.otherAllergies,
      ],
      'language': SettingsService.instance.languageCode,
    };
  }

  /// The product + the scores computed on the phone.
  @visibleForTesting
  static Map<String, dynamic> productJson(Product p, ScoreResult? s) {
    final n = p.nutriments;
    return {
      'name': p.name,
      'brand': p.brand,
      'category': p.categoryName,
      'nutriscore': p.nutriscoreGrade,
      'per_100g': {
        'kcal': n.energyKcal,
        'sugars_g': n.sugars,
        'salt_g': n.salt,
        'saturated_fat_g': n.saturatedFat,
        'fiber_g': n.fiber,
        'protein_g': n.proteins,
      },
      'additives': [
        for (final a in s?.additives ?? const []) '${a.name} (${a.risk.name})',
      ],
      'allergens': p.allergensTags,
      'ingredients': _cut(p.ingredientsText, 1500),
      'general_score': ?s?.general,
      'personal_score': ?s?.personal,
      'conflicts': [for (final c in s?.conflicts ?? const []) c.type.name],
    };
  }

  // -------------------------------------------------------------- helpers

  /// One POST to the server. Returns the decoded JSON, or null when the
  /// AI can't be used (no URL, offline, too slow, HTTP error, bad JSON).
  static Future<Map<String, dynamic>?> _post(
    String path,
    Map<String, dynamic> body,
    Duration timeout,
  ) async {
    if (!isConfigured) return null;
    try {
      final response = await client
          .post(
            Uri.parse('$_url$path'),
            headers: {
              'Content-Type': 'application/json',
              if (_key.isNotEmpty) 'X-API-Key': _key,
            },
            body: jsonEncode(body),
          )
          .timeout(timeoutOverride ?? timeout);
      if (response.statusCode != 200) return null; // 503 = model down
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map<String, dynamic> ? json : null;
    } catch (_) {
      return null; // offline, timeout, bad JSON… -> "AI unavailable"
    }
  }

  static String _cut(String text, int max) =>
      text.length <= max ? text : text.substring(0, max);
}
