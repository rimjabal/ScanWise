import 'nutriments.dart';

/// A food or cosmetic product, built from Open Food Facts / Open Beauty Facts.
class Product {
  final String barcode;
  final String name;
  final String brand;
  final String? imageUrl;
  final String ingredientsText;
  final Nutriments nutriments;
  final String? nutriscoreGrade; // "a" to "e", null if unknown
  final List<String> additivesTags; // ["en:e330", ...]
  final List<String> labelsTags; // ["en:organic", ...]
  final List<String> categoriesTags; // from general to specific
  final List<String> allergensTags; // ["en:gluten", "en:milk", ...]
  final List<String> tracesTags; // "may contain traces of" (same tags)
  final List<String> analysisTags; // ["en:non-vegan", ...]
  final List<String> countriesTags; // ["en:morocco", ...]
  final bool isCosmetic;

  const Product({
    required this.barcode,
    required this.name,
    this.brand = '',
    this.imageUrl,
    this.ingredientsText = '',
    this.nutriments = const Nutriments(),
    this.nutriscoreGrade,
    this.additivesTags = const [],
    this.labelsTags = const [],
    this.categoriesTags = const [],
    this.allergensTags = const [],
    this.tracesTags = const [],
    this.analysisTags = const [],
    this.countriesTags = const [],
    this.isCosmetic = false,
  });

  /// Organic = has an organic label (EU leaf, AB, "bio"…).
  bool get isOrganic => labelsTags.any(
    (l) => l.contains('organic') || l.contains('biologique') || l == 'fr:bio',
  );

  /// Sold in Morocco according to Open Food Facts.
  bool get isSoldInMorocco => countriesTags.contains('en:morocco');

  /// Most specific clean category, e.g. "en:plain-yogurts".
  /// The list can end with messy user tags ("fr:Nuttela"), so we keep the
  /// last tag that is English, lowercase and without spaces.
  String? get mainCategory {
    final clean = categoriesTags.where(
      (c) => RegExp(r'^en:[a-z0-9-]+$').hasMatch(c),
    );
    return clean.isEmpty ? null : clean.last;
  }

  /// Readable category: "en:plain-yogurts" -> "plain yogurts".
  String get categoryName =>
      mainCategory?.substring(3).replaceAll('-', ' ') ?? '';

  /// Builds a product from the API answer (`json` = the "product" object).
  /// `lang` lets us prefer the French / English name when available.
  factory Product.fromApi(
    Map<String, dynamic> json, {
    required bool isCosmetic,
    String lang = 'fr',
  }) {
    String pick(String field) {
      final localized = json['${field}_$lang'];
      if (localized is String && localized.trim().isNotEmpty) return localized;
      return (json[field] ?? json['${field}_fr'] ?? json['${field}_en'] ?? '')
          .toString();
    }

    final grade = json['nutriscore_grade']?.toString();
    return Product(
      barcode: (json['code'] ?? '').toString(),
      name: pick('product_name'),
      brand: (json['brands'] ?? '').toString().split(',').first.trim(),
      imageUrl: json['image_front_url'] ?? json['image_url'],
      ingredientsText: pick('ingredients_text'),
      nutriments: Nutriments.fromApi(json['nutriments']),
      // "unknown" / "not-applicable" are not real grades.
      nutriscoreGrade:
          (grade != null && 'abcde'.contains(grade) && grade.length == 1)
          ? grade
          : null,
      additivesTags: _list(json['additives_tags']),
      labelsTags: _list(json['labels_tags']),
      categoriesTags: _list(json['categories_tags']),
      allergensTags: _list(json['allergens_tags']),
      tracesTags: _list(json['traces_tags']),
      analysisTags: _list(json['ingredients_analysis_tags']),
      countriesTags: _list(json['countries_tags']),
      isCosmetic: isCosmetic,
    );
  }

  /// Our own JSON format, used to save the product in SQLite (offline cache).
  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'imageUrl': imageUrl,
    'ingredients': ingredientsText,
    'nutriments': nutriments.toJson(),
    'grade': nutriscoreGrade,
    'additives': additivesTags,
    'labels': labelsTags,
    'categories': categoriesTags,
    'allergens': allergensTags,
    'traces': tracesTags,
    'analysis': analysisTags,
    'countries': countriesTags,
    'cosmetic': isCosmetic,
  };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    barcode: json['barcode'],
    name: json['name'] ?? '',
    brand: json['brand'] ?? '',
    imageUrl: json['imageUrl'],
    ingredientsText: json['ingredients'] ?? '',
    nutriments: Nutriments.fromJson(json['nutriments'] ?? {}),
    nutriscoreGrade: json['grade'],
    additivesTags: _list(json['additives']),
    labelsTags: _list(json['labels']),
    categoriesTags: _list(json['categories']),
    allergensTags: _list(json['allergens']),
    tracesTags: _list(json['traces']),
    analysisTags: _list(json['analysis']),
    countriesTags: _list(json['countries']),
    isCosmetic: json['cosmetic'] ?? false,
  );

  static List<String> _list(dynamic value) =>
      value is List ? value.map((e) => e.toString()).toList() : [];
}
