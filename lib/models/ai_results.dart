import 'additive.dart';

/// Small classes for what Gemini sends back (always JSON).

/// AI explanation of a scanned product.
class ProductInsight {
  final String summary;
  final List<String> positives;
  final List<String> cautions;
  final List<AiAlternative> alternatives;

  const ProductInsight({
    required this.summary,
    this.positives = const [],
    this.cautions = const [],
    this.alternatives = const [],
  });

  factory ProductInsight.fromJson(Map<String, dynamic> json) => ProductInsight(
    summary: json['summary']?.toString() ?? '',
    positives: _strings(json['positives']),
    cautions: _strings(json['cautions']),
    alternatives: (json['alternatives'] as List? ?? [])
        .whereType<Map>()
        .map(
          (a) => AiAlternative(
            a['name']?.toString() ?? '',
            a['why']?.toString() ?? '',
          ),
        )
        .where((a) => a.name.isNotEmpty)
        .toList(),
  );
}

/// A healthier product idea suggested by the AI (no barcode).
class AiAlternative {
  final String name;
  final String why;
  const AiAlternative(this.name, this.why);
}

/// AI analysis of a photographed ingredient list.
class IngredientAnalysis {
  final int score; // 0-100, estimated
  final String summary;
  final List<Additive> ingredients; // reuses Additive: name + risk + reason
  final List<String> warnings;

  const IngredientAnalysis({
    required this.score,
    required this.summary,
    this.ingredients = const [],
    this.warnings = const [],
  });

  factory IngredientAnalysis.fromJson(Map<String, dynamic> json, String lang) {
    final list = (json['ingredients'] as List? ?? []).whereType<Map>();
    return IngredientAnalysis(
      score: (json['score'] as num? ?? 50).round().clamp(0, 100),
      summary: json['summary']?.toString() ?? '',
      warnings: _strings(json['warnings']),
      ingredients: [
        for (final i in list)
          Additive(
            code: i['name']?.toString() ?? '',
            name: i['name']?.toString() ?? '',
            risk: Risk.fromName(i['risk']?.toString()),
            descriptions: {lang: i['reason']?.toString() ?? ''},
          ),
      ],
    );
  }
}

/// One message of the product chat.
class ChatMessage {
  final String text;
  final bool fromUser;
  const ChatMessage(this.text, {required this.fromUser});
}

List<String> _strings(dynamic value) =>
    value is List ? value.map((e) => e.toString()).toList() : [];
