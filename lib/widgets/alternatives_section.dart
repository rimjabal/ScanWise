import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../routes.dart';
import '../services/ai_service.dart';
import '../services/alternatives_check_service.dart';
import '../services/food_api_service.dart';
import '../services/profile_service.dart';
import '../services/score_service.dart';
import '../services/settings_service.dart';
import 'alternative_card.dart';
import 'effects/carousel_3d.dart';
import 'sources_list.dart';

/// Healthier alternatives:
///  1. real products from Open Food Facts (same category, better score),
///     shown in a 3D carousel,
///  2. ideas from the AI server (Moroccan products preferred), with their
///     sources,
///  3. a link to the nearby stores map.
/// Both lists are checked again on the phone (BF16): anything with one of
/// the user's allergens or a profile conflict is hidden.
///
/// When the product is bad for the user (low score, conflict, allergen),
/// the alternatives load at once. When it suits the user, the section says
/// so and loads them only if the user asks.
class AlternativesSection extends StatefulWidget {
  final Product product;
  final ScoreResult score;

  const AlternativesSection({
    super.key,
    required this.product,
    required this.score,
  });

  /// Below this personal score, the user needs better products.
  static const goodScore = 50;

  /// True when alternatives should be shown without asking.
  static bool needed(ScoreResult score) =>
      score.personal < goodScore ||
      score.hasConflict ||
      score.allergyContains.isNotEmpty;

  @override
  State<AlternativesSection> createState() => _AlternativesSectionState();
}

// AutomaticKeepAliveClientMixin: the product page is a ListView, which
// throws away sections scrolled off screen. Keeping this one alive means
// scrolling up and down doesn't search again.
class _AlternativesSectionState extends State<AlternativesSection>
    with AutomaticKeepAliveClientMixin {
  bool _shown = false; // false = "this product suits you" + a button
  List<Product>? _alternatives; // null = still loading
  int _hiddenProducts = 0; // removed by the safety check
  bool _failed = false; // Open Food Facts didn't answer
  AiIdeas? _ideas; // null = loading, or the AI server can't be reached
  bool _ideasLoading = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (AlternativesSection.needed(widget.score)) _show();
  }

  void _show() {
    setState(() => _shown = true);
    _loadProducts();
    _loadIdeas();
  }

  Future<void> _loadProducts() async {
    if (_failed) setState(() => _failed = false);
    List<Product> found;
    try {
      found = await FoodApiService.searchAlternatives(
        widget.product,
        lang: SettingsService.instance.languageCode,
      );
    } catch (_) {
      // Offline or too many searches: say so and offer to retry.
      if (mounted) setState(() => _failed = true);
      return;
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

  Future<void> _loadIdeas() async {
    setState(() => _ideasLoading = true);
    AiIdeas? ideas;
    try {
      ideas = await AiService.alternativeIdeas(
        widget.product,
        widget.score,
        ProfileService.instance.current,
      );
    } catch (_) {
      ideas = null; // shown as "AI unavailable" + Retry, never a spinner
    }
    if (!mounted) return;
    setState(() {
      _ideas = ideas;
      _ideasLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // needed by AutomaticKeepAliveClientMixin
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (!_shown) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.productSuitsYou, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _show,
            icon: const Icon(Icons.swap_horiz),
            label: Text(t.showAlternatives),
          ),
        ],
      );
    }

    final list = _alternatives;
    final profile = ProfileService.instance.current;
    final allIdeas = _ideas?.ideas ?? const <AiAlternative>[];
    final ideas = AlternativesCheckService.safeIdeas(allIdeas, profile);
    final hidden = _hiddenProducts + allIdeas.length - ideas.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_failed)
          Row(
            children: [
              Expanded(
                child: Text(
                  t.alternativesFailed,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(onPressed: _loadProducts, child: Text(t.retry)),
            ],
          )
        else if (list == null)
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
        const SizedBox(height: 24),
        Text(t.aiIdeas.toUpperCase(), style: theme.textTheme.labelSmall),
        const SizedBox(height: 4),
        if (_ideasLoading)
          Text(t.aiThinking, style: theme.textTheme.bodyMedium)
        else if (_ideas == null)
          Row(
            children: [
              Expanded(
                child: Text(t.aiUnavailable, style: theme.textTheme.bodyMedium),
              ),
              TextButton(onPressed: _loadIdeas, child: Text(t.retry)),
            ],
          )
        else if (ideas.isEmpty)
          Text(t.noAiIdeas, style: theme.textTheme.bodyMedium)
        else ...[
          for (final idea in ideas) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(idea.name),
              subtitle: Text(idea.why),
            ),
            const Divider(),
          ],
          SourcesList(sources: _ideas!.sources),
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
