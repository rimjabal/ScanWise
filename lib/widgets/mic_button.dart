import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';

/// Microphone button: speech -> text (speech_to_text), in the app language.
/// [onText] is called while the user speaks; `isFinal` = they stopped.
class MicButton extends StatefulWidget {
  final void Function(String text, bool isFinal) onText;
  const MicButton({super.key, required this.onText});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  final _speech = SpeechToText();
  bool _listening = false;

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggle() async {
    final t = AppLocalizations.of(context);
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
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
      listenOptions: SpeechListenOptions(localeId: _locale()),
      onResult: (r) => widget.onText(r.recognizedWords, r.finalResult),
    );
  }

  String _locale() {
    switch (SettingsService.instance.languageCode) {
      case 'ar':
        return 'ar_MA';
      case 'en':
        return 'en_US';
      default:
        return 'fr_FR';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return IconButton(
      tooltip: t.speak,
      icon: Icon(_listening ? Icons.mic : Icons.mic_none_outlined),
      color: _listening ? Theme.of(context).colorScheme.error : null,
      onPressed: _toggle,
    );
  }
}
