import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../services/feedback_service.dart';

/// "Useful?" with a thumbs up and a thumbs down, under an AI answer (BF18).
/// One vote per answer; then it just says "Thanks".
class FeedbackButtons extends StatefulWidget {
  final FeedbackKind kind;
  final String answer;
  final String? question;
  final List<AiSource> sources;

  /// Text color (the chat bubble passes its own).
  final Color? color;

  const FeedbackButtons({
    super.key,
    required this.kind,
    required this.answer,
    this.question,
    this.sources = const [],
    this.color,
  });

  @override
  State<FeedbackButtons> createState() => _FeedbackButtonsState();
}

class _FeedbackButtonsState extends State<FeedbackButtons> {
  bool? _vote; // null = not voted yet
  bool _sending = false;

  Future<void> _send(bool helpful) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    setState(() => _sending = true);
    final ok = await FeedbackService.send(
      kind: widget.kind,
      helpful: helpful,
      answer: widget.answer,
      question: widget.question,
      sources: widget.sources,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) _vote = helpful;
    });
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(t.feedbackFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = widget.color ?? theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.bodySmall?.copyWith(color: color);

    if (_vote != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(t.feedbackThanks, style: style),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(t.feedbackQuestion, style: style),
        IconButton(
          tooltip: t.feedbackUseful,
          icon: const Icon(Icons.thumb_up_outlined, size: 18),
          color: color,
          onPressed: _sending ? null : () => _send(true),
        ),
        IconButton(
          tooltip: t.feedbackNotUseful,
          icon: const Icon(Icons.thumb_down_outlined, size: 18),
          color: color,
          onPressed: _sending ? null : () => _send(false),
        ),
      ],
    );
  }
}
