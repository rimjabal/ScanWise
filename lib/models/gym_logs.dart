/// One food added with "Add to today" (Supabase table food_logs).
class FoodLog {
  final String id;
  final String foodName;
  final double grams;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime createdAt;

  const FoodLog({
    required this.id,
    required this.foodName,
    required this.grams,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.createdAt,
  });

  factory FoodLog.fromRow(Map<String, dynamic> row) {
    double n(String key) => (row[key] as num?)?.toDouble() ?? 0;
    return FoodLog(
      id: row['id'] as String,
      foodName: row['food_name'] as String,
      grams: n('grams'),
      kcal: n('kcal'),
      protein: n('protein'),
      carbs: n('carbs'),
      fat: n('fat'),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }
}

/// One body-weight measure (Supabase table weight_logs).
class WeightLog {
  final DateTime day;
  final double kg;
  const WeightLog(this.day, this.kg);

  factory WeightLog.fromRow(Map<String, dynamic> row) => WeightLog(
    DateTime.parse(row['logged_on'] as String),
    (row['weight_kg'] as num).toDouble(),
  );
}
