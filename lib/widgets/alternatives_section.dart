import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../routes.dart';
import '../services/alternatives_check_service.dart';
import '../services/food_api_service.dart';
import '../services/profile_service.dart';
import '../services/score_service.dart';
import '../services/settings_service.dart';
import 'alternative_card.dart';
import 'effects/carousel_3d.dart';

/// Healthier alternatives:
///  1. real products from Open Food Facts (same category, better score),
///     shown in a 3D carousel,
///  2. ideas from the AI server (Moroccan products preferred), as a list,
///  3. a link to the nearby stores map.
/// Both lists are checked again on the phone (BF16): anything with one of
/// the user's allergens or a profile conflict is hidden.
class AlternativesSection extends StatefulWidget {
  final Product product;
  final List<AiAlternative> aiIdeas;

  const AlternativesSection({
    super.key,
    required this.product,
    required this.aiIdeas,
  });

  @override
  State<AlternativesSection> createState() => _AlternativesSectionState();
}

class _AlternativesSectionState extends State<AlternativesSection> {
  List<Product>? _alternatives; // null = still loading
  int _hiddenProducts = 0; // removed by the safety check

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Product> found;
    try {
      found = await FoodApiService.searchAlternatives(
        widget.product,
        lang: SettingsService.instance.languageCode,
      );
    } catch (_) {
      found = []; // offline: no alternatives
    }
    final safe = AlternativesCheckService.safeProducts(
      found,
      ProfileService.instance.current,
    );
    if (!mounted) return;
    setState(() {
      _alternatives = safe;
      _hiddenProducts = found.length - safe.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = _alternatives;
    final profile = ProfileService.instance.current;
    final ideas = AlternativesCheckService.safeIdeas(widget.aiIdeas, profile);
    final hidden = _hiddenProducts + widget.aiIdeas.length - ideas.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list == null)
          Text(t.searchingAlternatives, style: theme.textTheme.bodyMedium)
        else if (list.isEmpty)
          Text(t.noAlternatives, style: theme.textTheme.bodyMedium)
        else
          Carousel3D(
            itemCount: list.length,
            itemBuilder: (context, i) => AlternativeCard(
              product: list[i],
              // The user's own score (same rules as the scanner).
              score: ScoreService.score(list[i], profile).personal,
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.product,
                arguments: list[i].barcode,
              ),
            ),
          ),
        if (ideas.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(t.aiIdeas.toUpperCase(), style: theme.textTheme.labelSmall),
          const SizedBox(height: 4),
          for (final idea in ideas) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(idea.name),
              subtitle: Text(idea.why),
            ),
            const Divider(),
          ],
        ],
        if (hidden > 0) ...[
          const SizedBox(height: 12),
          Text(t.alternativesHidden(hidden), style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.storesMap),
            icon: const Icon(Icons.storefront_outlined),
            label: Text(t.whereToBuy),
          ),
        ),
      ],
    );
  }
}
