import '../models/gym_profile.dart';

/// BMI categories of the World Health Organization.
enum BmiCategory { underweight, normal, overweight, obese }

/// Everything the Gym screen shows, computed from the Gym profile.
class NutritionTargets {
  final double bmr; // calories burned at complete rest
  final double tdee; // calories burned with the user's activity
  final double kcal; // daily target for the goal
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double bmi;
  final BmiCategory bmiCategory;
  final double weeklyChangeKg; // 0.5 (lose), 0.25 (gain) or 0
  final int weeksToTarget;

  const NutritionTargets({
    required this.bmr,
    required this.tdee,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.bmi,
    required this.bmiCategory,
    required this.weeklyChangeKg,
    required this.weeksToTarget,
  });
}

/// The Gym calculator. Pure functions: easy to test (see test/).
///
/// This gives general estimates for healthy adults. It is NOT medical
/// advice: the screen always shows "consult a doctor".
class NutritionCalcService {
  /// Activity level (1-5) -> multiplier (standard factors used with
  /// Mifflin-St Jeor):
  /// 1 sedentary (office, no sport) ....... × 1.2
  /// 2 light (sport 1-3 days/week) ........ × 1.375
  /// 3 moderate (sport 3-5 days/week) ..... × 1.55
  /// 4 active (sport 6-7 days/week) ....... × 1.725
  /// 5 very active (physical job + sport) . × 1.9
  static const activityFactors = [1.2, 1.375, 1.55, 1.725, 1.9];

  /// BMR with the Mifflin-St Jeor equation (1990), the most accurate
  /// simple formula for healthy adults:
  ///   BMR = 10 × weight(kg) + 6.25 × height(cm) − 5 × age + s
  ///   s = +5 for men, −161 for women
  static double bmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required Sex sex,
  }) {
    final s = sex == Sex.male ? 5 : -161;
    return 10 * weightKg + 6.25 * heightCm - 5 * age + s;
  }

  /// TDEE (Total Daily Energy Expenditure) = BMR × activity factor.
  static double tdee(double bmr, int activityLevel) =>
      bmr * activityFactors[activityLevel.clamp(1, 5) - 1];

  /// Daily calories for the goal:
  ///  - gain:     TDEE + 400 (middle of the usual +300…+500 surplus)
  ///  - lose:     TDEE − 500 (≈ 0.5 kg of fat per week, since
  ///              1 kg of fat ≈ 7 700 kcal and 500 × 7 = 3 500 kcal)
  ///  - maintain: TDEE
  /// Safety floor when losing: never below 1 500 kcal (men) /
  /// 1 200 kcal (women) without a doctor's follow-up.
  static double targetKcal(double tdee, Goal goal, Sex sex) {
    switch (goal) {
      case Goal.gain:
        return tdee + 400;
      case Goal.maintain:
        return tdee;
      case Goal.lose:
        final floor = sex == Sex.male ? 1500.0 : 1200.0;
        final target = tdee - 500;
        return target < floor ? floor : target;
    }
  }

  /// Protein in grams per kg of body weight (sports nutrition range
  /// 1.6–2.2 g/kg, International Society of Sports Nutrition):
  ///  - lose 2.0 (keeps muscle during a deficit)
  ///  - gain 1.8
  ///  - maintain 1.6
  static double proteinPerKg(Goal goal) {
    switch (goal) {
      case Goal.lose:
        return 2.0;
      case Goal.gain:
        return 1.8;
      case Goal.maintain:
        return 1.6;
    }
  }

  /// Macros in grams for a calorie target:
  ///  - protein = weight × g/kg                (4 kcal per gram)
  ///  - fat     = 25% of the calories / 9      (9 kcal per gram)
  ///  - carbs   = the remaining calories / 4   (4 kcal per gram)
  static ({double protein, double fat, double carbs}) macros(
    double kcal,
    double weightKg,
    Goal goal,
  ) {
    final protein = weightKg * proteinPerKg(goal);
    final fat = kcal * 0.25 / 9;
    final carbs = (kcal - protein * 4 - fat * 9) / 4;
    return (protein: protein, fat: fat, carbs: carbs < 0 ? 0 : carbs);
  }

  /// BMI = weight(kg) / height(m)².
  static double bmi(double weightKg, double heightCm) {
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  /// WHO categories: < 18.5 underweight · 18.5–24.9 normal ·
  /// 25–29.9 overweight · ≥ 30 obese.
  static BmiCategory bmiCategory(double bmi) {
    if (bmi < 18.5) return BmiCategory.underweight;
    if (bmi < 25) return BmiCategory.normal;
    if (bmi < 30) return BmiCategory.overweight;
    return BmiCategory.obese;
  }

  /// Safe speed of change: lose 0.5 kg/week, gain 0.25 kg/week
  /// (slow gain = more muscle, less fat).
  static double weeklyChange(Goal goal) {
    switch (goal) {
      case Goal.lose:
        return 0.5;
      case Goal.gain:
        return 0.25;
      case Goal.maintain:
        return 0;
    }
  }

  /// Number of weeks to go from [current] to [target] at the safe speed.
  static int weeksToTarget(double current, double target, Goal goal) {
    final rate = weeklyChange(goal);
    if (rate == 0) return 0;
    return ((current - target).abs() / rate).ceil();
  }

  /// All the targets for a Gym profile.
  static NutritionTargets compute(GymProfile p) {
    final b = bmr(
      weightKg: p.weightKg,
      heightCm: p.heightCm,
      age: p.age,
      sex: p.sex,
    );
    final t = tdee(b, p.activityLevel);
    final kcal = targetKcal(t, p.goal, p.sex);
    final m = macros(kcal, p.weightKg, p.goal);
    final i = bmi(p.weightKg, p.heightCm);
    return NutritionTargets(
      bmr: b,
      tdee: t,
      kcal: kcal,
      proteinG: m.protein,
      fatG: m.fat,
      carbsG: m.carbs,
      bmi: i,
      bmiCategory: bmiCategory(i),
      weeklyChangeKg: weeklyChange(p.goal),
      weeksToTarget: weeksToTarget(p.weightKg, p.targetWeightKg, p.goal),
    );
  }
}
