import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_localizations.dart';
import '../models/ai_results.dart';
import '../models/product.dart';
import '../models/score_result.dart';
import '../services/ai_service.dart';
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
///  - opened from Home or the menu: [product] is null, general questions
///    (BF13).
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

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _score = ScoreService.score(product, ProfileService.instance.current);
    }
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
      _input.clear();
    });
    _scrollToBottom();

    final answer = await AiService.chat(
      widget.product,
      _score,
      ProfileService.instance.current,
      history,
      question,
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
        : [t.suggestTraining, t.suggestKids, t.suggestDaily];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          product?.name ?? t.chatGeneralTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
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
                    onPressed: () => _send(_input.text),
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
