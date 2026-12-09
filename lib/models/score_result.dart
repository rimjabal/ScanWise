import 'additive.dart';

/// Why "Your score" differs from the general score.
/// The screen translates each type into a sentence (see l10n_helpers.dart).
enum NoteType {
  // Conflicts (red banner)
  gluten,
  milk,
  nuts,
  pork,
  alcohol,
  gelatin,
  meat,
  animal,
  pregnancyRisk,
  saltVeryHigh, // hypertension
  transFat, // high cholesterol
  // Score adjustments
  sugar,
  calories,
  caffeine,
  riskyAdditive,
  protein,
  fiber,
  saltHigh, // hypertension
  sodiumAdditive, // hypertension
  saturatedFat, // high cholesterol
  // Information only (no points): thyroid
  thyroidSoy,
  thyroidGoitrogens,
  thyroidIodizedSalt,
}

/// What a note does to "Your score".
enum NoteKind {
  conflict, // red banner + score capped
  adjustment, // + or - points
  info, // just a note to read, no points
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
  bool get isInfo => kind == NoteKind.info;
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

  /// True when a high-risk additive capped the score at 49.
  final bool cappedByAdditive;

  /// True when we had to guess (no Nutri-Score, no ingredients, OCR photo…).
  final bool estimated;

  /// Food additives or risky cosmetic ingredients, worst first.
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
    this.cappedByAdditive = false,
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
      cappedByAdditive: cappedByAdditive,
      estimated: estimated ?? this.estimated,
      additives: additives,
      notes: notes ?? this.notes,
      allergyContains: allergyContains ?? this.allergyContains,
      allergyTraces: allergyTraces ?? this.allergyTraces,
    );
  }

  List<ProfileNote> get conflicts => notes.where((n) => n.isConflict).toList();
  bool get hasConflict => conflicts.isNotEmpty;

  List<ProfileNote> get infoNotes => notes.where((n) => n.isInfo).toList();
  List<ProfileNote> get adjustments =>
      notes.where((n) => n.kind == NoteKind.adjustment).toList();
}
