import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/meal_plan.dart';
import '../models/product.dart';
import '../services/ai_service.dart';
import '../services/feedback_service.dart';
import '../services/gym_service.dart';
import '../services/nutrition_calc_service.dart';
import '../services/personal_score_service.dart';
import '../services/profile_service.dart';
import '../theme.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/allergy_banner.dart';
import '../widgets/feedback_buttons.dart';
import '../widgets/meal_card.dart';
import '../widgets/medical_disclaimer.dart';
import '../widgets/section_title.dart';
import '../widgets/sources_list.dart';

/// A 1-day meal plan made by the AI server for the Gym targets, plus the plans
/// the user saved (Supabase meal_plans).
class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  MealPlan? _plan;
  bool _loading = false;
  bool _aiFailed = false;
  List<String> _allergensInPlan = [];
  List<MealPlan> _saved = [];

  NutritionTargets? get _targets {
    final gym = ProfileService.instance.current?.gym;
    return gym == null ? null : NutritionCalcService.compute(gym);
  }

  @override
  void initState() {
    super.initState();
    _generate();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await GymService.savedMealPlans();
      if (mounted) setState(() => _saved = saved);
    } catch (_) {
      // offline: no saved plans shown
    }
  }

  /// Asks the AI server for a plan. Safety net (BF16): we check the plan
  /// ourselves against the user's allergies (same keyword rules as the
  /// scanner) and ask again (max 2 times) if the AI made a mistake.
  /// A plan without meals carries the server's message (plan.notice).
  Future<void> _generate() async {
    final targets = _targets;
    if (targets == null) return;
    setState(() {
      _loading = true;
      _aiFailed = false;
    });

    MealPlan? plan;
    var allergens = <String>[];
    for (var attempt = 0; attempt < 3; attempt++) {
      plan = await AiService.generateMealPlan(
        targets,
        ProfileService.instance.current,
      );
      if (plan == null || plan.meals.isEmpty) break;
      allergens = _allergensIn(plan);
      if (allergens.isEmpty) break;
    }
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _allergensInPlan = allergens;
      _aiFailed = plan == null;
      _loading = false;
    });
  }

  /// The user's allergens found in the foods of the plan.
  List<String> _allergensIn(MealPlan plan) {
    final profile = ProfileService.instance.current;
    if (profile == null) return [];
    final allFoods = plan.meals.expand((m) => m.foods).join(', ');
    final check = PersonalScoreService.checkAllergies(
      Product(barcode: 'plan', name: '', ingredientsText: allFoods),
      profile,
    );
    return check.contains;
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    try {
      await GymService.saveMealPlan(_plan!);
      await _loadSaved();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.mealPlanSaved)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.errorNetwork)));
    }
  }

  Future<void> _delete(MealPlan plan) async {
    try {
      await GymService.deleteMealPlan(plan.id!);
      await _loadSaved();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final targets = _targets;
    final plan = _plan;
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      appBar: AppBar(title: Text(t.mealPlan)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(
            plan?.title.isNotEmpty == true ? plan!.title : t.mealPlanTitle,
            style: theme.textTheme.displaySmall,
          ),
          if (targets != null) ...[
            const SizedBox(height: 10),
            Text(
              '${t.dailyTarget}: ${targets.kcal.round()} kcal · '
              'P ${targets.proteinG.round()} g · C ${targets.carbsG.round()} g · '
              'F ${targets.fatG.round()} g',
              style: AppTheme.mono(size: 12),
            ),
          ],
          const MedicalDisclaimer(),
          const SizedBox(height: 20),
          if (_loading)
            Text(t.mealPlanLoading, style: theme.textTheme.bodyLarge)
          else if (_aiFailed)
            AiUnavailableNote(text: t.aiUnavailableMealPlan)
          else if (plan != null && plan.meals.isEmpty)
            AiUnavailableNote(text: plan.notice ?? t.aiUnavailableMealPlan)
          else if (plan != null) ...[
            if (_allergensInPlan.isNotEmpty) ...[
              AllergyBanner(allergens: _allergensInPlan),
              const SizedBox(height: 12),
            ],
            for (final meal in plan.meals) MealCard(meal: meal),
            const SizedBox(height: 4),
            // Total of the plan next to the target.
            Text(
              '${t.total}: ${plan.kcal} kcal · P ${plan.protein} g · '
              'C ${plan.carbs} g · F ${plan.fat} g',
              style: AppTheme.mono(size: 13, weight: FontWeight.w600),
            ),
            SourcesList(sources: plan.sources),
            if (plan.sources.isNotEmpty)
              FeedbackButtons(
                // A new plan = new buttons (not the vote of the last one).
                key: ObjectKey(plan),
                kind: FeedbackKind.mealPlan,
                answer: [
                  for (final m in plan.meals)
                    '${m.meal}: ${m.foods.join(', ')}',
                ].join('\n'),
                sources: plan.sources,
              ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _generate,
                  icon: const Icon(Icons.refresh),
                  label: Text(t.regenerate),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: (plan == null || plan.meals.isEmpty || _loading)
                      ? null
                      : _save,
                  icon: const Icon(Icons.favorite_outline),
                  label: Text(t.save),
                ),
              ),
            ],
          ),
          if (_saved.isNotEmpty) ...[
            SectionTitle(t.savedMealPlans, trailing: '${_saved.length}'),
            for (final saved in _saved) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(saved.title.isEmpty ? t.mealPlan : saved.title),
                subtitle: Text(
                  '${saved.kcal} kcal · '
                  '${saved.createdAt == null ? '' : DateFormat.yMMMd(locale).format(saved.createdAt!)}',
                ),
                onTap: () => setState(() {
                  _plan = saved;
                  _allergensInPlan = _allergensIn(saved);
                }),
                trailing: IconButton(
                  tooltip: t.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(saved),
                ),
              ),
              const Divider(),
            ],
          ],
        ],
      ),
    );
  }
}
