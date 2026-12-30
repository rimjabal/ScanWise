import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../services/nutrition_calc_service.dart';
import '../services/profile_service.dart';
import '../widgets/daily_tracker_card.dart';
import '../widgets/gym_targets_card.dart';
import '../widgets/medical_disclaimer.dart';
import '../widgets/section_title.dart';
import '../widgets/weight_progress_card.dart';
import '../widgets/weight_timeline.dart';

/// The Gym section: daily calories and macros, weight timeline,
/// today's food tracker, meal plan and weight progress.
///
/// [embedded] = shown inside the Home bottom tab (no AppBar of its own).
class GymScreen extends StatefulWidget {
  final bool embedded;
  const GymScreen({super.key, this.embedded = false});

  @override
  State<GymScreen> createState() => _GymScreenState();
}

class _GymScreenState extends State<GymScreen> {
  Future<void> _editProfile() async {
    await Navigator.pushNamed(context, AppRoutes.gymProfile);
    setState(() {}); // the profile may have changed: recompute
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final gym = ProfileService.instance.current?.gym;

    final Widget body;
    if (gym == null) {
      // First time: explain and open the form.
      body = ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(t.gymTitle, style: theme.textTheme.displaySmall),
          const SizedBox(height: 12),
          Text(t.gymIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 28),
          FilledButton(onPressed: _editProfile, child: Text(t.setUpGymProfile)),
          const MedicalDisclaimer(),
        ],
      );
    } else {
      final targets = NutritionCalcService.compute(gym);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(t.gymTitle, style: theme.textTheme.displaySmall),
          const SizedBox(height: 20),
          GymTargetsCard(targets: targets),
          const MedicalDisclaimer(),
          SectionTitle(t.targetWeightTimeline),
          WeightTimeline(
            currentKg: gym.weightKg,
            targetKg: gym.targetWeightKg,
            weeklyChangeKg: targets.weeklyChangeKg,
            weeks: targets.weeksToTarget,
            goal: gym.goal,
          ),
          SectionTitle(t.today),
          DailyTrackerCard(targets: targets),
          SectionTitle(t.mealPlan, trailing: t.aiBadge),
          Text(t.mealPlanIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.mealPlan),
            icon: const Icon(Icons.restaurant_menu_outlined),
            label: Text(t.generateMealPlan),
          ),
          SectionTitle(t.progress),
          WeightProgressCard(
            targetKg: gym.targetWeightKg,
            // New weight -> recompute calories and timeline.
            onWeightLogged: () => setState(() {}),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.tune_outlined),
              label: Text(t.editGymProfile),
            ),
          ),
        ],
      );
    }

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(t.gym)),
      body: body,
    );
  }
}
