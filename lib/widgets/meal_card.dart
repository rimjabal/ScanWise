import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/meal_plan.dart';
import '../theme.dart';

/// One meal of a plan: name, foods, then "520 kcal · P 35 · C 60 · F 15".
class MealCard extends StatelessWidget {
  final Meal meal;
  const MealCard({super.key, required this.meal});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  _mealName(t, meal.meal),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              Text('${meal.kcal} kcal', style: AppTheme.mono(size: 16)),
            ],
          ),
          const SizedBox(height: 10),
          for (final food in meal.foods)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text('· $food', style: theme.textTheme.bodyLarge),
            ),
          const SizedBox(height: 10),
          Text(
            'P ${meal.protein} g  ·  C ${meal.carbs} g  ·  F ${meal.fat} g',
            style: AppTheme.mono(
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  /// "breakfast" -> "Petit-déjeuner" (the AI server always sends the English key).
  static String _mealName(AppLocalizations t, String key) {
    switch (key) {
      case 'breakfast':
        return t.mealBreakfast;
      case 'lunch':
        return t.mealLunch;
      case 'snack':
        return t.mealSnack;
      case 'dinner':
        return t.mealDinner;
      default:
        return key;
    }
  }
}
