import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../theme.dart';

/// "Sources" under an AI answer (BF12): the reference documents the
/// answer comes from. Title, then organisation · date in mono.
class SourcesList extends StatelessWidget {
  final List<AiSource> sources;

  /// Text color (the chat bubble passes its own).
  final Color? color;

  const SourcesList({super.key, required this.sources, this.color});

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = color ?? theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.sourcesTitle.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          for (final s in sources)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                  Text(
                    [
                      s.organisation,
                      s.date,
                    ].where((x) => x.isNotEmpty).join(' · '),
                    style: AppTheme.mono(size: 11, color: muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
