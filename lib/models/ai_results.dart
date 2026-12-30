// Small classes for what the ScanWise AI server sends back (always JSON).
//
// Every answer of the server has a "status", a "text" and its "sources":
// the reference documents the answer comes from (BF12).

/// A reference document an AI answer is based on.
class AiSource {
  final String title;
  final String organisation;
  final String date;
  final String url;

  const AiSource({
    required this.title,
    required this.organisation,
    required this.date,
    this.url = '',
  });

  factory AiSource.fromJson(Map<String, dynamic> json) => AiSource(
    title: json['title']?.toString() ?? '',
    organisation: json['organisation']?.toString() ?? '',
    date: json['date']?.toString() ?? '',
    url: json['url']?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'organisation': organisation,
    'date': date,
    'url': url,
  };

  /// Reads the "sources" list of an answer (or of a saved message / plan).
  static List<AiSource> listFrom(dynamic value) => value is List
      ? value
            .whereType<Map>()
            .map((s) => AiSource.fromJson(Map<String, dynamic>.from(s)))
            .where((s) => s.title.isNotEmpty)
            .toList()
      : const [];
}

/// AI explanation of a scanned product (POST /explain + /alternatives).
///
/// When the server can't explain (no reliable passage, refused question),
/// [summary] holds its message, with no points and no sources.
class ProductInsight {
  final String summary;
  final List<String> positives;
  final List<String> cautions;
  final List<AiAlternative> alternatives;
  final List<AiSource> sources;

  const ProductInsight({
    required this.summary,
    this.positives = const [],
    this.cautions = const [],
    this.alternatives = const [],
    this.sources = const [],
  });

  /// [explain] = answer of /explain, [ideas] = answer of /alternatives
  /// (null when that call failed).
  factory ProductInsight.fromJson(
    Map<String, dynamic> explain, {
    Map<String, dynamic>? ideas,
  }) {
    final ideasOk = ideas != null && ideas['status'] == 'ok';
    return ProductInsight(
      summary: explain['text']?.toString() ?? '',
      positives: _strings(explain['positives']),
      cautions: _strings(explain['cautions']),
      alternatives: ideasOk
          ? (ideas['alternatives'] as List? ?? [])
                .whereType<Map>()
                .map(
                  (a) => AiAlternative(
                    a['name']?.toString() ?? '',
                    a['why']?.toString() ?? '',
                  ),
                )
                .where((a) => a.name.isNotEmpty)
                .toList()
          : const [],
      // Sources of the explanation first, then those of the ideas.
      sources: _merge(
        AiSource.listFrom(explain['sources']),
        ideasOk ? AiSource.listFrom(ideas['sources']) : const [],
      ),
    );
  }
}

/// Answer of /alternatives: food ideas and the sources they come from.
class AiIdeas {
  final List<AiAlternative> ideas;
  final List<AiSource> sources;
  const AiIdeas(this.ideas, {this.sources = const []});

  /// Only an "ok" answer has ideas (no source, or all unsafe -> empty).
  factory AiIdeas.fromJson(Map<String, dynamic> json) {
    if (json['status'] != 'ok') return const AiIdeas([]);
    return AiIdeas([
      for (final a in (json['alternatives'] as List? ?? []).whereType<Map>())
        if ((a['name']?.toString() ?? '').isNotEmpty)
          AiAlternative(a['name'].toString(), a['why']?.toString() ?? ''),
    ], sources: AiSource.listFrom(json['sources']));
  }
}

/// A healthier product idea suggested by the AI (no barcode).
class AiAlternative {
  final String name;
  final String why;
  const AiAlternative(this.name, this.why);
}

/// AI explanation of a photographed ingredient list (POST /explain).
/// The estimated score itself is always computed on the phone.
class IngredientAnalysis {
  final String summary;
  final List<String> positives;
  final List<String> cautions;
  final List<AiSource> sources;

  const IngredientAnalysis({
    required this.summary,
    this.positives = const [],
    this.cautions = const [],
    this.sources = const [],
  });

  factory IngredientAnalysis.fromJson(Map<String, dynamic> json) =>
      IngredientAnalysis(
        summary: json['text']?.toString() ?? '',
        positives: _strings(json['positives']),
        cautions: _strings(json['cautions']),
        sources: AiSource.listFrom(json['sources']),
      );
}

/// The answer of the chat (POST /chat).
class ChatReply {
  final String text;
  final List<AiSource> sources;
  const ChatReply(this.text, {this.sources = const []});
}

/// One message of the chat. AI answers keep their sources.
class ChatMessage {
  final String text;
  final bool fromUser;
  final List<AiSource> sources;
  const ChatMessage(
    this.text, {
    required this.fromUser,
    this.sources = const [],
  });
}

List<String> _strings(dynamic value) =>
    value is List ? value.map((e) => e.toString()).toList() : [];

/// Joins two source lists without duplicates (same title + organisation).
List<AiSource> _merge(List<AiSource> a, List<AiSource> b) {
  final result = [...a];
  for (final s in b) {
    final known = result.any(
      (r) => r.title == s.title && r.organisation == s.organisation,
    );
    if (!known) result.add(s);
  }
  return result;
}
