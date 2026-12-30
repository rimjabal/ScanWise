import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/l10n/app_localizations.dart';
import 'package:scanwise/models/ai_results.dart';
import 'package:scanwise/widgets/chat_bubble.dart';
import 'package:scanwise/widgets/undo_snack_bar.dart';

/// A screen in English with the app's translations.
Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('long-press on a chat message copies its text', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );

    await tester.pumpWidget(
      _app(
        const ChatBubble(
          message: ChatMessage('Eat more fibre.', fromUser: false),
        ),
      ),
    );
    await tester.longPress(find.text('Eat more fibre.'));
    await tester.pump();

    expect(copied, 'Eat more fibre.');
    expect(find.text('Copied'), findsOneWidget);
  });

  /// Shows a "delete" button, taps it: the Undo bar appears.
  /// [result] receives what showUndoSnackBar returned.
  Future<void> pumpDelete(
    WidgetTester tester,
    void Function(bool) result,
  ) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result(await showUndoSnackBar(context, 'Deleted')),
            child: const Text('delete'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
  }

  testWidgets('tapping Undo cancels the delete', (tester) async {
    bool? undone;
    await pumpDelete(tester, (value) => undone = value);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
  });

  testWidgets(
    'without Undo, the bar closes by itself and the delete goes ahead',
    (tester) async {
      bool? undone;
      await pumpDelete(tester, (value) => undone = value);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(undone, isFalse);
    },
  );
}
