import '../models/additive.dart';
import '../models/nutriments.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';
import 'additive_service.dart';
import 'personal_score_service.dart';

/// Computes the 0-100 health score. Works 100% offline.
///
/// ┌──────────────────────── FOOD FORMULA ─────────────────────────┐
/// │ score = 0.6 × nutrition + 0.3 × additives + 0.1 × organic     │
/// │                                                               │
/// │ nutrition (0-100): from the Nutri-Score letter                │
/// │     A=100, B=80, C=55, D=30, E=10                             │
/// │     (no letter -> we estimate it from sugar, salt, fat…)      │
/// │ additives (0-100): given by the WORST additive only           │
/// │     none/no risk=100, limited=75, moderate=40, high=0         │
/// │     + a high-risk additive caps the final score at 49         │
/// │ organic (0 or 100): 100 if the product has an organic label   │
/// └───────────────────────────────────────────────────────────────┘
///
/// Example: Nutri-Score B, one "limited" additive, not organic
///   0.6 × 80 + 0.3 × 75 + 0.1 × 0 = 48 + 22.5 + 0 = 70.5 -> 71 (Good)
///
/// COSMETICS: the score comes from the worst ingredient (see below).
class ScoreService {
  /// Main entry point: general score + "Your score" for this profile.
  static ScoreResult score(Product product, UserProfile? profile) {
    final base = product.isCosmetic ? _cosmetic(product) : _food(product);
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

    // A single high-risk additive is enough to make a product "Poor" at best.
    final capped = additives.isNotEmpty && additives.first.risk == Risk.high;
    if (capped && total > 49) total = 49;

    return ScoreResult(
      general: total.round().clamp(0, 100),
      personal: total.round().clamp(0, 100),
      nutritionPart: nutrition,
      additivesPart: additivesPart,
      organic: p.isOrganic,
      cappedByAdditive: capped,
      estimated: p.nutriscoreGrade == null,
      additives: additives,
    );
  }

  /// Nutrition points (0-100) from the Nutri-Score letter.
  static int nutritionPoints(Product p) {
    const byGrade = {'a': 100, 'b': 80, 'c': 55, 'd': 30, 'e': 10};
    return byGrade[p.nutriscoreGrade] ?? estimateNutrition(p.nutriments);
  }

  /// When there is no Nutri-Score we start from 100 and remove points for
  /// too much sugar / saturated fat / salt / calories, and add a few for
  /// fiber, protein and fruits & vegetables. Thresholds are per 100 g and
  /// come from the UK "traffic light" labels.
  static int estimateNutrition(Nutriments n) {
    if (!n.hasData) return 50; // nothing known: neutral value
    var points = 100;
    final sugars = n.sugars ?? 0;
    final satFat = n.saturatedFat ?? 0;
    final salt = n.salt ?? 0;
    final kcal = n.energyKcal ?? 0;

    if (sugars > 22.5) {
      points -= 30;
    } else if (sugars > 10) {
      points -= 15;
    } else if (sugars > 5) {
      points -= 5;
    }
    if (satFat > 5) {
      points -= 25;
    } else if (satFat > 1.5) {
      points -= 10;
    }
    if (salt > 1.5) {
      points -= 25;
    } else if (salt > 0.3) {
      points -= 8;
    }
    if (kcal > 560) {
      points -= 15;
    } else if (kcal > 360) {
      points -= 8;
    }
    if ((n.fiber ?? 0) >= 3) points += 5;
    if ((n.proteins ?? 0) >= 8) points += 5;
    if ((n.fruitsVeg ?? 0) >= 40) points += 5;
    return points.clamp(0, 100);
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

  // ----------------------------------------------------------- COSMETICS

  /// Cosmetic score:
  ///  1. The worst ingredient gives the starting value:
  ///     no risky ingredient = 100, limited = 75, moderate = 45, high = 20
  ///  2. Each OTHER risky ingredient removes 3 points,
  ///     but we never leave the level of the worst ingredient
  ///     (e.g. a "moderate" product stays between 25 and 45).
  static ScoreResult _cosmetic(Product p) {
    final risks =
        AdditiveService.instance
            .findCosmeticRisks(p.ingredientsText)
            .where((a) => a.risk != Risk.none)
            .toList()
          ..sort((a, b) => b.risk.index.compareTo(a.risk.index));

    var score = 100;
    if (risks.isNotEmpty) {
      const start = {Risk.limited: 75, Risk.moderate: 45, Risk.high: 20};
      const floor = {Risk.limited: 50, Risk.moderate: 25, Risk.high: 0};
      final worst = risks.first.risk;
      score = start[worst]! - 3 * (risks.length - 1);
      if (score < floor[worst]!) score = floor[worst]!;
    }

    // Without an ingredient list we cannot judge: neutral, marked estimated.
    final noData = p.ingredientsText.trim().isEmpty;
    return ScoreResult(
      general: noData ? 50 : score,
      personal: noData ? 50 : score,
      estimated: noData,
      // Also keep "no risk" ingredients that matter for the profile (nuts).
      additives: AdditiveService.instance.findCosmeticRisks(p.ingredientsText)
        ..sort((a, b) => b.risk.index.compareTo(a.risk.index)),
    );
  }

  // ------------------------------------------------------- OCR / PHOTO

  /// Offline estimate from a photographed ingredient list: we only know
  /// the E-numbers written in the text, so nutrition is neutral (50).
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
