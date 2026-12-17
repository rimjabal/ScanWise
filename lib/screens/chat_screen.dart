import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../services/ai_service.dart';
import '../services/chat_context_service.dart';
import '../services/chat_history_service.dart';
import '../services/profile_service.dart';
import '../services/score_service.dart';
import '../services/settings_service.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/medical_disclaimer.dart';

/// Nutrition chat. The user types or speaks (speech_to_text);
/// the ScanWise AI server answers from its knowledge base, with sources,
/// using the user's health profile.
///  - opened from a product page: [product] is the context of the chat,
///    and the answers are about that product only (each product has its
///    own conversation),
///  - opened from Home or the menu: [product] is null, general questions
///    (BF13). This chat also knows the user's recent scans and their
///    chats, so the user can ask about a product scanned before.
/// Long-press a message to copy it; the bin in the top bar deletes the
/// conversation; "Retry" resends a question the server could not answer.
class ChatScreen extends StatefulWidget {
  final Product? product;
  const ChatScreen({super.key, this.product});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _speech = SpeechToText();
  final List<ChatMessage> _messages = [];
  ScoreResult? _score; // null for the general chat
  bool _waiting = false; // waiting for the AI server
  bool _listening = false; // microphone on
  String? _failedQuestion; // last question with no answer (server down)
  // General chat only: the recent scans, loaded once when the chat opens.
  Future<List<Map<String, dynamic>>>? _scans;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _score = ScoreService.score(product, ProfileService.instance.current);
    }
    if (product == null) _scans = ChatContextService.recentScans();
    _loadPreviousMessages();
  }

  /// Shows the previous conversation of this chat (from Supabase).
  Future<void> _loadPreviousMessages() async {
    final previous = await ChatHistoryService.load(widget.product?.barcode);
    if (!mounted || previous.isEmpty) return;
    setState(() => _messages.insertAll(0, previous));
    _scrollToBottom();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final t = AppLocalizations.of(context);
    final question = text.trim();
    if (question.isEmpty || _waiting) return;

    final history = List<ChatMessage>.from(_messages);
    setState(() {
      _messages.add(ChatMessage(question, fromUser: true));
      _waiting = true;
      _failedQuestion = null;
      _input.clear();
    });
    _scrollToBottom();

    List<Map<String, dynamic>> scans = const [];
    try {
      scans = await _scans ?? const [];
    } catch (_) {
      // no scans: the general chat still answers general questions
    }
    final answer = await AiService.chat(
      widget.product,
      _score,
      ProfileService.instance.current,
      history,
      question,
      scanned: scans,
    );
    if (!mounted) return;
    final reply = ChatMessage(
      answer?.text ?? t.aiUnavailableChat,
      fromUser: false,
      sources: answer?.sources ?? const [],
    );
    setState(() {
      _messages.add(reply);
      _waiting = false;
      if (answer == null) _failedQuestion = question;
    });
    _scrollToBottom();

    // Save the question + answer in Supabase (only real AI answers).
    if (answer != null) {
      final barcode = widget.product?.barcode;
      await ChatHistoryService.save(
        barcode,
        ChatMessage(question, fromUser: true),
      );
      await ChatHistoryService.save(barcode, reply);
    }
  }

  /// Removes the failed question and its error message, then asks again.
  void _retry() {
    final question = _failedQuestion;
    if (question == null || _waiting) return;
    setState(
      () => _messages.removeRange(_messages.length - 2, _messages.length),
    );
    _send(question);
  }

  /// Asks for confirmation, then deletes the whole conversation.
  Future<void> _deleteConversation() async {
    final t = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.deleteChat),
        content: Text(t.deleteChatConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final deleted = await ChatHistoryService.clear(widget.product?.barcode);
    if (!mounted) return;
    if (deleted) {
      setState(() {
        _messages.clear();
        _failedQuestion = null;
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(deleted ? t.chatDeleted : t.chatDeleteFailed)),
    );
  }

  /// Microphone: speech -> text in the input, sent automatically at the end.
  Future<void> _toggleMic() async {
    final t = AppLocalizations.of(context);
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      // E.g. no offline voice pack for this language on the phone.
      onError: (_) {
        if (!mounted) return;
        setState(() => _listening = false);
        messenger.showSnackBar(SnackBar(content: Text(t.micUnavailable)));
      },
    );
    if (!mounted) return;
    if (!available) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.micUnavailable)));
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      // onDevice: the voice is recognized on the phone and never sent to
      // an online speech service (confidentiality of health questions).
      listenOptions: SpeechListenOptions(
        localeId: _speechLocale(),
        onDevice: true,
      ),
      onResult: (result) {
        setState(() => _input.text = result.recognizedWords);
        if (result.finalResult) _send(result.recognizedWords);
      },
    );
  }

  /// Speech recognition language, from the app language.
  String _speechLocale() {
    switch (SettingsService.instance.languageCode) {
      case 'ar':
        return 'ar_MA';
      case 'en':
        return 'en_US';
      default:
        return 'fr_FR';
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final product = widget.product;
    final suggestions = product == null
        ? [t.suggestGeneral1, t.suggestGeneral2, t.suggestGeneral3]
        : [t.suggestGoodForMe, t.suggestDaily, t.suggestHowMuch];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          product?.name ?? t.chatGeneralTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_messages.isNotEmpty && !_waiting)
            IconButton(
              tooltip: t.deleteChat,
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleteConversation,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              // Scrolling the messages hides the keyboard.
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(20),
              children: [
                Text(t.chatTitle, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  product == null ? t.chatIntroGeneral : t.chatIntro,
                  style: theme.textTheme.bodyMedium,
                ),
                const MedicalDisclaimer(),
                if (!AiService.isConfigured) ...[
                  const SizedBox(height: 8),
                  Text(t.aiUnavailable, style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: 16),
                // Example questions, only before the first message.
                if (_messages.isEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in suggestions)
                        ActionChip(label: Text(s), onPressed: () => _send(s)),
                    ],
                  ),
                const SizedBox(height: 8),
                for (var i = 0; i < _messages.length; i++)
                  ChatBubble(
                    message: _messages[i],
                    // The user's question just before an answer.
                    question: i > 0 && _messages[i - 1].fromUser
                        ? _messages[i - 1].text
                        : null,
                  ),
                if (_waiting)
                  const ChatBubble(message: ChatMessage('…', fromUser: false)),
                if (_failedQuestion != null && !_waiting)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: Text(t.retry),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: t.speak,
                    icon: Icon(
                      _listening ? Icons.mic : Icons.mic_none_outlined,
                    ),
                    color: _listening ? theme.colorScheme.error : null,
                    onPressed: _toggleMic,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      // Grows up to 4 lines for a long question.
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: _listening ? t.listening : t.typeQuestion,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: t.send,
                    icon: const Icon(Icons.send_outlined),
                    // Disabled while the server is answering.
                    onPressed: _waiting ? null : () => _send(_input.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
