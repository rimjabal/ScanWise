import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/gym_profile.dart';
import 'package:scanwise/services/nutrition_calc_service.dart';

/// Tests for the Gym calculator (services/nutrition_calc_service.dart).
/// Expected values are computed by hand from the formulas.
void main() {
  group('BMR (Mifflin-St Jeor)', () {
    test('man, 80 kg, 180 cm, 25 years', () {
      // 10×80 + 6.25×180 − 5×25 + 5 = 800 + 1125 − 125 + 5 = 1805
      expect(
        NutritionCalcService.bmr(
          weightKg: 80,
          heightCm: 180,
          age: 25,
          sex: Sex.male,
        ),
        1805,
      );
    });

    test('woman, 60 kg, 165 cm, 30 years', () {
      // 600 + 1031.25 − 150 − 161 = 1320.25
      expect(
        NutritionCalcService.bmr(
          weightKg: 60,
          heightCm: 165,
          age: 30,
          sex: Sex.female,
        ),
        1320.25,
      );
    });
  });

  group('TDEE and goal', () {
    test('TDEE = BMR × activity factor', () {
      expect(NutritionCalcService.tdee(1805, 1), closeTo(2166, 0.01)); // ×1.2
      expect(
        NutritionCalcService.tdee(1805, 3),
        closeTo(2797.75, 0.01),
      ); // ×1.55
      expect(NutritionCalcService.tdee(1805, 5), closeTo(3429.5, 0.01)); // ×1.9
    });

    test('gain +400, lose −500, maintain = TDEE', () {
      expect(NutritionCalcService.targetKcal(2800, Goal.gain, Sex.male), 3200);
      expect(NutritionCalcService.targetKcal(2800, Goal.lose, Sex.male), 2300);
      expect(
        NutritionCalcService.targetKcal(2800, Goal.maintain, Sex.male),
        2800,
      );
    });

    test('losing never goes below the safety floor', () {
      expect(
        NutritionCalcService.targetKcal(1500, Goal.lose, Sex.female),
        1200,
      );
      expect(NutritionCalcService.targetKcal(1700, Goal.lose, Sex.male), 1500);
    });
  });

  group('Macros', () {
    test('protein g/kg, fat 25%, carbs = the rest', () {
      final m = NutritionCalcService.macros(2400, 80, Goal.maintain);
      expect(m.protein, 128); // 80 × 1.6
      expect(m.fat, closeTo(66.67, 0.01)); // 2400 × 0.25 / 9
      // (2400 − 128×4 − 600) / 4 = (2400 − 512 − 600) / 4 = 322
      expect(m.carbs, closeTo(322, 0.01));
      // The 3 macros give back the calories.
      expect(m.protein * 4 + m.fat * 9 + m.carbs * 4, closeTo(2400, 0.01));
    });

    test('protein per kg stays in the 1.6–2.2 range', () {
      for (final goal in Goal.values) {
        final g = NutritionCalcService.proteinPerKg(goal);
        expect(g, inInclusiveRange(1.6, 2.2));
      }
    });
  });

  group('BMI and timeline', () {
    test('BMI and WHO category', () {
      final bmi = NutritionCalcService.bmi(80, 180); // 80 / 1.8²
      expect(bmi, closeTo(24.69, 0.01));
      expect(NutritionCalcService.bmiCategory(bmi), BmiCategory.normal);
      expect(NutritionCalcService.bmiCategory(17), BmiCategory.underweight);
      expect(NutritionCalcService.bmiCategory(27), BmiCategory.overweight);
      expect(NutritionCalcService.bmiCategory(31), BmiCategory.obese);
    });

    test('weeks to target: 5 kg at 0.5 kg/week = 10 weeks', () {
      expect(NutritionCalcService.weeksToTarget(80, 75, Goal.lose), 10);
      expect(NutritionCalcService.weeksToTarget(60, 63, Goal.gain), 12);
      expect(NutritionCalcService.weeksToTarget(70, 70, Goal.maintain), 0);
    });

    test('compute() puts everything together', () {
      const p = GymProfile(
        age: 25,
        sex: Sex.male,
        heightCm: 180,
        weightKg: 80,
        targetWeightKg: 75,
        activityLevel: 3,
        goal: Goal.lose,
      );
      final t = NutritionCalcService.compute(p);
      expect(t.bmr, 1805);
      expect(t.kcal, closeTo(2297.75, 0.01)); // 2797.75 − 500
      expect(t.proteinG, 160); // 80 × 2.0
      expect(t.weeksToTarget, 10);
    });
  });
}
