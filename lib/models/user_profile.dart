import 'allergen.dart';
import 'gym_profile.dart';

/// The diets / health conditions a user can choose in Profile Setup.
enum DietTag {
  diabetic,
  vegetarian,
  vegan,
  halal,
  glutenFree,
  lactoseIntolerant,
  nutAllergy,
  pregnant,
  athlete,
  weightLoss,
  // Health conditions
  hypertension,
  highCholesterol,
  thyroid;

  /// Name of the matching boolean column in the Supabase "profiles" table.
  String get column {
    switch (this) {
      case DietTag.glutenFree:
        return 'gluten_free';
      case DietTag.lactoseIntolerant:
        return 'lactose_intolerant';
      case DietTag.nutAllergy:
        return 'nut_allergy';
      case DietTag.weightLoss:
        return 'weight_loss';
      case DietTag.highCholesterol:
        return 'high_cholesterol';
      default:
        return name; // diabetic, vegetarian, vegan, halal, pregnant, athlete
    }
  }
}

/// The logged-in user and their health profile
/// (one row of the Supabase "profiles" table + the email).
class UserProfile {
  final String id; // same id as the Supabase auth user
  final String name;
  final String email;
  final String? avatarUrl;
  final String language; // "fr", "en" or "ar"
  final Set<DietTag> tags;

  /// Some of the 14 major allergens…
  final Set<Allergen> allergies;

  /// …and allergies typed by the user ("kiwi", "fraise").
  final List<String> otherAllergies;

  /// Age, height, weight, goal… (null until the Gym form is filled).
  final GymProfile? gym;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.language = 'fr',
    this.tags = const {},
    this.allergies = const {},
    this.otherAllergies = const [],
    this.gym,
  });

  bool has(DietTag tag) => tags.contains(tag);

  /// True when at least one rule can change "Your score".
  bool get hasPersonalRules =>
      tags.isNotEmpty || allergies.isNotEmpty || otherAllergies.isNotEmpty;

  UserProfile copyWith({
    String? name,
    String? avatarUrl,
    String? language,
    Set<DietTag>? tags,
    Set<Allergen>? allergies,
    List<String>? otherAllergies,
    GymProfile? gym,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      language: language ?? this.language,
      tags: tags ?? this.tags,
      allergies: allergies ?? this.allergies,
      otherAllergies: otherAllergies ?? this.otherAllergies,
      gym: gym ?? this.gym,
    );
  }

  /// Initials shown in the drawer CircleAvatar ("Rim Jabal" -> "RJ").
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]);
    return letters.take(2).join().toUpperCase();
  }

  // ------------------------------------------------ Supabase "profiles" row

  /// Builds a profile from a database row: { id, full_name, halal: true, … }.
  factory UserProfile.fromRow(
    Map<String, dynamic> row, {
    required String email,
  }) {
    return UserProfile(
      id: row['id'] as String,
      name: (row['full_name'] ?? '') as String,
      email: email,
      avatarUrl: row['avatar_url'] as String?,
      language: (row['language'] ?? 'fr') as String,
      tags: DietTag.values.where((t) => row[t.column] == true).toSet(),
      // One text[] column: known names become [Allergen]s, the rest are
      // the user's own allergies.
      allergies: {
        for (final name in _allergyList(row))
          if (Allergen.fromName(name) != null) Allergen.fromName(name)!,
      },
      otherAllergies: [
        for (final name in _allergyList(row))
          if (Allergen.fromName(name) == null) name,
      ],
      gym: GymProfile.fromRow(row),
    );
  }

  /// The columns we update: name + one true/false column per diet.
  Map<String, dynamic> toRow() => {
    'full_name': name,
    'language': language,
    for (final t in DietTag.values) t.column: tags.contains(t),
    'allergies': [...allergies.map((a) => a.name), ...otherAllergies],
    ...?gym?.toRow(), // "...?" = add the gym columns only if not null
  };

  static List<String> _allergyList(Map<String, dynamic> row) =>
      ((row['allergies'] as List?) ?? []).map((e) => e.toString()).toList();

  // ------------------------------------- local copy (works offline)

  Map<String, dynamic> toJson() => {
    ...toRow(),
    'id': id,
    'email': email,
    'avatar_url': avatarUrl,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      UserProfile.fromRow(json, email: (json['email'] ?? '') as String);
}
