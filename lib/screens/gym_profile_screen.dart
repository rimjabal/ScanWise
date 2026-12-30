import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/gym_profile.dart';
import '../services/profile_service.dart';

/// Form for the Gym section: age, sex, height, weight, target weight,
/// activity level and goal. Saved in the Supabase profile.
class GymProfileScreen extends StatefulWidget {
  const GymProfileScreen({super.key});

  @override
  State<GymProfileScreen> createState() => _GymProfileScreenState();
}

class _GymProfileScreenState extends State<GymProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _target = TextEditingController();
  Sex _sex = Sex.male;
  Goal _goal = Goal.maintain;
  int _activity = 2;

  @override
  void initState() {
    super.initState();
    // Pre-fill with the saved values, if any.
    final gym = ProfileService.instance.current?.gym;
    if (gym != null) {
      _age.text = '${gym.age}';
      _height.text = _clean(gym.heightCm);
      _weight.text = _clean(gym.weightKg);
      _target.text = _clean(gym.targetWeightKg);
      _sex = gym.sex;
      _goal = gym.goal;
      _activity = gym.activityLevel;
    }
  }

  @override
  void dispose() {
    for (final c in [_age, _height, _weight, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _clean(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  static double? _number(String? s) =>
      double.tryParse((s ?? '').trim().replaceAll(',', '.'));

  /// Validator: a number between [min] and [max].
  String? Function(String?) _range(AppLocalizations t, double min, double max) {
    return (value) {
      final n = _number(value);
      if (n == null || n < min || n > max) {
        return t.numberBetween(_clean(min), _clean(max));
      }
      return null;
    };
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;

    final weight = _number(_weight.text)!;
    final gym = GymProfile(
      age: _number(_age.text)!.round(),
      sex: _sex,
      heightCm: _number(_height.text)!,
      weightKg: weight,
      // Empty target = keep the current weight.
      targetWeightKg: _number(_target.text) ?? weight,
      activityLevel: _activity,
      goal: _goal,
    );
    final user = ProfileService.instance.current!;
    final online = await ProfileService.instance.save(user.copyWith(gym: gym));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(online ? t.profileSaved : t.profileSavedOffline)),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final activityLabels = [
      t.activity1,
      t.activity2,
      t.activity3,
      t.activity4,
      t.activity5,
    ];

    Widget number(
      TextEditingController c,
      String label,
      String unit,
      String? Function(String?) validator,
    ) => TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: unit),
      validator: validator,
    );

    return Scaffold(
      appBar: AppBar(title: Text(t.gymProfile)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(t.gymProfileIntro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            SegmentedButton<Sex>(
              segments: [
                ButtonSegment(value: Sex.male, label: Text(t.male)),
                ButtonSegment(value: Sex.female, label: Text(t.female)),
              ],
              selected: {_sex},
              onSelectionChanged: (s) => setState(() => _sex = s.first),
            ),
            const SizedBox(height: 16),
            number(_age, t.age, t.years, _range(t, 10, 100)),
            const SizedBox(height: 16),
            number(_height, t.height, 'cm', _range(t, 100, 250)),
            const SizedBox(height: 16),
            number(_weight, t.weight, 'kg', _range(t, 25, 300)),
            const SizedBox(height: 16),
            number(
              _target,
              t.targetWeight,
              'kg',
              (v) => (v == null || v.trim().isEmpty)
                  ? null // optional
                  : _range(t, 25, 300)(v),
            ),
            const SizedBox(height: 28),
            Text(t.goal.toUpperCase(), style: theme.textTheme.labelSmall),
            const SizedBox(height: 8),
            SegmentedButton<Goal>(
              // No check mark: "Maintenir" needs the room.
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: Goal.lose, label: Text(t.goalLose)),
                ButtonSegment(
                  value: Goal.maintain,
                  label: FittedBox(child: Text(t.goalMaintain)),
                ),
                ButtonSegment(value: Goal.gain, label: Text(t.goalGain)),
              ],
              selected: {_goal},
              onSelectionChanged: (s) => setState(() => _goal = s.first),
            ),
            const SizedBox(height: 28),
            Text(
              t.activityLevel.toUpperCase(),
              style: theme.textTheme.labelSmall,
            ),
            // 5 levels, from sedentary to very active.
            RadioGroup<int>(
              groupValue: _activity,
              onChanged: (v) => setState(() => _activity = v!),
              child: Column(
                children: [
                  for (var level = 1; level <= 5; level++)
                    RadioListTile<int>(
                      value: level,
                      contentPadding: EdgeInsets.zero,
                      title: Text(activityLabels[level - 1]),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: Text(t.save)),
          ],
        ),
      ),
    );
  }
}
