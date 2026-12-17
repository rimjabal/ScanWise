import 'allergen.dart';
import 'gym_profile.dart';

/// The diets / health conditions a user can choose in Profile Setup.
///
/// The cahier des charges covers only three diseases: type 2 diabetes,
/// hypertension and high cholesterol. The old columns "pregnant",
/// "thyroid", "athlete" and "weight_loss" still exist in the database,
/// but the app no longer reads or writes them.
enum DietTag {
  // Health conditions (the three diseases of the project)
  diabetic,
  hypertension,
  highCholesterol,
  // Diets
  vegetarian,
  vegan,
  halal,
  glutenFree,
  lactoseIntolerant;

  /// Name of the matching boolean column in the Supabase "profiles" table.
  String get column {
    switch (this) {
      case DietTag.glutenFree:
        return 'gluten_free';
      case DietTag.lactoseIntolerant:
        return 'lactose_intolerant';
      case DietTag.highCholesterol:
        return 'high_cholesterol';
      default:
        return name; // diabetic, hypertension, vegetarian, vegan, halal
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
        // The old "Nut allergy" checkbox was removed: it was the same as
        // the peanuts + tree nuts allergens, so we tick those instead.
        // toRow() then sets nut_allergy back to false (one-time migration).
        if (row['nut_allergy'] == true) ...[Allergen.peanuts, Allergen.nuts],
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
    // Migration of the old "Nut allergy" checkbox (see fromRow): now kept
    // as the peanuts + tree nuts allergens, so the old flag is cleared.
    'nut_allergy': false,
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
