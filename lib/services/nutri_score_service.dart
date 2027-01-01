import '../models/product.dart';

/// Computes the Nutri-Score letter from the label when Open Food Facts has
/// none. Official method, 2023 version (Santé publique France): points for
/// what to limit, minus points for what to favour, per 100 g or 100 ml.
///
/// Example: cotton candy, 398 kcal and 60 g of sugars
///   energy 4 + sugars 15 = 19 points -> E
class NutriScoreService {
  // Each list holds the thresholds: 1 point for each one that is passed.
  static const _energyKj = [
    335, 670, 1005, 1340, 1675, 2010, 2345, 2680, 3015, 3350, //
  ];
  static const _sugars = [
    3.4, 6.8, 10, 14, 17, 20, 24, 27, 31, 34, 37, 41, 44, 48, 51, //
  ];
  static const _saturatedFat = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
  static const _salt = [
    0.2, 0.4, 0.6, 0.8, 1, 1.2, 1.4, 1.6, 1.8, 2, //
    2.2, 2.4, 2.6, 2.8, 3, 3.2, 3.4, 3.6, 3.8, 4,
  ];
  static const _proteins = [2.4, 4.8, 7.2, 9.6, 12, 14, 17];
  static const _fiber = [3.0, 4.1, 5.2, 6.3, 7.4];

  // Drinks have their own thresholds.
  static const _drinkEnergyKj = [
    30, 90, 150, 210, 240, 270, 300, 330, 360, 390, //
  ];
  static const _drinkSugars = [0.5, 2, 3.5, 5, 6, 7, 8, 9, 10, 11];
  static const _drinkProteins = [1.2, 1.5, 1.8, 2.1, 2.4, 2.7, 3.0];

  // Oils, butter, nuts: the share of saturated fat counts, not the total.
  static const _fatEnergyKj = [
    120, 240, 360, 480, 600, 720, 840, 960, 1080, 1200, //
  ];
  static const _fatRatio = [10, 16, 22, 28, 34, 40, 46, 52, 58, 64];

  static const _sweeteners = {
    'e950', 'e951', 'e952', 'e954', 'e955', 'e957', 'e959', 'e960', //
    'e961', 'e962', 'e968', 'e969',
  };

  /// "a" to "e", or null when the label gives no value at all.
  static String? compute(Product p) {
    final n = p.nutriments;
    if (!n.hasData) return null;
    bool isIn(List<String> tags) => tags.any(p.categoriesTags.contains);

    if (isIn(['en:waters', 'en:spring-waters', 'en:mineral-waters']) &&
        (n.sugars ?? 0) == 0) {
      return 'a'; // only plain water can be an A drink
    }
    final String letter;
    if (isIn([
      'en:beverages',
      'en:milks',
      'en:plant-based-milk-alternatives',
    ])) {
      letter = _drink(p);
    } else if (isIn([
      'en:fats', 'en:vegetable-oils', 'en:butters', 'en:margarines', //
      'en:creams', 'en:nuts', 'en:seeds', 'en:nut-butters',
    ])) {
      letter = _fat(p);
    } else {
      letter = _food(p, cheese: isIn(['en:cheeses']));
    }

    // One of the four values to limit is missing: the letter could be too
    // good, so it can't be better than C.
    final incomplete = [
      n.energyKcal, n.sugars, n.saturatedFat, n.salt, //
    ].contains(null);
    return incomplete && letter.compareTo('c') < 0 ? 'c' : letter;
  }

  static String _food(Product p, {required bool cheese}) {
    final n = p.nutriments;
    final negative =
        _points(_kj(p), _energyKj) +
        _points(n.sugars, _sugars) +
        _points(n.saturatedFat, _saturatedFat) +
        _points(n.salt, _salt);
    var positive = _points(n.fiber, _fiber) + _fruits(n.fruitsVeg, 1, 2, 5);
    // Proteins can't make up for a very bad product (except cheese).
    if (negative < 11 || cheese) positive += _points(n.proteins, _proteins);
    return _letter(negative - positive, a: 0, b: 2, c: 10, d: 18);
  }

  static String _fat(Product p) {
    final n = p.nutriments;
    final saturated = n.saturatedFat ?? 0;
    final fat = n.fat ?? 0;
    final negative =
        _points(saturated * 37, _fatEnergyKj) +
        _points(n.sugars, _sugars) +
        _ratioPoints(fat > 0 ? saturated / fat * 100 : 100) +
        _points(n.salt, _salt);
    var positive = _points(n.fiber, _fiber) + _fruits(n.fruitsVeg, 1, 2, 5);
    if (negative < 7) positive += _points(n.proteins, _proteins);
    return _letter(negative - positive, a: -6, b: 2, c: 10, d: 18);
  }

  static String _drink(Product p) {
    final n = p.nutriments;
    final sweetened = p.additivesTags.any(
      (tag) => _sweeteners.contains(tag.split(':').last.toLowerCase()),
    );
    final negative =
        _points(_kj(p), _drinkEnergyKj) +
        _points(n.sugars, _drinkSugars) +
        _points(n.saturatedFat, _saturatedFat) +
        _points(n.salt, _salt) +
        (sweetened ? 4 : 0);
    final positive =
        _points(n.fiber, _fiber) +
        _points(n.proteins, _drinkProteins) +
        _fruits(n.fruitsVeg, 2, 4, 6);
    // No "A": it is kept for water.
    return _letter(negative - positive, a: -1000, b: 2, c: 6, d: 9);
  }

  static double _kj(Product p) => (p.nutriments.energyKcal ?? 0) * 4.184;

  static int _points(double? value, List<num> thresholds) =>
      thresholds.where((t) => (value ?? 0) > t).length;

  /// For the ratio the official table counts from "10 % or more".
  static int _ratioPoints(double ratio) =>
      _fatRatio.where((t) => ratio >= t).length;

  /// Fruits, vegetables and legumes: more than 40 %, 60 % and 80 %.
  static int _fruits(double? percent, int over40, int over60, int over80) {
    final value = percent ?? 0;
    if (value > 80) return over80;
    if (value > 60) return over60;
    return value > 40 ? over40 : 0;
  }

  static String _letter(
    int score, {
    required int a,
    required int b,
    required int c,
    required int d,
  }) {
    if (score <= a) return 'a';
    if (score <= b) return 'b';
    if (score <= c) return 'c';
    return score <= d ? 'd' : 'e';
  }
}
