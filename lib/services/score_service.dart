import '../models/additive.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';
import 'additive_service.dart';
import 'nutri_score_service.dart';
import 'personal_score_service.dart';

/// Computes the 0-100 health score. Works 100% offline.
///
/// ┌──────────────────────── FOOD FORMULA ─────────────────────────┐
/// │ score = 0.6 × nutrition + 0.3 × additives + 0.1 × organic     │
/// │                                                               │
/// │ nutrition (0-100): from the Nutri-Score letter                │
/// │     A=100, B=80, C=55, D=30, E=10                             │
/// │     (no letter -> we compute it: nutri_score_service.dart)    │
/// │ additives (0-100): given by the WORST additive only           │
/// │     none/no risk=100, limited=75, moderate=40, high=0         │
/// │ organic (0 or 100): 100 if the product has an organic label   │
/// │                                                               │
/// │ Then a CEILING: good additives can't hide bad nutrition.      │
/// │     Nutri-Score C -> 55 max, D -> 35 max, E -> 20 max         │
/// │     high-risk additive -> 49 max                              │
/// │     no nutrition data at all -> 49 max                        │
/// │ The lowest ceiling wins.                                      │
/// └───────────────────────────────────────────────────────────────┘
///
/// Example 1: Nutri-Score B, one "limited" additive, not organic
///   0.6 × 80 + 0.3 × 75 + 0.1 × 0 = 48 + 22.5 + 0 = 70.5 -> 71 (Good)
/// Example 2: Nutri-Score D, no additive, not organic
///   0.6 × 30 + 0.3 × 100 + 0 = 48, but D is capped -> 35 (Poor)
class ScoreService {
  /// Main entry point: general score + "Your score" for this profile.
  static ScoreResult score(Product product, UserProfile? profile) {
    final base = _food(product);
    return PersonalScoreService.apply(base, product, profile);
  }

  // ---------------------------------------------------------------- FOOD

  static ScoreResult _food(Product p) {
    final additives =
        p.additivesTags.map(AdditiveService.instance.lookup).toList()
          ..sort((a, b) => b.risk.index.compareTo(a.risk.index)); // worst first

    final nutrition = nutritionPoints(p);
    final additivesPart = additivePoints(additives);
    final organicPart = p.isOrganic ? 100 : 0;

    double total = 0.6 * nutrition + 0.3 * additivesPart + 0.1 * organicPart;

    // The ceilings that apply to this product. We keep the lowest one,
    // and only remember it when it really lowered the score.
    final ceilings = <ScoreCap, int>{
      // Nothing known about nutrition: never "Good" by default.
      if (p.nutriscoreGrade == null && !p.nutriments.hasData)
        ScoreCap.missingData: 49
      else
        ScoreCap.nutrition: nutritionCeiling(nutrition),
      // One high-risk additive is enough to be "Poor" at best.
      if (additives.isNotEmpty && additives.first.risk == Risk.high)
        ScoreCap.additive: 49,
    };
    final lowest = ceilings.entries.reduce((a, b) => b.value < a.value ? b : a);
    final capped = total > lowest.value;
    if (capped) total = lowest.value.toDouble();

    return ScoreResult(
      general: total.round().clamp(0, 100),
      personal: total.round().clamp(0, 100),
      nutritionPart: nutrition,
      additivesPart: additivesPart,
      organic: p.isOrganic,
      cap: capped ? lowest.key : null,
      capValue: capped ? lowest.value : null,
      estimated: p.nutriscoreGrade == null,
      additives: additives,
    );
  }

  /// Nutrition points (0-100) from the Nutri-Score letter: the official one,
  /// or the one we compute from the label when it is missing.
  static int nutritionPoints(Product p) {
    const byGrade = {'a': 100, 'b': 80, 'c': 55, 'd': 30, 'e': 10};
    final grade = p.nutriscoreGrade ?? NutriScoreService.compute(p);
    return byGrade[grade] ?? 50; // nothing known: neutral value
  }

  /// Highest score allowed for these nutrition points. Uses the points
  /// (not the letter), so products without a letter follow the same rule:
  /// E = 10 points, D = 30, C = 55.
  static int nutritionCeiling(int points) {
    if (points <= 10) return 20; // like E: Bad
    if (points <= 30) return 35; // like D: Poor
    if (points <= 55) return 55; // like C: just Good
    return 100;
  }

  /// Additive points (0-100): only the worst additive counts.
  static int additivePoints(List<Additive> additives) {
    if (additives.isEmpty) return 100;
    final worst = additives
        .map((a) => a.risk)
        .reduce((a, b) => a.index > b.index ? a : b);
    const byRisk = {
      Risk.none: 100,
      Risk.limited: 75,
      Risk.moderate: 40,
      Risk.high: 0,
    };
    return byRisk[worst]!;
  }

  // ------------------------------------------------------- OCR / PHOTO

  /// Offline estimate from a photographed ingredient list: we only know
  /// the E-numbers written in the text, so nutrition is neutral (50)
  /// and the score can't go above 49 (missing data).
  static ScoreResult estimateFromText(String text, UserProfile? profile) {
    final codes = AdditiveService.instance.findENumbers(text);
    final product = Product(
      barcode: 'photo',
      name: '',
      ingredientsText: text,
      additivesTags: codes,
      labelsTags:
          RegExp(r'\b(bio|organic)\b', caseSensitive: false).hasMatch(text)
          ? ['en:organic']
          : [],
    );
    return score(product, profile).copyWith(estimated: true);
  }
}
