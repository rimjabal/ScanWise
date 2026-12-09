import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/food_item.dart';
import '../models/score_result.dart';
import '../services/personal_score_service.dart';
import '../services/profile_service.dart';
import '../theme.dart';
import 'allergy_banner.dart';
import 'health_notes.dart';
import 'medical_disclaimer.dart';
import 'nutrient_bar.dart';
import 'profile_warning_banner.dart';

/// Result of a food search: quantity slider, kcal, macros, warnings and
/// the "Add to today" button. All numbers are recomputed live from the
/// per-100 g values when the quantity changes.
class FoodResultCard extends StatelessWidget {
  final FoodItem food;
  final double grams;
  final ValueChanged<double> onGramsChanged;
  final VoidCallback? onAdd; // null while saving

  const FoodResultCard({
    super.key,
    required this.food,
    required this.grams,
    required this.onGramsChanged,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final n = food.per100g.forGrams(grams);
    final unit = food.unitGrams;

    // Same personal rules as for scanned products (allergies, salt…).
    final check = PersonalScoreService.apply(
      const ScoreResult(general: 50, personal: 50),
      food.toProduct(),
      ProfileService.instance.current,
    );
    final hasWarning =
        check.notes.isNotEmpty ||
        check.allergyContains.isNotEmpty ||
        check.allergyTraces.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Allergies first: the most important information.
        if (check.allergyContains.isNotEmpty)
          AllergyBanner(allergens: check.allergyContains)
        else if (check.allergyTraces.isNotEmpty)
          AllergyBanner(allergens: check.allergyTraces, tracesOnly: true),
        const SizedBox(height: 16),
        Text(food.name(lang), style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          _sourceLabel(t),
          style: food.source == FoodSource.ai
              ? AppTheme.mono(size: 12, color: AppColors.poor)
              : theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 20),

        // Quantity: slider + optional "- 1 piece +" buttons.
        Row(
          children: [
            Text(t.quantity, style: theme.textTheme.labelMedium),
            const Spacer(),
            Text(
              unit == null
                  ? '${grams.round()} g'
                  : '${grams.round()} g  ·  ${_pieces(grams / unit)} × ${unit.round()} g',
              style: AppTheme.mono(size: 14),
            ),
          ],
        ),
        Row(
          children: [
            if (unit != null)
              IconButton(
                icon: const Icon(Icons.remove),
                onPressed: grams > unit
                    ? () => onGramsChanged(grams - unit)
                    : null,
              ),
            Expanded(
              child: Slider(
                value: grams.clamp(5, 1000),
                min: 5,
                max: 1000,
                divisions: 199, // steps of 5 g
                onChanged: (v) => onGramsChanged(v.roundToDouble()),
              ),
            ),
            if (unit != null)
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => onGramsChanged(grams + unit),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Big kcal number.
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${n.kcal.round()}',
              style: AppTheme.mono(size: 64, weight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('kcal', style: AppTheme.mono(size: 16)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Bars: each macro's share of the total weight of the macros.
        NutrientBar(
          label: t.protein,
          value: '${n.protein.toStringAsFixed(1)} g',
          fraction: _share(n.protein, n),
          color: AppColors.protein,
        ),
        NutrientBar(
          label: t.carbs,
          value: '${n.carbs.toStringAsFixed(1)} g',
          fraction: _share(n.carbs, n),
          color: AppColors.carbs,
        ),
        NutrientBar(
          label: t.fat,
          value: '${n.fat.toStringAsFixed(1)} g',
          fraction: _share(n.fat, n),
          color: AppColors.fat,
        ),
        const SizedBox(height: 8),
        Text(
          '${t.fiber} ${n.fiber.toStringAsFixed(1)} g  ·  '
          '${t.sugar} ${n.sugar.toStringAsFixed(1)} g  ·  '
          '${t.salt} ${n.salt.toStringAsFixed(2)} g',
          style: AppTheme.mono(
            size: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),

        // Warnings from the user's health conditions.
        if (check.hasConflict) ...[
          const SizedBox(height: 16),
          ProfileWarningBanner(conflicts: check.conflicts),
        ],
        for (final note in check.adjustments)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '· ${noteLabel(t, note.type)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: note.delta < 0 ? AppColors.bad : AppColors.excellent,
              ),
            ),
          ),
        if (check.infoNotes.isNotEmpty) ...[
          const SizedBox(height: 16),
          HealthNotes(notes: check.infoNotes),
        ],
        if (hasWarning) const MedicalDisclaimer(),

        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_task_outlined),
          label: Text(t.addToToday),
        ),
      ],
    );
  }

  String _sourceLabel(AppLocalizations t) {
    switch (food.source) {
      case FoodSource.local:
        return t.sourceLocal;
      case FoodSource.openFoodFacts:
        return t.sourceOpenFoodFacts;
      case FoodSource.ai:
        return t.estimatedByAi.toUpperCase();
    }
  }

  static double _share(double grams, FoodNutrients n) {
    final total = n.protein + n.carbs + n.fat;
    return total == 0 ? 0 : grams / total;
  }

  static String _pieces(double p) =>
      p == p.roundToDouble() ? '${p.round()}' : p.toStringAsFixed(1);
}
