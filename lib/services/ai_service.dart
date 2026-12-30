import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/additive.dart';
import '../models/ai_results.dart';
import '../models/food_item.dart';
import '../models/meal_plan.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';
import 'ai_cache_service.dart';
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
  // .env not loaded (tests) = no server: never an exception.
  static String _env(String name) =>
      dotenv.isInitialized ? (dotenv.maybeGet(name) ?? '').trim() : '';
  static String get _url =>
      _env('RAG_SERVER_URL').replaceAll(RegExp(r'/+$'), '');
  static String get _key => _env('RAG_SERVER_KEY');

  static bool get isConfigured => _url.isNotEmpty;

  /// The HTTP client. Tests replace it with a fake one (MockClient).
  @visibleForTesting
  static http.Client client = http.Client();

  /// Tests make every wait shorter (null = the normal waits below).
  @visibleForTesting
  static Duration? timeoutOverride;

  // A local model is slower than a cloud API: we wait longer than before.
  static const _explainTimeout = Duration(seconds: 60);
  static const _chatTimeout = Duration(seconds: 90);

  // ---------------------------------------------------------- public API

  /// The AI explanation of a scanned product (POST /explain).
  /// Asked once more if the first try fails (a network blip, the model
  /// still loading): the explanation is the main AI feature of the app.
  /// A good answer is saved on the phone and reused next time.
  static Future<ProductInsight?> analyzeProduct(
    Product product,
    ScoreResult score,
    UserProfile? profile,
  ) async {
    final body = {
      'profile': profileJson(profile),
      'product': productJson(product, score),
    };
    final saved = await AiCacheService.get('explain', product.barcode, body);
    if (saved != null) return ProductInsight.fromJson(saved);

    final explain =
        await _post('/explain', body, _explainTimeout) ??
        await _post('/explain', body, _explainTimeout);
    if (explain == null) return null;
    // Only a real analysis is kept: a "no source" may work next time.
    if (explain['status'] == 'ok') {
      await AiCacheService.put('explain', product.barcode, body, explain);
    }
    return ProductInsight.fromJson(explain);
  }

  /// Healthier food ideas for a product (POST /alternatives), with their
  /// sources. Empty when the server has no safe idea; null when it can't
  /// be reached.
  static Future<AiIdeas?> alternativeIdeas(
    Product product,
    ScoreResult score,
    UserProfile? profile,
  ) async {
    final body = {
      'profile': profileJson(profile),
      'product': productJson(product, score),
    };
    final saved = await AiCacheService.get('ideas', product.barcode, body);
    if (saved != null) return AiIdeas.fromJson(saved);

    final json = await _post('/alternatives', body, _explainTimeout);
    if (json == null) return null;
    if (json['status'] == 'ok') {
      await AiCacheService.put('ideas', product.barcode, body, json);
    }
    return AiIdeas.fromJson(json);
  }

  /// Answers a nutrition question. [product] is optional context
  /// (the chat can be opened from a product page or on its own).
  static Future<ChatReply?> chat(
    Product? product,
    ScoreResult? score,
    UserProfile? profile,
    List<ChatMessage> history,
    String question, {
    List<Map<String, dynamic>> scanned = const [],
  }) async {
    // The last messages give the server the context of the conversation.
    final recent = history.skip(history.length > 6 ? history.length - 6 : 0);
    final json = await _post('/chat', {
      'profile': profileJson(profile),
      'question': question,
      'history': [
        for (final m in recent)
          {
            'role': m.fromUser ? 'user' : 'assistant',
            'text': _cut(m.text, 2000),
          },
      ],
      // Product chat: answers about this product only.
      if (product != null) 'product': productJson(product, score),
      // General chat: the user's recent scans and their chats.
      if (product == null && scanned.isNotEmpty) 'scanned': scanned,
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
      // The portion: the server turns it into grams of sugar / salt per
      // portion and the share of the WHO daily limits.
      'serving_size': _cut(p.servingSize, 100),
      'serving_g': ?p.servingGrams,
      'per_100g': {
        'kcal': n.energyKcal,
        'carbohydrates_g': n.carbohydrates,
        'sugars_g': n.sugars,
        'salt_g': n.salt,
        'fat_g': n.fat,
        'saturated_fat_g': n.saturatedFat,
        'fiber_g': n.fiber,
        'protein_g': n.proteins,
      },
      'additives': [
        // Typed list: with an untyped `const []`, `a` was dynamic and
        // `risk.name` (an enum extension) crashed on every product with
        // additives, before the request was even sent.
        for (final Additive a in s?.additives ?? const <Additive>[])
          '${a.name} (${a.risk.name})',
      ],
      'allergens': p.allergensTags,
      'ingredients': _cut(p.ingredientsText, 1500),
      'general_score': ?s?.general,
      'personal_score': ?s?.personal,
      // Everything the app's rules found bad for this user: conflicts AND
      // score penalties ("sugar", "saltModerate"…). The server only lets the AI
      // call a value "high" when it is in this list.
      'conflicts': [
        for (final note in s?.notes ?? const <ProfileNote>[])
          if (note.isConflict || note.delta < 0) note.type.name,
      ],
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
