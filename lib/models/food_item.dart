import 'allergen.dart';
import 'nutriments.dart';
import 'product.dart';

/// Nutrition values per 100 g (or 100 ml).
class FoodNutrients {
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final double salt;

  const FoodNutrients({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fiber = 0,
    this.sugar = 0,
    this.salt = 0,
  });

  /// Values for [grams] grams instead of 100 g (simple rule of three).
  FoodNutrients forGrams(double grams) {
    final f = grams / 100;
    return FoodNutrients(
      kcal: kcal * f,
      protein: protein * f,
      carbs: carbs * f,
      fat: fat * f,
      fiber: fiber * f,
      sugar: sugar * f,
      salt: salt * f,
    );
  }

  factory FoodNutrients.fromJson(Map<String, dynamic> json) {
    double n(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return FoodNutrients(
      kcal: n('kcal'),
      protein: n('protein'),
      carbs: n('carbs'),
      fat: n('fat'),
      fiber: n('fiber'),
      sugar: n('sugar'),
      salt: n('salt'),
    );
  }
}

/// Where a food's numbers come from (shown to the user).
enum FoodSource { local, openFoodFacts, ai }

/// A food from the search: "Egg", "Harira", "Lentils"…
class FoodItem {
  final String id;
  final Map<String, String> names; // {"en": "Egg", "fr": "Œuf", "ar": "بيض"}
  final List<String> aliases; // other ways to write it ("oeufs", "beid")
  final FoodNutrients per100g;
  final double? unitGrams; // weight of 1 piece (egg = 50 g), if it makes sense
  final List<String> allergens; // Allergen names ("eggs", "gluten"…)
  final FoodSource source;

  const FoodItem({
    required this.id,
    required this.names,
    required this.per100g,
    this.aliases = const [],
    this.unitGrams,
    this.allergens = const [],
    this.source = FoodSource.local,
  });

  /// Name in the app language (English as fallback).
  String name(String lang) => names[lang] ?? names['en'] ?? id;

  /// Reads one entry of assets/data/foods.json.
  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
    id: json['id'] as String,
    names: Map<String, String>.from(json['names'] as Map),
    aliases: List<String>.from(json['aliases'] ?? const []),
    per100g: FoodNutrients.fromJson(json),
    unitGrams: (json['unit_g'] as num?)?.toDouble(),
    allergens: List<String>.from(json['allergens'] ?? const []),
  );

  /// The food as a small [Product], so the same personal rules
  /// (allergies, hypertension…) can check it.
  Product toProduct() => Product(
    barcode: 'food-$id',
    name: names['en'] ?? id,
    // All names: lets the keyword rules recognise "egg", "œuf", "بيض".
    ingredientsText: [...names.values, ...aliases].join(', '),
    nutriments: Nutriments(
      energyKcal: per100g.kcal,
      sugars: per100g.sugar,
      salt: per100g.salt,
      fiber: per100g.fiber,
      proteins: per100g.protein,
    ),
    allergensTags: [
      for (final a in allergens)
        if (Allergen.fromName(a) != null) Allergen.fromName(a)!.offTag,
    ],
  );
}
