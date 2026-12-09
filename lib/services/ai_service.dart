import 'dart:async';
import 'dart:convert';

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

/// Gemini API (Google AI Studio) through simple HTTP calls.
///
/// - The key is read from the .env file (GEMINI_API_KEY), never hard-coded.
/// - We ask Gemini to ALWAYS answer with JSON only
///   (`responseMimeType: application/json` + the instructions below).
/// - Every method returns null when the AI can't be used (no key, offline,
///   error…). The screens then show "AI unavailable" and keep the local score.
class AiService {
  static String get _key => dotenv.maybeGet('GEMINI_API_KEY') ?? '';

  /// Main model. "flash-lite" answers in about 2 s; bigger models can take
  /// more than 30 s when Google's servers are busy.
  static String get _model =>
      dotenv.maybeGet('GEMINI_MODEL', fallback: 'gemini-3.5-flash-lite')!;

  /// Used automatically when the main model is overloaded or too slow.
  static const _fallbackModel = 'gemini-2.5-flash';

  static bool get isConfigured => _key.trim().isNotEmpty;

  static const _system = '''
You are ScanWise, a friendly nutrition and cosmetics assistant for users in Morocco.
Rules:
- Reply with ONE valid JSON object only. No markdown, no code fences, no text outside the JSON.
- Keep sentences short and simple (a teenager must understand).
- Never give medical diagnoses; suggest seeing a doctor for medical questions.
- NEVER give medication or treatment advice: no drug names, no doses, never tell someone to start, stop or change a treatment. If the user asks about medication or treatment, answer that you cannot advise on treatment and that they must ask their doctor or pharmacist.
- Always respect the user's allergies and health conditions: never suggest a food that contains one of their allergens.
- When suggesting products, prefer ones easy to find in Morocco (Marjane, Carrefour, BIM, Aswak Assalam), including Moroccan brands.''';

  // ---------------------------------------------------------- public API

  /// Explanation + healthier ideas for a scanned product.
  static Future<ProductInsight?> analyzeProduct(
    Product product,
    ScoreResult score,
    UserProfile? profile,
  ) async {
    final json = await _ask('''
${_context(product, score, profile)}

Task: explain this product's health score for this user and suggest healthier alternatives.
Return exactly this JSON shape:
{"summary": "2-3 sentences", "positives": ["max 3 short points"], "cautions": ["max 3 short points"], "alternatives": [{"name": "product type or brand", "why": "one short reason"}]}
Give 3 alternatives. ${_language()}''');
    return json == null ? null : ProductInsight.fromJson(json);
  }

  /// Answers a user question about a product (chat screen).
  static Future<String?> chat(
    Product product,
    ScoreResult score,
    UserProfile? profile,
    List<ChatMessage> history,
    String question,
  ) async {
    // The last messages give Gemini the context of the conversation.
    final previous = history
        .skip(history.length > 8 ? history.length - 8 : 0)
        .map((m) => '${m.fromUser ? 'User' : 'Assistant'}: ${m.text}')
        .join('\n');
    final json = await _ask('''
${_context(product, score, profile)}

Conversation so far:
$previous

User question: "$question"
Answer in 1 to 4 short sentences, using the product data and the user profile.
Return exactly: {"answer": "..."} ${_language()}''');
    return json?['answer']?.toString();
  }

  /// Analyzes an ingredient list read by OCR (product without barcode).
  static Future<IngredientAnalysis?> analyzeIngredients(
    String ingredientsText,
    UserProfile? profile,
  ) async {
    final json = await _ask('''
User profile: ${_profileText(profile)}
Ingredient list read from a photo (OCR, may contain mistakes):
"""${_cut(ingredientsText, 2500)}"""

Task: estimate a health score from 0 to 100 (75-100 excellent, 50-74 good, 25-49 poor, 0-24 bad), like the Yuka app, based on the ingredients only.
For each notable ingredient or additive give a risk: "none", "limited", "moderate" or "high".
Return exactly:
{"score": 0, "summary": "2 sentences", "ingredients": [{"name": "...", "risk": "none|limited|moderate|high", "reason": "short"}], "warnings": ["conflicts with the user profile, if any"]}
List at most 10 ingredients, the most important first. ${_language()}''');
    return json == null
        ? null
        : IngredientAnalysis.fromJson(
            json,
            SettingsService.instance.languageCode,
          );
  }

  /// Estimates the nutrition of a food that is not in our database
  /// nor in Open Food Facts. The screen marks it "Estimated by AI".
  static Future<FoodItem?> estimateFood(String name) async {
    final json = await _ask('''
Food typed by a user in Morocco: "$name"
Task: estimate typical nutrition values PER 100 g for this food as usually eaten (cooked if it is normally cooked).
If it is not a food or drink, return {"unknown": true}.
Return exactly:
{"name": "short food name", "kcal": 0, "protein": 0, "carbs": 0, "fat": 0, "fiber": 0, "sugar": 0, "salt": 0, "unit_g": null, "allergens": []}
"unit_g" = weight in grams of one usual piece/portion if it is eaten by pieces, else null.
"allergens" = only names from this list: gluten, crustaceans, eggs, fish, peanuts, soy, milk, nuts, celery, mustard, sesame, sulphites, lupin, molluscs.
${_language()} (only the "name" value is text)''');
    if (json == null || json['unknown'] == true || json['kcal'] is! num) {
      return null;
    }
    final lang = SettingsService.instance.languageCode;
    return FoodItem(
      id: 'ai-$name',
      names: {lang: json['name']?.toString() ?? name},
      per100g: FoodNutrients.fromJson(json),
      unitGrams: (json['unit_g'] as num?)?.toDouble(),
      allergens: List<String>.from(json['allergens'] ?? const []),
      source: FoodSource.ai,
    );
  }

  /// A 1-day meal plan (breakfast, lunch, snack, dinner) that matches
  /// the Gym targets and respects the user's allergies and conditions.
  /// A higher temperature gives a different plan at each "Regenerate".
  static Future<MealPlan?> generateMealPlan(
    NutritionTargets targets,
    UserProfile? profile,
  ) async {
    final json = await _ask(
      '''
User profile: ${_profileText(profile)}
Daily targets: ${targets.kcal.round()} kcal, protein ${targets.proteinG.round()} g, carbs ${targets.carbsG.round()} g, fat ${targets.fatG.round()} g.

Task: create a realistic 1-day meal plan with exactly 4 meals: breakfast, lunch, snack, dinner.
Rules:
- The total of the 4 meals must be within 5% of the daily targets (kcal and each macro).
- Prefer local Moroccan foods easy to buy in Morocco: msemen, harira, khobz (prefer whole wheat), lentils (adas), chickpeas, bissara, eggs, chicken, sardines, dates, amlou, raib, lben, olive oil, seasonal fruits and vegetables, couscous, tajines.
- Give each food with a quantity a person can measure (grams, pieces, spoons, bowls).
- NEVER include a food that contains one of the user's allergens, and respect every diet/condition (halal, vegetarian, diabetic: little sugar, hypertension: little salt, high cholesterol: little saturated fat…).
- No supplements, no medication.
Return exactly:
{"title": "short catchy title", "meals": [{"meal": "breakfast", "foods": ["2 eggs", "..."], "kcal": 0, "protein": 0, "carbs": 0, "fat": 0}]}
The "meal" values must be exactly: breakfast, lunch, snack, dinner (in English). ${_language()} (title and foods only)''',
      temperature: 0.9,
    );
    if (json == null) return null;
    final plan = MealPlan.fromJson(json);
    return plan.meals.isEmpty ? null : plan;
  }

  // -------------------------------------------------------------- helpers

  /// Sends the prompt to Gemini and returns the decoded JSON (or null).
  /// [temperature]: 0 = always the same answer, 1 = more creative.
  static Future<Map<String, dynamic>?> _ask(
    String prompt, {
    double temperature = 0.4,
  }) async {
    if (!isConfigured) return null;
    // Main model first; if it is busy or too slow, the fallback model.
    // (A Set removes the duplicate if both names are the same.)
    for (final model in {_model, _fallbackModel}) {
      try {
        final response = await _post(model, prompt, temperature);
        if (response.statusCode == 200) return _readJson(response);
        // 429 = too many requests, 5xx = server overloaded:
        // worth trying the other model. Other errors: give up.
        if (response.statusCode != 429 && response.statusCode < 500) {
          return null;
        }
      } on TimeoutException {
        // Too slow (more than 25 s): try the other model.
      } catch (_) {
        return null; // offline, bad JSON… -> "AI unavailable"
      }
    }
    return null;
  }

  /// One HTTP call to Gemini's generateContent.
  static Future<http.Response> _post(
    String model,
    String prompt,
    double temperature,
  ) {
    return http
        .post(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
          ),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': _key},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _system},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
            'generationConfig': {
              'responseMimeType': 'application/json', // forces JSON output
              'temperature': temperature,
            },
          }),
        )
        .timeout(const Duration(seconds: 25));
  }

  /// The text is in candidates[0].content.parts[].text
  static Map<String, dynamic>? _readJson(http.Response response) {
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final parts = data['candidates'][0]['content']['parts'] as List;
    final text = parts
        .where((p) => p['thought'] != true) // skip "thinking" parts
        .map((p) => p['text'] ?? '')
        .join();
    return _parseJson(text);
  }

  /// Extra safety: removes ```json fences and keeps only the {...} part.
  static Map<String, dynamic>? _parseJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end <= start) return null;
    return jsonDecode(text.substring(start, end + 1)) as Map<String, dynamic>;
  }

  /// Product + score + profile, as compact text for the prompt.
  static String _context(Product p, ScoreResult s, UserProfile? profile) {
    final n = p.nutriments;
    final data = {
      'type': p.isCosmetic ? 'cosmetic' : 'food',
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
      'additives_or_risky_ingredients': s.additives
          .map((a) => '${a.name} (${a.risk.name} risk)')
          .toList(),
      'allergens': p.allergensTags,
      'organic': p.isOrganic,
      'ingredients': _cut(p.ingredientsText, 1500),
      'general_score': s.general,
      'personal_score': s.personal,
      'profile_conflicts': s.conflicts.map((c) => c.type.name).toList(),
    };
    return 'Product data: ${jsonEncode(data)}\nUser profile: ${_profileText(profile)}';
  }

  /// Builds the "user profile" sentence used in the prompts.
  static String _profileText(UserProfile? profile) {
    if (profile == null || !profile.hasPersonalRules) {
      return 'no special diet, no known allergy';
    }
    final diets = profile.tags.map((t) => t.name).join(', ');
    final allergies = [
      ...profile.allergies.map((a) => a.name),
      ...profile.otherAllergies,
    ].join(', ');
    return 'diets/conditions: ${diets.isEmpty ? 'none' : diets}; '
        'ALLERGIES (must be avoided): ${allergies.isEmpty ? 'none' : allergies}';
  }

  static String _language() {
    switch (SettingsService.instance.languageCode) {
      case 'ar':
        return 'Write all text values in Arabic.';
      case 'en':
        return 'Write all text values in English.';
      default:
        return 'Write all text values in French.';
    }
  }

  static String _cut(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max)}…';
}
