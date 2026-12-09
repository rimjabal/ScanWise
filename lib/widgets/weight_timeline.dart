import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/gym_profile.dart';
import '../theme.dart';

/// "80 kg → 75 kg in about 10 weeks", then a few milestones
/// (every quarter of the way) with their estimated date and weight.
class WeightTimeline extends StatelessWidget {
  final double currentKg;
  final double targetKg;
  final double weeklyChangeKg; // 0.25 or 0.5
  final int weeks;
  final Goal goal;

  const WeightTimeline({
    super.key,
    required this.currentKg,
    required this.targetKg,
    required this.weeklyChangeKg,
    required this.weeks,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();

    if (goal == Goal.maintain || weeks == 0) {
      return Text(t.timelineMaintain, style: theme.textTheme.bodyMedium);
    }

    // 4 milestones: 25%, 50%, 75%, 100% of the weeks.
    final direction = targetKg < currentKg ? -1 : 1;
    final milestones = {
      for (final f in [0.25, 0.5, 0.75, 1.0]) (weeks * f).ceil(),
    }.where((w) => w > 0).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(_kg(currentKg), style: AppTheme.mono(size: 22)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(height: 1, color: theme.dividerColor),
              ),
            ),
            Text(
              _kg(targetKg),
              style: AppTheme.mono(
                size: 22,
                weight: FontWeight.w600,
                color: AppColors.excellent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          t.timelineSummary(weeks.toString(), weeklyChangeKg.toString()),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        for (final week in milestones) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    t.weekN(week.toString()),
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMd(locale)
                        .format(DateTime.now().add(Duration(days: week * 7))),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                // Expected weight that week (never past the target).
                Text(
                  _kg(
                    week >= weeks
                        ? targetKg
                        : currentKg + direction * weeklyChangeKg * week,
                  ),
                  style: AppTheme.mono(size: 14),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _kg(double kg) => '${kg.toStringAsFixed(1)} kg';
}
