import '../models/additive.dart';
import '../models/allergen.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';

/// Turns the general score into "Your score" using the user's profile.
///
/// Each condition has its own function below, with its threshold and
/// where the threshold comes from. All nutrient values are per 100 g.
///
/// The project covers three diseases only (cahier des charges, 4.1):
/// type 2 diabetes, hypertension and high cholesterol, plus the diets
/// (vegetarian, vegan, halal, gluten-free, lactose-free).
///
/// Two kinds of notes (see NoteKind):
///  - conflict   -> red banner, "Your score" capped at 15
///  - adjustment -> points added or removed
///
/// Allergies are stronger than everything else: if the product CONTAINS
/// one of the user's allergens, "Your score" is forced to 0.
///
/// This is general information, not medical advice: the screens always
/// show "Not medical advice — consult a doctor" next to these warnings.
class PersonalScoreService {
  static const conflictCap = 15;

  static ScoreResult apply(
    ScoreResult base,
    Product product,
    UserProfile? profile,
  ) {
    if (profile == null || !profile.hasPersonalRules) return base;

    final notes = _Notes();
    final f = _Facts(product, base.additives);
    final has = profile.has;

    // Diets
    if (has(DietTag.glutenFree)) _glutenFree(f, notes);
    if (has(DietTag.lactoseIntolerant)) _lactose(f, notes);
    if (has(DietTag.halal)) _halal(f, notes);
    if (has(DietTag.vegetarian) || has(DietTag.vegan)) _vegetarian(f, notes);
    if (has(DietTag.vegan)) _vegan(f, notes);
    // The three diseases
    if (has(DietTag.diabetic)) _diabetic(f, notes);
    if (has(DietTag.hypertension)) _hypertension(f, notes);
    if (has(DietTag.highCholesterol)) _highCholesterol(f, notes);

    final allergies = checkAllergies(product, profile);

    var personal = base.general;
    for (final note in notes.list) {
      personal += note.delta;
    }
    personal = personal.clamp(0, 100);
    if (notes.list.any((n) => n.isConflict) && personal > conflictCap) {
      personal = conflictCap;
    }
    // An allergen in the ingredients = never eat it: score 0.
    if (allergies.contains.isNotEmpty) personal = 0;

    return base.copyWith(
      personal: personal,
      notes: notes.list,
      allergyContains: allergies.contains,
      allergyTraces: allergies.traces,
    );
  }

  // ===================================================== ALLERGIES

  /// Looks for the user's allergies in 3 places:
  ///  1. allergens_tags of Open Food Facts           -> contains
  ///  2. the ingredient list (keywords FR/EN/AR)      -> contains
  ///  3. traces_tags + the "may contain…" sentence    -> traces
  ///
  /// The ingredient text is cut in two at "peut contenir" / "may contain":
  /// a word AFTER it is only a trace, not a real ingredient.
  static AllergyCheck checkAllergies(Product p, UserProfile profile) {
    final text = p.ingredientsText.toLowerCase();
    final cut = _mayContain.firstMatch(text);
    final mainText = cut == null ? text : text.substring(0, cut.start);
    final tracesText = cut == null ? '' : text.substring(cut.start);

    final contains = <String>[];
    final traces = <String>[];

    for (final a in profile.allergies) {
      final inIngredients =
          p.allergensTags.contains(a.offTag) ||
          _containsWord(mainText, a.keywords) ||
          // Sulphites are often only written as E220…E228.
          (a == Allergen.sulphites && _sulphiteAdditive(p));
      if (inIngredients) {
        contains.add(a.name);
      } else if (p.tracesTags.contains(a.offTag) ||
          _containsWord(tracesText, a.keywords)) {
        traces.add(a.name);
      }
    }
    // The user's own allergies ("kiwi"): keyword search only.
    for (final custom in profile.otherAllergies) {
      final word = custom.toLowerCase().trim();
      if (word.isEmpty) continue;
      if (_containsWord(mainText, [word])) {
        contains.add(custom);
      } else if (_containsWord(tracesText, [word])) {
        traces.add(custom);
      }
    }
    return AllergyCheck(contains, traces);
  }

  static final _mayContain = RegExp(
    r'(peut contenir|peut aussi contenir|traces? éventuelles?|may contain|'
    r'can contain|قد يحتوي)',
  );

  static bool _sulphiteAdditive(Product p) => [
    'e220',
    'e221',
    'e222',
    'e223',
    'e224',
    'e225',
    'e226',
    'e227',
    'e228',
  ].any((code) => _hasAdditive(p, code));

  // ============================================ HEALTH CONDITIONS

  /// HYPERTENSION (high blood pressure) — salt.
  /// - WHO: adults should eat less than 5 g of salt per day.
  /// - "High in salt" label threshold (UK FSA): more than 1.5 g of salt
  ///   per 100 g = 30% of the WHO daily maximum       -> conflict.
  /// - Above the "low in salt" threshold (UK FSA): more than 0.3 g per
  ///   100 g                                          -> -10 points.
  /// - Additives that add sodium (EFSA: nitrites, glutamate, benzoate,
  ///   phosphates, carbonates…)                       -> -5 points.
  static void _hypertension(_Facts f, _Notes notes) {
    final salt = f.p.nutriments.salt;
    if (salt != null && salt > 1.5) {
      notes.conflict(NoteType.saltVeryHigh);
    } else if (salt != null && salt > 0.3) {
      notes.adjust(NoteType.saltModerate, -10);
    }
    const sodiumAdditives = [
      'e250',
      'e251',
      'e621',
      'e211',
      'e331',
      'e339',
      'e450',
      'e452',
      'e500',
    ];
    if (sodiumAdditives.any((code) => _hasAdditive(f.p, code))) {
      notes.adjust(NoteType.sodiumAdditive, -5);
    }
  }

  /// HIGH CHOLESTEROL — saturated fat and trans fat.
  /// - WHO: less than 10% of daily energy from saturated fat.
  /// - "High in saturated fat" threshold (UK FSA): more than 5 g per
  ///   100 g                                         -> conflict.
  /// - Above the "low" threshold (UK FSA): more than 1.5 g per 100 g
  ///                                                 -> -15 points.
  /// - WHO (REPLACE programme): industrial trans fats should be
  ///   eliminated; they raise LDL ("bad") cholesterol. Their main source
  ///   is partially hydrogenated oil                  -> conflict.
  static void _highCholesterol(_Facts f, _Notes notes) {
    final satFat = f.p.nutriments.saturatedFat;
    if (satFat != null && satFat > 5) {
      notes.conflict(NoteType.saturatedFat);
    } else if (satFat != null && satFat > 1.5) {
      notes.adjust(NoteType.saturatedFatModerate, -15);
    }
    if (_containsWord(f.text, _hydrogenated)) {
      notes.conflict(NoteType.transFat);
    }
  }

  /// DIABETES — sugar.
  /// WHO: free sugars below 10% of daily energy. "High in sugar"
  /// threshold (UK FSA): 22.5 g/100 g -> conflict. "Low": 5 g/100 g.
  /// In between: -25 points from 10 g, -10 points from 5 g.
  static void _diabetic(_Facts f, _Notes notes) {
    final s = f.p.nutriments.sugars;
    if (s == null) return;
    if (s >= 22.5) {
      notes.conflict(NoteType.sugarVeryHigh);
    } else if (s >= 10) {
      notes.adjust(NoteType.sugar, -25);
    } else if (s >= 5) {
      notes.adjust(NoteType.sugar, -10);
    }
  }

  // ======================================================== DIETS

  static void _glutenFree(_Facts f, _Notes notes) {
    if (f.allergen('gluten')) notes.conflict(NoteType.gluten);
  }

  static void _lactose(_Facts f, _Notes notes) {
    if (f.allergen('milk')) notes.conflict(NoteType.milk);
  }

  /// Halal: pork, alcohol or gelatin (unless the product is labelled halal).
  static void _halal(_Facts f, _Notes notes) {
    if (f.p.labelsTags.contains('en:halal')) return;
    if (f.hasPork) notes.conflict(NoteType.pork);
    if (f.hasAlcohol) notes.conflict(NoteType.alcohol);
    if (f.hasGelatin) notes.conflict(NoteType.gelatin);
  }

  static void _vegetarian(_Facts f, _Notes notes) {
    if (f.hasMeat) notes.conflict(NoteType.meat);
    if (f.hasGelatin) notes.conflict(NoteType.gelatin);
  }

  static void _vegan(_Facts f, _Notes notes) {
    if (f.p.analysisTags.contains('en:non-vegan') ||
        f.allergen('milk') ||
        f.allergen('eggs') ||
        _containsWord(f.text, _honey) ||
        _hasAdditive(f.p, 'e120') ||
        _hasAdditive(f.p, 'e904')) {
      notes.conflict(NoteType.animal);
    }
  }

  // ====================================================== HELPERS

  /// True if one of the words appears as a whole word in the text
  /// ("vin" matches "vin rouge" but not "vinaigre").
  /// We don't use `\b` because it only understands English letters (a-z):
  /// instead we check that there is no letter (\p{L}, any language)
  /// just before and just after the word.
  static bool _containsWord(String text, List<String> words) {
    return words.any(
      (w) => RegExp(
        '(?<!\\p{L})${RegExp.escape(w)}(?!\\p{L})',
        unicode: true,
      ).hasMatch(text),
    );
  }

  /// True if the product has this additive. "e500" also matches
  /// "en:e500ii" (sub-types), but not "e5000".
  static bool _hasAdditive(Product p, String code) {
    final pattern = RegExp('^(?:[a-z]{2}:)?$code[a-z]*\$');
    return p.additivesTags.any(pattern.hasMatch);
  }

  // dart format off
  // Keyword lists in French, English and Arabic.
  static const _pork = ['porc', 'pork', 'lard', 'saindoux', 'bacon', 'jambon', 'ham', 'خنزير'];
  static const _alcohol = [
    'alcool', 'alcohol', 'vin', 'wine', 'bière', 'beer', 'rhum', 'rum',
    'liqueur', 'éthanol', 'ethanol', 'kirsch', 'كحول',
  ];
  static const _gelatin = ['gélatine', 'gelatine', 'gelatin', 'جيلاتين'];
  static const _meatAndFish = [
    'viande', 'meat', 'poulet', 'chicken', 'boeuf', 'bœuf', 'beef', 'dinde',
    'turkey', 'poisson', 'fish', 'thon', 'tuna', 'anchois', 'anchovy',
    'sardine', 'لحم', 'دجاج', 'سمك',
  ];
  static const _honey = ['miel', 'honey', 'عسل'];
  static const _hydrogenated = [
    'hydrogéné', 'hydrogénée', 'hydrogénés', 'hydrogénées', 'hydrogenated',
    'partiellement hydrogéné', 'partially hydrogenated', 'مهدرج', 'مهدرجة',
  ];
  // dart format on
}

/// Result of [PersonalScoreService.checkAllergies].
class AllergyCheck {
  final List<String> contains;
  final List<String> traces;
  const AllergyCheck(this.contains, this.traces);
}

/// Facts about the product computed once and shared by every rule.
class _Facts {
  final Product p;
  final List<Additive> additives;
  final String text; // ingredient list, lowercase

  _Facts(this.p, this.additives) : text = p.ingredientsText.toLowerCase();

  bool allergen(String tag) => p.allergensTags.contains('en:$tag');

  bool get hasPork =>
      PersonalScoreService._containsWord(text, PersonalScoreService._pork);
  bool get hasAlcohol =>
      PersonalScoreService._containsWord(text, PersonalScoreService._alcohol);
  bool get hasGelatin =>
      PersonalScoreService._containsWord(text, PersonalScoreService._gelatin) ||
      PersonalScoreService._hasAdditive(p, 'e441');
  bool get hasMeat =>
      hasPork ||
      PersonalScoreService._containsWord(
        text,
        PersonalScoreService._meatAndFish,
      ) ||
      p.analysisTags.contains('en:non-vegetarian');
}

/// Collects the notes. Keyed by type, so the same note never appears
/// twice (e.g. gelatin for both "halal" and "vegetarian").
class _Notes {
  final _map = <NoteType, ProfileNote>{};

  List<ProfileNote> get list => _map.values.toList();

  void conflict(NoteType type) =>
      _map[type] = ProfileNote(type, kind: NoteKind.conflict);

  void adjust(NoteType type, int delta) =>
      _map[type] = ProfileNote(type, delta: delta);
}
