/// Nutrition values per 100 g (or 100 ml). `null` = unknown.
class Nutriments {
  final double? energyKcal;
  final double? sugars;
  final double? salt;
  final double? saturatedFat;
  final double? fiber;
  final double? proteins;
  final double? fruitsVeg; // % of fruits, vegetables, nuts and legumes

  const Nutriments({
    this.energyKcal,
    this.sugars,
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
      sugars: _number(json['sugars_100g']),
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
    'sugars': sugars,
    'salt': salt,
    'satFat': saturatedFat,
    'fiber': fiber,
    'proteins': proteins,
    'fruitsVeg': fruitsVeg,
  };

  factory Nutriments.fromJson(Map<String, dynamic> json) => Nutriments(
    energyKcal: _number(json['kcal']),
    sugars: _number(json['sugars']),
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
