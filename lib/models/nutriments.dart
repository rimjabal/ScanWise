/// Nutrition values per 100 g (or 100 ml). `null` = unknown.
class Nutriments {
  final double? energyKcal;
  final double? carbohydrates; // all carbohydrates, sugars included
  final double? sugars;
  final double? fat; // all fats, saturated included
  final double? salt;
  final double? saturatedFat;
  final double? fiber;
  final double? proteins;
  final double? fruitsVeg; // % of fruits, vegetables, nuts and legumes

  const Nutriments({
    this.energyKcal,
    this.carbohydrates,
    this.sugars,
    this.fat,
    this.salt,
    this.saturatedFat,
    this.fiber,
    this.proteins,
    this.fruitsVeg,
  });

  /// True when we know at least one value.
  bool get hasData => [
    energyKcal,
    sugars,
    salt,
    saturatedFat,
    fiber,
    proteins,
  ].any((v) => v != null);

  /// Reads the "nutriments" object of Open Food Facts.
  factory Nutriments.fromApi(Map<String, dynamic>? json) {
    if (json == null) return const Nutriments();
    return Nutriments(
      energyKcal: _number(json['energy-kcal_100g']),
      carbohydrates: _number(json['carbohydrates_100g']),
      sugars: _number(json['sugars_100g']),
      fat: _number(json['fat_100g']),
      salt: _number(json['salt_100g']),
      saturatedFat: _number(json['saturated-fat_100g']),
      fiber: _number(json['fiber_100g']),
      proteins: _number(json['proteins_100g']),
      fruitsVeg: _number(
        json['fruits-vegetables-legumes-estimate-from-ingredients_100g'] ??
            json['fruits-vegetables-nuts-estimate-from-ingredients_100g'],
      ),
    );
  }

  // Our own format, used to cache products in the database.
  Map<String, dynamic> toJson() => {
    'kcal': energyKcal,
    'carbs': carbohydrates,
    'sugars': sugars,
    'fat': fat,
    'salt': salt,
    'satFat': saturatedFat,
    'fiber': fiber,
    'proteins': proteins,
    'fruitsVeg': fruitsVeg,
  };

  factory Nutriments.fromJson(Map<String, dynamic> json) => Nutriments(
    energyKcal: _number(json['kcal']),
    carbohydrates: _number(json['carbs']),
    sugars: _number(json['sugars']),
    fat: _number(json['fat']),
    salt: _number(json['salt']),
    saturatedFat: _number(json['satFat']),
    fiber: _number(json['fiber']),
    proteins: _number(json['proteins']),
    fruitsVeg: _number(json['fruitsVeg']),
  );

  /// The API sometimes sends numbers as text ("12.5"): accept both.
  static double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
