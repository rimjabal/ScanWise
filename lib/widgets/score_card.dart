import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/score_level.dart';
import '../models/score_result.dart';
import '../theme.dart';
import 'effects/score_gauge.dart';

/// Height shared by both faces of the flip card, so the flip looks right.
double scoreCardHeight({required bool withPersonal}) =>
    withPersonal ? 392 : 316;

/// Front face of the flip: shown while we load and compute.
class AnalyzingCard extends StatelessWidget {
  final double height;
  const AnalyzingCard({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).analyzing,
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            minHeight: 2,
            color: theme.colorScheme.onSurface,
            backgroundColor: theme.dividerColor,
          ),
        ],
      ),
    );
  }
}

/// Back face of the flip: gauge, serif verdict word, and General vs Your score.
class ScoreCard extends StatelessWidget {
  final ScoreResult score;
  final bool showPersonal;
  final bool animate; // start the gauge once the flip is done

  const ScoreCard({
    super.key,
    required this.score,
    required this.showPersonal,
    required this.animate,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final level = ScoreLevel.fromScore(score.general);
    final color = AppColors.forLevel(level);

    return Container(
      height: scoreCardHeight(withPersonal: showPersonal),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScoreGauge(
                score: score.general,
                color: color,
                size: 196,
                start: animate,
              ),
              const Spacer(),
              // Small editorial meta on the other side.
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    t.generalScore.toUpperCase(),
                    style: theme.textTheme.labelSmall,
                  ),
                  if (score.estimated) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.estimated.toUpperCase(),
                      style: AppTheme.mono(size: 11, color: AppColors.poor),
                    ),
                  ],
                ],
              ),
            ],
          ),
          // The serif verdict word, in the level color.
          Text(
            levelLabel(t, level),
            style: theme.textTheme.displayMedium?.copyWith(color: color),
          ),
          if (showPersonal) ...[
            const Spacer(),
            const Divider(),
            const SizedBox(height: 12),
            _ScorePair(score: score),
          ],
        ],
      ),
    );
  }
}

/// "General 62 | Your score 48"
class _ScorePair extends StatelessWidget {
  final ScoreResult score;
  const _ScorePair({required this.score});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget number(String label, int value, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: AppTheme.mono(
              size: 34,
              weight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );

    return IntrinsicHeight(
      child: Row(
        children: [
          number(t.generalScore, score.general, theme.colorScheme.onSurface),
          VerticalDivider(width: 32, color: theme.dividerColor),
          number(
            t.yourScore,
            score.personal,
            AppColors.forScore(score.personal),
          ),
        ],
      ),
    );
  }
}
