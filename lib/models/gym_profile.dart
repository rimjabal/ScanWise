enum Sex { male, female }

enum Goal { gain, lose, maintain }

/// The data of the Gym section (columns of the Supabase "profiles" table).
class GymProfile {
  final int age;
  final Sex sex;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;

  /// 1 = sedentary … 5 = very active (see NutritionCalcService).
  final int activityLevel;
  final Goal goal;

  const GymProfile({
    required this.age,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
  });

  GymProfile copyWith({double? weightKg}) => GymProfile(
    age: age,
    sex: sex,
    heightCm: heightCm,
    weightKg: weightKg ?? this.weightKg,
    targetWeightKg: targetWeightKg,
    activityLevel: activityLevel,
    goal: goal,
  );

  /// Null when the user never filled the Gym form.
  static GymProfile? fromRow(Map<String, dynamic> row) {
    if (row['age'] == null ||
        row['height_cm'] == null ||
        row['weight_kg'] == null) {
      return null;
    }
    final weight = (row['weight_kg'] as num).toDouble();
    return GymProfile(
      age: (row['age'] as num).toInt(),
      sex: row['sex'] == 'female' ? Sex.female : Sex.male,
      heightCm: (row['height_cm'] as num).toDouble(),
      weightKg: weight,
      targetWeightKg: (row['target_weight_kg'] as num?)?.toDouble() ?? weight,
      activityLevel: (row['activity_level'] as num?)?.toInt() ?? 2,
      goal: Goal.values.firstWhere(
        (g) => g.name == row['goal'],
        orElse: () => Goal.maintain,
      ),
    );
  }

  Map<String, dynamic> toRow() => {
    'age': age,
    'sex': sex.name,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'target_weight_kg': targetWeightKg,
    'activity_level': activityLevel,
    'goal': goal.name,
  };
}
