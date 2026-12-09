/// Risk level of an additive or cosmetic ingredient (like Yuka).
enum Risk {
  none,
  limited,
  moderate,
  high;

  static Risk fromName(String? name) =>
      Risk.values.firstWhere((r) => r.name == name, orElse: () => Risk.none);
}

/// One food additive (E-number) or cosmetic ingredient from our local
/// JSON files in assets/data/.
class Additive {
  final String code; // "e330" for food, ingredient key for cosmetics
  final String name; // "Citric acid"
  final Risk risk;
  final Map<String, String>
  descriptions; // {"en": "...", "fr": "...", "ar": "..."}

  const Additive({
    required this.code,
    required this.name,
    required this.risk,
    required this.descriptions,
  });

  /// Short explanation in the app language (English as fallback).
  String description(String lang) =>
      descriptions[lang] ?? descriptions['en'] ?? '';

  factory Additive.fromJson(String code, Map<String, dynamic> json) {
    return Additive(
      code: code,
      name: json['name'] ?? code.toUpperCase(),
      risk: Risk.fromName(json['risk']),
      descriptions: {
        for (final lang in ['en', 'fr', 'ar'])
          if (json[lang] != null) lang: json[lang] as String,
      },
    );
  }
}
