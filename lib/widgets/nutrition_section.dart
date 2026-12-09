import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/nutriments.dart';
import '../models/score_level.dart';
import '../theme.dart';
import 'nutrient_bar.dart';

/// Positives (fiber, protein, fruits & veg) and negatives (calories, sugar,
/// saturated fat, salt), per 100 g, each with a colored bar.
///
/// Colors use the UK "traffic light" thresholds (per 100 g):
///   sugar 5 / 22.5 g · saturated fat 1.5 / 5 g · salt 0.3 / 1.5 g
///   calories 160 / 560 kcal · fiber 3 / 6 g · protein 8 / 16 g
class NutritionSection extends StatelessWidget {
  final Nutriments n;
  const NutritionSection({super.key, required this.n});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (!n.hasData) {
      return Text(t.noNutritionData, style: theme.textTheme.bodyMedium);
    }

    final positives = <Widget>[
      if (n.fiber != null) _good(t.fiber, n.fiber!, 'g', 3, 6, 10),
      if (n.proteins != null) _good(t.protein, n.proteins!, 'g', 8, 16, 30),
      if (n.fruitsVeg != null)
        _good(t.fruitsVeg, n.fruitsVeg!, '%', 40, 80, 100),
    ];
    final negatives = <Widget>[
      if (n.energyKcal != null)
        _bad(t.calories, n.energyKcal!, 'kcal', 160, 560, 800),
      if (n.sugars != null) _bad(t.sugar, n.sugars!, 'g', 5, 22.5, 45),
      if (n.saturatedFat != null)
        _bad(t.saturatedFat, n.saturatedFat!, 'g', 1.5, 5, 10),
      if (n.salt != null) _bad(t.salt, n.salt!, 'g', 0.3, 1.5, 3),
    ];

    Widget group(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(title.toUpperCase(), style: theme.textTheme.labelSmall),
        ...rows,
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (positives.isNotEmpty) group(t.positives, positives),
        if (negatives.isNotEmpty) ...[
          const SizedBox(height: 16),
          group(t.negatives, negatives),
        ],
      ],
    );
  }

  /// A "positive" nutrient: the more, the better.
  Widget _good(
    String label,
    double v,
    String unit,
    double ok,
    double great,
    double max,
  ) {
    final level = v >= great
        ? ScoreLevel.excellent
        : v >= ok
        ? ScoreLevel.good
        : ScoreLevel.poor;
    return NutrientBar(
      label: label,
      value: _format(v, unit),
      fraction: v / max,
      color: AppColors.forLevel(level),
    );
  }

  /// A "negative" nutrient: the less, the better.
  Widget _bad(
    String label,
    double v,
    String unit,
    double low,
    double high,
    double max,
  ) {
    final ScoreLevel level;
    if (v <= low) {
      level = ScoreLevel.excellent;
    } else if (v <= (low + high) / 2) {
      level = ScoreLevel.good;
    } else if (v <= high) {
      level = ScoreLevel.poor;
    } else {
      level = ScoreLevel.bad;
    }
    return NutrientBar(
      label: label,
      value: _format(v, unit),
      fraction: v / max,
      color: AppColors.forLevel(level),
    );
  }

  String _format(double v, String unit) {
    final text = v >= 100 ? v.round().toString() : v.toStringAsFixed(1);
    return '$text $unit';
  }
}
