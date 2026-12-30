import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/food_item.dart';
import '../models/gym_logs.dart';
import '../models/meal_plan.dart';
import 'profile_service.dart';
import 'supabase_service.dart';

/// Gym data in Supabase: food tracker (food_logs), weight history
/// (weight_logs) and saved meal plans (meal_plans).
/// Every table has Row Level Security: a user only sees their own rows.
/// These features need internet: methods throw when offline and the
/// screens show a SnackBar.
class GymService {
  static SupabaseClient get _db => SupabaseService.client;
  static String get _uid => SupabaseService.userId ?? '';

  // ------------------------------------------------------- food tracker

  /// "Add to today": saves [grams] of [food] with its computed macros.
  static Future<void> addFood(FoodItem food, String name, double grams) async {
    final n = food.per100g.forGrams(grams);
    await _db.from('food_logs').insert({
      'user_id': _uid,
      'food_name': name,
      'grams': grams,
      'kcal': n.kcal,
      'protein': n.protein,
      'carbs': n.carbs,
      'fat': n.fat,
      'source': switch (food.source) {
        FoodSource.local => 'local',
        FoodSource.openFoodFacts => 'openfoodfacts',
        FoodSource.ai => 'ai',
      },
    });
  }

  /// Foods added since midnight (local time).
  static Future<List<FoodLog>> todayFoods() async {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final rows = await _db
        .from('food_logs')
        .select()
        .eq('user_id', _uid)
        .gte('created_at', midnight.toUtc().toIso8601String())
        // In the order they were added (Supabase's default is newest first).
        .order('created_at', ascending: true);
    return rows.map(FoodLog.fromRow).toList();
  }

  static Future<void> deleteFood(String id) =>
      _db.from('food_logs').delete().eq('id', id);

  // ------------------------------------------------------------- weight

  /// Saves today's weight (one value per day: a second entry replaces
  /// the first) and updates the weight of the Gym profile.
  static Future<void> logWeight(double kg) async {
    final now = DateTime.now();
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _db.from('weight_logs').upsert({
      'user_id': _uid,
      'weight_kg': kg,
      'logged_on': day,
    }, onConflict: 'user_id,logged_on');

    final profile = ProfileService.instance.current;
    final gym = profile?.gym;
    if (profile != null && gym != null) {
      await ProfileService.instance.save(
        profile.copyWith(gym: gym.copyWith(weightKg: kg)),
      );
    }
  }

  /// All the weights, oldest first (for the chart).
  static Future<List<WeightLog>> weights() async {
    final rows = await _db
        .from('weight_logs')
        .select()
        .eq('user_id', _uid)
        // Oldest first: the chart starts at the first weight.
        // (Supabase's default is newest first.)
        .order('logged_on', ascending: true);
    return rows.map(WeightLog.fromRow).toList();
  }

  // --------------------------------------------------------- meal plans

  static Future<void> saveMealPlan(MealPlan plan) async {
    await _db.from('meal_plans').insert({
      'user_id': _uid,
      'title': plan.title,
      'kcal': plan.kcal,
      'plan': plan.toJson(), // stored as jsonb
    });
  }

  static Future<List<MealPlan>> savedMealPlans() async {
    final rows = await _db
        .from('meal_plans')
        .select()
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    return rows.map(MealPlan.fromRow).toList();
  }

  static Future<void> deleteMealPlan(String id) =>
      _db.from('meal_plans').delete().eq('id', id);
}
