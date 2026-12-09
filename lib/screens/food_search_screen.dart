import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/food_item.dart';
import '../services/food_search_service.dart';
import '../services/gym_service.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../widgets/food_result_card.dart';
import '../widgets/mic_button.dart';

/// "Type eggs -> see carbs, protein". Type or speak a food and a quantity
/// ("2 eggs", "150 g riz"), see its nutrition, add it to today's tracker.
///
/// [embedded] = shown inside the Home bottom tab (no AppBar of its own).
class FoodSearchScreen extends StatefulWidget {
  final bool embedded;
  const FoodSearchScreen({super.key, this.embedded = false});

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final _input = TextEditingController();
  FoodSearchResult? _result;
  FoodItem? _food; // the food shown (best match or another chosen match)
  double _grams = 100;
  bool _searching = false;
  bool _notFound = false;
  bool _adding = false;
  double? _todayKcal; // null = unknown (offline / not loaded)

  @override
  void initState() {
    super.initState();
    _loadToday();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _loadToday() async {
    try {
      final foods = await GymService.todayFoods();
      final total = foods.fold<double>(0, (sum, f) => sum + f.kcal);
      if (mounted) setState(() => _todayKcal = total);
    } catch (_) {
      // offline: the "today" line is just hidden
    }
  }

  Future<void> _search(String text) async {
    final query = FoodSearchService.parseQuery(text);
    if (query.name.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _notFound = false;
    });

    final result = await FoodSearchService.search(
      query.name,
      SettingsService.instance.languageCode,
    );
    if (!mounted) return;
    setState(() {
      _searching = false;
      _result = result;
      _notFound = result == null;
      if (result != null) _select(result.food, query);
    });
  }

  /// Shows a food and picks a starting quantity:
  ///  "2 eggs" -> 2 × 50 g · "150 g" -> 150 g · nothing -> 100 g
  ///  (a number without unit for a food without pieces = grams).
  void _select(FoodItem food, [FoodQuery? query]) {
    _food = food;
    final unit = food.unitGrams;
    final count = query?.count;
    if (query?.grams != null) {
      _grams = query!.grams!;
    } else if (count != null && unit != null) {
      _grams = count * unit;
    } else if (count != null && count >= 5) {
      _grams = count;
    } else {
      _grams = 100;
    }
  }

  Future<void> _add() async {
    final t = AppLocalizations.of(context);
    final food = _food!;
    setState(() => _adding = true);
    try {
      await GymService.addFood(
        food,
        food.name(SettingsService.instance.languageCode),
        _grams,
      );
      await _loadToday();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.addedToToday)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.errorNetwork)));
    }
    if (mounted) setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = SettingsService.instance.languageCode;

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        Text(t.foodSearchTitle, style: theme.textTheme.displaySmall),
        const SizedBox(height: 8),
        Text(t.foodSearchIntro, style: theme.textTheme.bodyMedium),
        if (_todayKcal != null) ...[
          const SizedBox(height: 12),
          Text(
            t.todayKcal(_todayKcal!.round().toString()),
            style: AppTheme.mono(size: 13),
          ),
        ],
        const SizedBox(height: 20),
        TextField(
          controller: _input,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: t.foodSearchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: MicButton(
              onText: (text, isFinal) {
                _input.text = text;
                if (isFinal) _search(text);
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_searching) const LinearProgressIndicator(minHeight: 2),
        if (_notFound)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(t.foodNotFound, style: theme.textTheme.bodyLarge),
          ),
        // Other close matches ("Egg white", "Omelette"…)
        if (_result != null && _result!.otherMatches.isNotEmpty)
          Wrap(
            spacing: 4,
            children: [
              for (final other in [_result!.food, ..._result!.otherMatches])
                if (other != _food)
                  TextButton(
                    onPressed: () => setState(() => _select(other)),
                    child: Text(other.name(lang)),
                  ),
            ],
          ),
        if (_food != null && !_searching)
          FoodResultCard(
            food: _food!,
            grams: _grams,
            onGramsChanged: (g) => setState(() => _grams = g),
            onAdd: _adding ? null : _add,
          ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(t.foodSearch)),
      body: body,
    );
  }
}
