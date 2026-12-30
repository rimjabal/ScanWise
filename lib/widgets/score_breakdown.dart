import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/score_result.dart';
import '../theme.dart';

/// Explains how the score was computed:
/// the 3 parts of the food formula, then the personal adjustments.
class ScoreBreakdown extends StatelessWidget {
  final ScoreResult score;

  const ScoreBreakdown({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final adjustments = score.adjustments;

    Widget row(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          Text(value, style: AppTheme.mono(size: 14, color: color)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // value × weight = points, for each part of the formula.
        row(
          t.nutrition,
          '${score.nutritionPart} × 0.6 = ${(score.nutritionPart * 0.6).toStringAsFixed(1)}',
        ),
        const Divider(),
        row(
          t.additives,
          '${score.additivesPart} × 0.3 = ${(score.additivesPart * 0.3).toStringAsFixed(1)}',
        ),
        const Divider(),
        row(
          t.organic,
          '${score.organic ? 100 : 0} × 0.1 = ${score.organic ? '10.0' : '0.0'}',
        ),
        const Divider(),
        // The ceiling that lowered the score, if any: "≤ 35".
        if (score.cap != null)
          row(
            capLabel(t, score.cap!),
            '≤ ${score.capValue}',
            color: AppColors.bad,
          ),
        // Personal adjustments: "-15  Rich in sugar (diabetic profile)".
        for (final note in adjustments)
          row(
            noteLabel(t, note.type),
            note.delta > 0 ? '+${note.delta}' : '${note.delta}',
            color: note.delta > 0 ? AppColors.excellent : AppColors.bad,
          ),
      ],
    );
  }
}
