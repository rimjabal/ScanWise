import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/gym_logs.dart';
import '../routes.dart';
import '../services/gym_service.dart';
import '../services/nutrition_calc_service.dart';
import '../theme.dart';
import 'nutrient_bar.dart';

/// "Today": the foods added today (Supabase food_logs) compared with the
/// Gym targets: kcal and the 3 macros, each with a bar.
class DailyTrackerCard extends StatefulWidget {
  final NutritionTargets targets;
  const DailyTrackerCard({super.key, required this.targets});

  @override
  State<DailyTrackerCard> createState() => _DailyTrackerCardState();
}

class _DailyTrackerCardState extends State<DailyTrackerCard> {
  List<FoodLog>? _foods; // null = loading
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final foods = await GymService.todayFoods();
      if (mounted) setState(() => _foods = foods);
    } catch (_) {
      if (mounted) {
        setState(() {
          _foods = [];
          _offline = true;
        });
      }
    }
  }

  Future<void> _delete(FoodLog food) async {
    setState(() => _foods!.remove(food));
    try {
      await GymService.deleteFood(food.id);
    } catch (_) {
      _load(); // could not delete: reload the real list
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final foods = _foods;
    final x = widget.targets;

    if (foods == null) return const LinearProgressIndicator(minHeight: 2);

    double sum(double Function(FoodLog) pick) =>
        foods.fold(0, (total, f) => total + pick(f));
    final kcal = sum((f) => f.kcal);
    final protein = sum((f) => f.protein);
    final carbs = sum((f) => f.carbs);
    final fat = sum((f) => f.fat);

    String of(double eaten, double target) =>
        '${eaten.round()} / ${target.round()} g';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_offline) Text(t.errorNetwork, style: theme.textTheme.bodySmall),
        // "1240 / 2300 kcal" with a bar (ink when over the target).
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${kcal.round()}',
              style: AppTheme.mono(size: 40, weight: FontWeight.w600),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 6),
              child: Text(
                '/ ${x.kcal.round()} kcal',
                style: AppTheme.mono(size: 14),
              ),
            ),
          ],
        ),
        NutrientBar(
          label: t.calories,
          value: '${(_ratio(kcal, x.kcal) * 100).round()}%',
          fraction: _ratio(kcal, x.kcal),
          color: kcal > x.kcal * 1.05 ? AppColors.bad : AppColors.excellent,
        ),
        NutrientBar(
          label: t.protein,
          value: of(protein, x.proteinG),
          fraction: _ratio(protein, x.proteinG),
          color: AppColors.protein,
        ),
        NutrientBar(
          label: t.carbs,
          value: of(carbs, x.carbsG),
          fraction: _ratio(carbs, x.carbsG),
          color: AppColors.carbs,
        ),
        NutrientBar(
          label: t.fat,
          value: of(fat, x.fatG),
          fraction: _ratio(fat, x.fatG),
          color: AppColors.fat,
        ),
        const SizedBox(height: 8),
        // What was eaten today, with a delete button.
        for (final food in foods)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(food.foodName),
            subtitle: Text(
              '${food.grams.round()} g · ${food.kcal.round()} kcal',
              style: AppTheme.mono(size: 12),
            ),
            trailing: IconButton(
              tooltip: t.delete,
              icon: const Icon(Icons.close),
              onPressed: () => _delete(food),
            ),
          ),
        if (foods.isEmpty && !_offline)
          Text(t.nothingEatenYet, style: theme.textTheme.bodyMedium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () async {
              await Navigator.pushNamed(context, AppRoutes.foodSearch);
              _load(); // the user may have added foods
            },
            icon: const Icon(Icons.add),
            label: Text(t.addFood),
          ),
        ),
      ],
    );
  }

  /// eaten / target, safe when the target is 0 (avoids NaN).
  static double _ratio(double eaten, double target) =>
      target <= 0 ? 0 : eaten / target;
}
