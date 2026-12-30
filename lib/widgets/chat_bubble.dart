import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../services/feedback_service.dart';
import 'feedback_buttons.dart';
import 'sources_list.dart';

/// One chat message. User messages: ink background, on the "end" side.
/// Assistant messages: paper-colored card, on the "start" side, with the
/// sources of the answer under the text (BF12) and, for a sourced answer,
/// the "Useful?" buttons (BF18).
/// Long-press a message to copy its text.
/// (start/end automatically swap in Arabic / RTL.)
class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  /// The question this answer replies to (saved with the feedback).
  final String? question;

  const ChatBubble({super.key, required this.message, this.question});

  Future<void> _copy(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: message.text));
    HapticFeedback.selectionClick();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(t.copied)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fromUser = message.fromUser;
    final background = fromUser
        ? theme.colorScheme.onSurface
        : theme.colorScheme.surfaceContainerHighest;
    final textColor = fromUser
        ? theme.colorScheme.surface
        : theme.colorScheme.onSurface;

    return Align(
      alignment: fromUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: () => _copy(context),
        child: _bubble(context, theme, fromUser, background, textColor),
      ),
    );
  }

  Widget _bubble(
    BuildContext context,
    ThemeData theme,
    bool fromUser,
    Color background,
    Color textColor,
  ) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.78,
      ),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.text,
            style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
          ),
          SourcesList(sources: message.sources, color: textColor),
          if (!fromUser && message.sources.isNotEmpty)
            FeedbackButtons(
              kind: FeedbackKind.chat,
              answer: message.text,
              question: question,
              sources: message.sources,
              color: textColor,
            ),
        ],
      ),
    );
  }
}
