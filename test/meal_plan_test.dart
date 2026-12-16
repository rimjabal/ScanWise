import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:scanwise/models/meal_plan.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/personal_score_service.dart';

/// Meal plans: reading the AI server's JSON, and the allergy safety net that
/// checks the plan before showing it.
void main() {
  // The kind of JSON the AI server returns.
  final json = {
    'title': 'Ftour marocain',
    'meals': [
      {
        'meal': 'breakfast',
        'foods': ['2 oeufs', '1 msemen', '1 verre de raib'],
        'kcal': 620,
        'protein': 30,
        'carbs': 60,
        'fat': 27,
      },
      {
        'meal': 'lunch',
        'foods': ['200 g lentilles', '100 g khobz complet'],
        'kcal': 560.4, // decimals are rounded
        'protein': 28,
        'carbs': 90,
        'fat': 8,
      },
    ],
  };

  test('AI server JSON -> MealPlan, with totals', () {
    final plan = MealPlan.fromJson(json);
    expect(plan.title, 'Ftour marocain');
    expect(plan.meals.length, 2);
    expect(plan.meals.first.foods, contains('1 msemen'));
    expect(plan.kcal, 620 + 560);
    expect(plan.protein, 58);
    // Saved to Supabase and read back = same plan.
    final copy = MealPlan.fromJson(plan.toJson());
    expect(copy.kcal, plan.kcal);
  });

  test('safety net finds an allergen the AI should not have used', () {
    final plan = MealPlan.fromJson(json);
    const user = UserProfile(
      id: 'u',
      name: 'T',
      email: 't@t.t',
      allergies: {Allergen.eggs},
    );
    final foods = plan.meals.expand((m) => m.foods).join(', ');
    final check = PersonalScoreService.checkAllergies(
      Product(barcode: 'plan', name: '', ingredientsText: foods),
      user,
    );
    expect(check.contains, ['eggs']); // "2 oeufs"
  });
}
