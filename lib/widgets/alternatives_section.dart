import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../routes.dart';
import '../services/food_api_service.dart';
import '../services/score_service.dart';
import '../services/settings_service.dart';
import 'alternative_card.dart';
import 'effects/carousel_3d.dart';

/// Healthier alternatives:
///  1. real products from Open Food Facts (same category, better score),
///     shown in a 3D carousel,
///  2. ideas from Gemini (Moroccan products preferred), as a simple list,
///  3. a link to the nearby stores map.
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
    if (mounted) setState(() => _alternatives = found);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = _alternatives;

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
              score: ScoreService.score(list[i], null).general,
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.product,
                arguments: list[i].barcode,
              ),
            ),
          ),
        if (widget.aiIdeas.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(t.aiIdeas.toUpperCase(), style: theme.textTheme.labelSmall),
          const SizedBox(height: 4),
          for (final idea in widget.aiIdeas) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(idea.name),
              subtitle: Text(idea.why),
            ),
            const Divider(),
          ],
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
