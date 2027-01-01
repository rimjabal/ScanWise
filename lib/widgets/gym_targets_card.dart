import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/nutrition_calc_service.dart';
import '../theme.dart';
import 'effects/macro_ring.dart';

/// Daily targets: huge kcal number, 3D macro ring with the grams,
/// BMI with its category, BMR and TDEE.
class GymTargetsCard extends StatelessWidget {
  final NutritionTargets targets;
  const GymTargetsCard({super.key, required this.targets});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final x = targets;

    Widget macroLine(String label, double grams, Color color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 10, height: 10, color: color),
          const SizedBox(width: 8),
          // A long word gets smaller instead of being cut in two.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
          ),
          const SizedBox(width: 6),
          Text('${grams.round()} g', style: AppTheme.mono(size: 15)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.dailyTarget.toUpperCase(), style: theme.textTheme.labelSmall),
          // Huge mono number, like the product score.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${x.kcal.round()}',
                style: AppTheme.mono(size: 72, weight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(t.kcalPerDay, style: AppTheme.mono(size: 14)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              MacroRing(
                proteinG: x.proteinG,
                carbsG: x.carbsG,
                fatG: x.fatG,
                size: 130,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    macroLine(t.protein, x.proteinG, AppColors.protein),
                    macroLine(t.carbs, x.carbsG, AppColors.carbs),
                    macroLine(t.fat, x.fatG, AppColors.fat),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${t.bmi} ${x.bmi.toStringAsFixed(1)}',
                  style: AppTheme.mono(size: 15),
                ),
              ),
              Text(
                _bmiLabel(t, x.bmiCategory),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: x.bmiCategory == BmiCategory.normal
                      ? AppColors.excellent
                      : AppColors.poor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'BMR ${x.bmr.round()} kcal  ·  TDEE ${x.tdee.round()} kcal',
            style: AppTheme.mono(
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static String _bmiLabel(AppLocalizations t, BmiCategory c) {
    switch (c) {
      case BmiCategory.underweight:
        return t.bmiUnderweight;
      case BmiCategory.normal:
        return t.bmiNormal;
      case BmiCategory.overweight:
        return t.bmiOverweight;
      case BmiCategory.obese:
        return t.bmiObese;
    }
  }
}
