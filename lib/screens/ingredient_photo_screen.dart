import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../l10n/l10n_helpers.dart';
import '../models/additive.dart';
import '../models/ai_results.dart';
import '../models/score_level.dart';
import '../models/score_result.dart';
import '../services/ai_service.dart';
import '../services/profile_service.dart';
import '../services/ocr_service.dart';
import '../services/score_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import '../widgets/additives_section.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/effects/score_gauge.dart';
import '../widgets/profile_warning_banner.dart';
import '../widgets/section_title.dart';

/// For products without a barcode (or not found):
/// 1. take a photo of the ingredient list (image_picker),
/// 2. read the text on the phone (ML Kit OCR),
/// 3. Gemini estimates a score. Offline: local estimate from E-numbers.
class IngredientPhotoScreen extends StatefulWidget {
  const IngredientPhotoScreen({super.key});

  @override
  State<IngredientPhotoScreen> createState() => _IngredientPhotoScreenState();
}

class _IngredientPhotoScreenState extends State<IngredientPhotoScreen> {
  final _text = TextEditingController();
  File? _image;
  bool _reading = false; // OCR running
  bool _analyzing = false; // Gemini running
  ScoreResult? _local; // local estimate (always computed)
  IngredientAnalysis? _ai; // Gemini result (null = unavailable)

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final t = AppLocalizations.of(context);
    final photo = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
    );
    if (photo == null) return;

    setState(() {
      _image = File(photo.path);
      _reading = true;
      _local = null;
      _ai = null;
    });
    try {
      final text = await OcrService.readText(photo.path);
      _text.text = text;
      if (text.trim().isEmpty && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.noTextFound)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.ocrFailed)));
      }
    }
    if (mounted) setState(() => _reading = false);
  }

  Future<void> _analyze() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    final profile = ProfileService.instance.current;

    setState(() {
      _analyzing = true;
      // Local rules first: instant, and they work offline.
      _local = ScoreService.estimateFromText(text, profile);
      _ai = null;
    });
    final ai = await AiService.analyzeIngredients(text, profile);
    if (!mounted) return;
    setState(() {
      _ai = ai;
      _analyzing = false;
    });

    // Save it in the history (source = 'photo'). Same rule as everywhere:
    // a profile conflict caps "Your score" at 15.
    final local = _local!;
    final general = ai?.score ?? local.general;
    final personal = ai == null
        ? local.personal
        : (local.hasConflict ? min(general, 15) : general);
    final name = AppLocalizations.of(context).photoScanName;
    await StorageService.instance.addPhotoScan(name, general, personal);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.ingredientPhoto)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text(t.photoTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(t.photoIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(t.takePhoto),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(t.gallery),
                ),
              ),
            ],
          ),
          if (_image != null) ...[
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(_image!, height: 180, fit: BoxFit.cover),
            ),
          ],
          if (_reading) ...[
            const SizedBox(height: 20),
            Text(t.readingText, style: theme.textTheme.bodyMedium),
          ],
          if (_image != null && !_reading) ...[
            SectionTitle(t.recognizedText, trailing: 'ML Kit'),
            TextField(
              controller: _text,
              maxLines: 8,
              minLines: 4,
              decoration: InputDecoration(hintText: t.recognizedTextHint),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _analyzing ? null : _analyze,
              child: Text(_analyzing ? t.analyzing : t.analyze),
            ),
          ],
          if (_local != null) ..._results(t, theme),
        ],
      ),
    );
  }

  List<Widget> _results(AppLocalizations t, ThemeData theme) {
    // Gemini's estimate when available, otherwise our local estimate.
    final score = _ai?.score ?? _local!.general;
    final level = ScoreLevel.fromScore(score);
    final List<Additive> ingredients = _ai?.ingredients ?? _local!.additives;

    return [
      SectionTitle(
        t.estimatedScore,
        trailing: _ai != null ? 'Gemini' : t.local,
      ),
      Row(
        children: [
          ScoreGauge(
            key: ValueKey(score), // restart the animation if the score changes
            score: score,
            color: AppColors.forLevel(level),
            size: 150,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  levelLabel(t, level),
                  style: theme.textTheme.headlineLarge?.copyWith(
                    color: AppColors.forLevel(level),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.estimated.toUpperCase(),
                  style: AppTheme.mono(size: 12, color: AppColors.poor),
                ),
              ],
            ),
          ),
        ],
      ),
      if (_local!.hasConflict) ...[
        const SizedBox(height: 16),
        ProfileWarningBanner(conflicts: _local!.conflicts),
      ],
      const SizedBox(height: 20),
      if (_analyzing)
        Text(t.aiThinking, style: theme.textTheme.bodyMedium)
      else if (_ai == null)
        AiUnavailableNote(text: t.aiUnavailableLocal)
      else ...[
        Text(_ai!.summary, style: theme.textTheme.bodyLarge),
        for (final w in _ai!.warnings)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '· $w',
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.bad),
            ),
          ),
      ],
      SectionTitle(t.ingredientsToWatch, trailing: '${ingredients.length}'),
      // The AI's ingredient names have no E-number code to show.
      AdditivesSection(additives: ingredients, showCodes: _ai == null),
    ];
  }
}
