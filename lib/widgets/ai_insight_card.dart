import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../services/feedback_service.dart';
import '../theme.dart';
import 'feedback_buttons.dart';
import 'medical_disclaimer.dart';
import 'sources_list.dart';

/// Shows the AI server's explanation with its sources, a loading line,
/// or "AI unavailable".
class AiInsightCard extends StatelessWidget {
  final ProductInsight? insight;
  final bool loading;
  final VoidCallback? onRetry; // shown as "Retry" when the AI didn't answer

  const AiInsightCard({
    super.key,
    required this.insight,
    required this.loading,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (loading) {
      return Row(
        children: [
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(t.aiThinking, style: theme.textTheme.bodyMedium),
        ],
      );
    }
    if (insight == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AiUnavailableNote(text: t.aiUnavailable),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(t.retry),
            ),
        ],
      );
    }

    Widget point(String text, Color color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(width: 8, height: 8, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          insight!.summary,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 12),
        for (final p in insight!.positives) point(p, AppColors.excellent),
        for (final c in insight!.cautions) point(c, AppColors.poor),
        SourcesList(sources: insight!.sources),
        if (insight!.sources.isNotEmpty)
          FeedbackButtons(
            kind: FeedbackKind.product,
            answer: insight!.summary,
            sources: insight!.sources,
          ),
        const MedicalDisclaimer(),
      ],
    );
  }
}

/// Muted line used everywhere the AI can't be reached.
class AiUnavailableNote extends StatelessWidget {
  final String text;
  const AiUnavailableNote({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.cloud_off_outlined,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
