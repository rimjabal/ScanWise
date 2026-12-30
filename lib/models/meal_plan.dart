import 'ai_results.dart';

/// One meal of a plan: {meal, foods[], kcal, protein, carbs, fat}.
class Meal {
  final String meal; // "breakfast", "lunch", "snack", "dinner"
  final List<String> foods; // "2 eggs", "1 khobz (100 g)"…
  final int kcal;
  final int protein;
  final int carbs;
  final int fat;

  const Meal({
    required this.meal,
    required this.foods,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    int n(String key) => (json[key] as num?)?.round() ?? 0;
    return Meal(
      meal: json['meal']?.toString() ?? '',
      foods: List<String>.from(
        (json['foods'] as List? ?? []).map((e) => e.toString()),
      ),
      kcal: n('kcal'),
      protein: n('protein'),
      carbs: n('carbs'),
      fat: n('fat'),
    );
  }

  Map<String, dynamic> toJson() => {
    'meal': meal,
    'foods': foods,
    'kcal': kcal,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
  };
}

/// A 1-day meal plan written by the ScanWise AI server
/// (saved in Supabase meal_plans, sources included).
class MealPlan {
  final String? id; // null until saved
  final String title;
  final List<Meal> meals;
  final DateTime? createdAt;

  /// The documents the plan is based on (BF12).
  final List<AiSource> sources;

  /// When the server gives no plan (no reliable source, every plan had an
  /// allergen…): its message, and [meals] is empty. Never saved.
  final String? notice;

  const MealPlan({
    this.id,
    required this.title,
    required this.meals,
    this.createdAt,
    this.sources = const [],
    this.notice,
  });

  int get kcal => meals.fold(0, (sum, m) => sum + m.kcal);
  int get protein => meals.fold(0, (sum, m) => sum + m.protein);
  int get carbs => meals.fold(0, (sum, m) => sum + m.carbs);
  int get fat => meals.fold(0, (sum, m) => sum + m.fat);

  factory MealPlan.fromJson(Map<String, dynamic> json, {String? id}) {
    return MealPlan(
      id: id,
      title: json['title']?.toString() ?? '',
      meals: (json['meals'] as List? ?? [])
          .whereType<Map>()
          .map((m) => Meal.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      sources: AiSource.listFrom(json['sources']),
    );
  }

  /// Reads a row of the meal_plans table (the plan itself is in "plan").
  factory MealPlan.fromRow(Map<String, dynamic> row) {
    final plan = MealPlan.fromJson(
      Map<String, dynamic>.from(row['plan'] as Map),
      id: row['id'] as String,
    );
    return MealPlan(
      id: plan.id,
      title: row['title'] as String? ?? plan.title,
      meals: plan.meals,
      sources: plan.sources,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'meals': meals.map((m) => m.toJson()).toList(),
    'sources': sources.map((s) => s.toJson()).toList(),
  };
}
