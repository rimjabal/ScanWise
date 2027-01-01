import 'additive.dart';

/// Why "Your score" differs from the general score.
/// The screen translates each type into a sentence (see l10n_helpers.dart).
enum NoteType {
  // Conflicts (red banner)
  gluten,
  milk,
  pork,
  alcohol,
  gelatin,
  meat,
  animal,
  sugarVeryHigh, // diabetes
  saltVeryHigh, // hypertension
  saturatedFat, // high cholesterol
  transFat, // high cholesterol
  // Score adjustments
  sugar, // diabetes
  saltModerate, // hypertension
  sodiumAdditive, // hypertension
  saturatedFatModerate, // high cholesterol
}

/// Why the general score was limited to a maximum (see ScoreService).
enum ScoreCap { nutrition, additive, missingData }

/// What a note does to "Your score".
enum NoteKind {
  conflict, // red banner + score capped
  adjustment, // + or - points
}

/// One personal rule that matched the product.
class ProfileNote {
  final NoteType type;

  /// Points added to / removed from the score (adjustments only).
  final int delta;

  final NoteKind kind;

  const ProfileNote(
    this.type, {
    this.delta = 0,
    this.kind = NoteKind.adjustment,
  });

  bool get isConflict => kind == NoteKind.conflict;
}

/// Everything the product screen needs to show the score.
class ScoreResult {
  /// Score for everybody (0-100).
  final int general;

  /// Score adjusted to the user's profile (0-100).
  final int personal;

  /// Food only: the 3 parts of the formula, each out of 100.
  final int nutritionPart;
  final int additivesPart;
  final bool organic;

  /// The ceiling that lowered the score, and its value (null: no ceiling).
  final ScoreCap? cap;
  final int? capValue;

  /// True when we had to guess (no Nutri-Score, no ingredients, OCR photo…).
  final bool estimated;

  /// Food additives, worst first.
  final List<Additive> additives;

  /// Personal rules that matched.
  final List<ProfileNote> notes;

  /// The user's allergies found in the product: an [Allergen] name
  /// ("gluten") or a custom allergy typed by the user ("kiwi").
  final List<String> allergyContains; // in the ingredients -> score 0
  final List<String> allergyTraces; // "may contain traces of" only

  const ScoreResult({
    required this.general,
    required this.personal,
    this.nutritionPart = 0,
    this.additivesPart = 100,
    this.organic = false,
    this.cap,
    this.capValue,
    this.estimated = false,
    this.additives = const [],
    this.notes = const [],
    this.allergyContains = const [],
    this.allergyTraces = const [],
  });

  /// Returns a copy with some fields changed.
  ScoreResult copyWith({
    int? personal,
    List<ProfileNote>? notes,
    bool? estimated,
    List<String>? allergyContains,
    List<String>? allergyTraces,
  }) {
    return ScoreResult(
      general: general,
      personal: personal ?? this.personal,
      nutritionPart: nutritionPart,
      additivesPart: additivesPart,
      organic: organic,
      cap: cap,
      capValue: capValue,
      estimated: estimated ?? this.estimated,
      additives: additives,
      notes: notes ?? this.notes,
      allergyContains: allergyContains ?? this.allergyContains,
      allergyTraces: allergyTraces ?? this.allergyTraces,
    );
  }

  List<ProfileNote> get conflicts => notes.where((n) => n.isConflict).toList();
  bool get hasConflict => conflicts.isNotEmpty;

  List<ProfileNote> get adjustments =>
      notes.where((n) => n.kind == NoteKind.adjustment).toList();
}
