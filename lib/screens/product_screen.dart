import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../models/score_level.dart';
import '../models/score_result.dart';
import '../routes.dart';
import '../services/ai_service.dart';
import '../services/profile_service.dart';
import '../services/food_api_service.dart';
import '../services/score_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../widgets/additives_section.dart';
import '../widgets/allergy_banner.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/alternatives_section.dart';
import '../widgets/effects/flip_reveal.dart';
import '../widgets/health_notes.dart';
import '../widgets/medical_disclaimer.dart';
import '../widgets/effects/shake.dart';
import '../widgets/nutrition_section.dart';
import '../widgets/product_header.dart';
import '../widgets/profile_warning_banner.dart';
import '../widgets/score_breakdown.dart';
import '../widgets/score_card.dart';
import '../widgets/section_title.dart';

/// The hero screen: product photo, score, explanations, alternatives.
///
/// Flow: load the product (internet, or the offline copy in SQLite)
///   -> compute the score locally -> save it in history
///   -> flip the card from "Analyzing…" to the score.
class ProductScreen extends StatefulWidget {
  final String barcode;
  const ProductScreen({super.key, required this.barcode});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  Product? _product;
  ScoreResult? _score;
  bool _notFound = false;
  bool _noConnection = false;
  bool _fromCache = false;
  bool _revealed = false; // true when the flip is finished
  bool _favorite = false;
  int _shakeTrigger = 0;
  ProductInsight? _insight; // Gemini explanation (null = unavailable)
  bool _aiLoading = true;

  final _profile = ProfileService.instance.current;
  bool get _hasProfile => _profile?.hasPersonalRules ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _noConnection = false;
      _notFound = false;
    });
    Product? product;
    var fromCache = false;
    try {
      // Wait at least 900 ms so the user sees the "Analyzing…" card flip.
      final results = await Future.wait([
        FoodApiService.fetchProduct(
          widget.barcode,
          lang: SettingsService.instance.languageCode,
        ),
        Future.delayed(const Duration(milliseconds: 900)),
      ]);
      product = results.first as Product?;
    } catch (_) {
      // No internet: use the copy saved the last time we scanned it.
      product = await StorageService.instance.getCachedProduct(widget.barcode);
      fromCache = product != null;
      if (product == null) {
        if (mounted) setState(() => _noConnection = true);
        return;
      }
    }

    if (product == null) {
      if (mounted) setState(() => _notFound = true);
      return;
    }

    // The score is always computed locally (works offline too).
    final score = ScoreService.score(product, _profile);
    // Saved on the phone first, then sent to Supabase in the background.
    await StorageService.instance.addScan(product, score);
    final favorite = await StorageService.instance.isFavorite(product.barcode);
    if (!mounted) return;
    setState(() {
      _product = product;
      _score = score;
      _fromCache = fromCache;
      _favorite = favorite;
    });
    _loadAi(product, score);
  }

  /// Asks Gemini in the background. The score is already shown: if the AI
  /// doesn't answer (offline, no key), we just show "AI unavailable".
  Future<void> _loadAi(Product product, ScoreResult score) async {
    final insight = await AiService.analyzeProduct(product, score, _profile);
    if (!mounted) return;
    setState(() {
      _insight = insight;
      _aiLoading = false;
    });
  }

  /// Called when the flip animation ends: haptics + shake for bad products.
  void _onFlipped() {
    setState(() => _revealed = true);
    final level = ScoreLevel.fromScore(_score!.general);
    // An allergen, or a Bad product: heavy haptic + shake.
    if (_score!.allergyContains.isNotEmpty || level == ScoreLevel.bad) {
      HapticFeedback.heavyImpact();
      setState(() => _shakeTrigger++);
    } else if (level == ScoreLevel.excellent) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _toggleFavorite() async {
    final t = AppLocalizations.of(context);
    final fav = await StorageService.instance.toggleFavorite(
      _product!,
      _score!.general,
    );
    if (!mounted) return;
    setState(() => _favorite = fav);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(fav ? t.addedToFavorites : t.removedFromFavorites),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    if (_notFound) return _NotFoundView(barcode: widget.barcode);
    if (_noConnection) {
      return _MessageView(
        title: t.noConnection,
        body: t.noConnectionBody,
        buttonLabel: t.retry,
        onPressed: _load,
      );
    }

    final product = _product;
    final score = _score;
    final cardHeight = scoreCardHeight(withPersonal: _hasProfile);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (product != null)
            IconButton(
              tooltip: t.favorites,
              icon: Icon(_favorite ? Icons.favorite : Icons.favorite_outline),
              onPressed: _toggleFavorite,
            ),
        ],
      ),
      body: Column(
        children: [
          // Allergy warnings: full width, above everything else.
          if (score != null && score.allergyContains.isNotEmpty)
            AllergyBanner(allergens: score.allergyContains)
          else if (score != null && score.allergyTraces.isNotEmpty)
            AllergyBanner(allergens: score.allergyTraces, tracesOnly: true),
          Expanded(child: _content(t, product, score, cardHeight)),
        ],
      ),
      bottomNavigationBar: product == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: FilledButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(t.askAboutProduct),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.chat,
                    arguments: product,
                  ),
                ),
              ),
            ),
    );
  }

  /// The scrolling page: header, flip card, then the details.
  Widget _content(
    AppLocalizations t,
    Product? product,
    ScoreResult? score,
    double cardHeight,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        ProductHeader(
          barcode: widget.barcode,
          product: product,
          note: _fromCache ? t.offlineCopy : null,
        ),
        const SizedBox(height: 28),
        // The 3D flip: "Analyzing…" -> score.
        Shake(
          trigger: _shakeTrigger,
          child: FlipReveal(
            flipped: score != null,
            onFlipped: _onFlipped,
            front: AnalyzingCard(height: cardHeight),
            back: score == null
                ? SizedBox(height: cardHeight)
                : ScoreCard(
                    score: score,
                    showPersonal: _hasProfile,
                    animate: _revealed,
                  ),
          ),
        ),
        if (product != null && score != null) ..._details(t, product, score),
      ],
    );
  }

  /// Everything under the score card.
  List<Widget> _details(
    AppLocalizations t,
    Product product,
    ScoreResult score,
  ) {
    return [
      if (score.hasConflict) ...[
        const SizedBox(height: 16),
        ProfileWarningBanner(conflicts: score.conflicts),
      ],
      if (score.infoNotes.isNotEmpty) ...[
        const SizedBox(height: 16),
        HealthNotes(notes: score.infoNotes),
      ],
      // Any health warning -> "Not medical advice — consult a doctor".
      if (score.notes.isNotEmpty ||
          score.allergyContains.isNotEmpty ||
          score.allergyTraces.isNotEmpty)
        const MedicalDisclaimer(),
      SectionTitle(
        t.howWeScored,
        trailing: product.isCosmetic ? null : '60 · 30 · 10',
      ),
      ScoreBreakdown(score: score, isCosmetic: product.isCosmetic),
      SectionTitle(t.aiAnalysis, trailing: 'Gemini'),
      AiInsightCard(insight: _insight, loading: _aiLoading),
      if (!product.isCosmetic) ...[
        SectionTitle(t.nutrition, trailing: t.per100g),
        NutritionSection(n: product.nutriments),
      ],
      SectionTitle(
        product.isCosmetic ? t.ingredientsToWatch : t.additives,
        trailing: '${score.additives.length}',
      ),
      AdditivesSection(
        additives: score.additives,
        isCosmetic: product.isCosmetic,
      ),
      SectionTitle(t.healthierAlternatives),
      AlternativesSection(
        product: product,
        aiIdeas: _insight?.alternatives ?? const [],
      ),
    ];
  }
}

/// Shown when the barcode is not in Open Food Facts / Open Beauty Facts.
class _NotFoundView extends StatelessWidget {
  final String barcode;
  const _NotFoundView({required this.barcode});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _MessageView(
      title: t.productNotFound,
      body: t.productNotFoundBody(barcode),
      buttonLabel: t.photographIngredients,
      onPressed: () =>
          Navigator.pushReplacementNamed(context, AppRoutes.ingredientPhoto),
      secondaryLabel: t.scanAgain,
      onSecondary: () =>
          Navigator.pushReplacementNamed(context, AppRoutes.scanner),
    );
  }
}

/// A simple full-screen message with one or two buttons.
class _MessageView extends StatelessWidget {
  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _MessageView({
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Text(title, style: theme.textTheme.displaySmall),
            const SizedBox(height: 16),
            Text(body, style: theme.textTheme.bodyLarge),
            const Spacer(flex: 2),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
