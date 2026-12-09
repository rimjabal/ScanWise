import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/allergen.dart';
import '../models/user_profile.dart';
import '../routes.dart';
import '../services/profile_service.dart';

/// The user picks their health conditions, diets and allergies. They are
/// used to compute "Your score" and the warnings on the product screen.
class ProfileSetupScreen extends StatefulWidget {
  /// True when opened from Settings ("Edit profile").
  final bool isEditing;

  const ProfileSetupScreen({super.key, this.isEditing = false});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late Set<DietTag> _selected;
  late Set<Allergen> _allergies;
  final _otherAllergies = TextEditingController();

  // The two groups shown on screen.
  static const _conditions = [
    DietTag.diabetic,
    DietTag.hypertension,
    DietTag.highCholesterol,
    DietTag.thyroid,
    DietTag.pregnant,
  ];
  static const _diets = [
    DietTag.vegetarian,
    DietTag.vegan,
    DietTag.halal,
    DietTag.glutenFree,
    DietTag.lactoseIntolerant,
    DietTag.nutAllergy,
    DietTag.athlete,
    DietTag.weightLoss,
  ];

  @override
  void initState() {
    super.initState();
    // Start with what the user already chose (empty for a new account).
    final user = ProfileService.instance.current;
    _selected = {...?user?.tags};
    _allergies = {...?user?.allergies};
    _otherAllergies.text = user?.otherAllergies.join(', ') ?? '';
  }

  @override
  void dispose() {
    _otherAllergies.dispose();
    super.dispose();
  }

  void _toggle(DietTag tag, bool on) {
    setState(() {
      on ? _selected.add(tag) : _selected.remove(tag);
      // Vegan implies vegetarian.
      if (tag == DietTag.vegan && on) _selected.add(DietTag.vegetarian);
    });
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final user = ProfileService.instance.current!;
    // "kiwi, fraise" -> ["kiwi", "fraise"]
    final others = _otherAllergies.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // Saved in Supabase; if offline it is still kept on the phone.
    final online = await ProfileService.instance.save(
      user.copyWith(
        tags: _selected,
        allergies: _allergies,
        otherAllergies: others,
      ),
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(online ? t.profileSaved : t.profileSavedOffline)),
    );
    if (widget.isEditing) {
      Navigator.pop(context);
    } else {
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget groupTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
      child: Text(text.toUpperCase(), style: theme.textTheme.labelSmall),
    );

    Widget dietTile(DietTag tag) => Column(
      children: [
        CheckboxListTile(
          value: _selected.contains(tag),
          onChanged: (v) => _toggle(tag, v ?? false),
          title: Text(dietLabel(t, tag)),
          subtitle: Text(dietHint(t, tag)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        const Divider(),
      ],
    );

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: widget.isEditing),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.profileTitle, style: theme.textTheme.displaySmall),
                const SizedBox(height: 12),
                Text(t.profileSubtitle, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
          groupTitle(t.healthConditions),
          const Divider(),
          for (final tag in _conditions) dietTile(tag),
          groupTitle(t.diets),
          const Divider(),
          for (final tag in _diets) dietTile(tag),
          groupTitle(t.allergies),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(t.allergiesHint, style: theme.textTheme.bodySmall),
          ),
          const Divider(),
          // The 14 major allergens, one compact line each.
          for (final allergen in Allergen.values) ...[
            CheckboxListTile(
              dense: true,
              value: _allergies.contains(allergen),
              onChanged: (v) => setState(
                () => (v ?? false)
                    ? _allergies.add(allergen)
                    : _allergies.remove(allergen),
              ),
              title: Text(allergenLabel(t, allergen.name)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            ),
            const Divider(),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: TextField(
              controller: _otherAllergies,
              decoration: InputDecoration(
                labelText: t.otherAllergies,
                hintText: t.otherAllergiesHint,
                prefixIcon: const Icon(Icons.edit_note_outlined),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton(onPressed: _save, child: Text(t.saveProfile)),
        ),
      ),
    );
  }
}
