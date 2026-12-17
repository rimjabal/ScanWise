import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/l10n/app_localizations.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/score_result.dart';
import 'package:scanwise/widgets/alternatives_section.dart';

const _product = Product(
  barcode: '123',
  name: 'Test biscuits',
  categoriesTags: ['en:biscuits'],
);

Widget _app(ScoreResult score) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: AlternativesSection(product: _product, score: score),
    ),
  ),
);

void main() {
  test(
    'alternatives are needed for a low score, a conflict or an allergen',
    () {
      expect(
        AlternativesSection.needed(
          const ScoreResult(general: 80, personal: 30),
        ),
        isTrue,
      );
      expect(
        AlternativesSection.needed(
          const ScoreResult(
            general: 80,
            personal: 80,
            allergyContains: ['gluten'],
          ),
        ),
        isTrue,
      );
      expect(
        AlternativesSection.needed(
          const ScoreResult(general: 80, personal: 80),
        ),
        isFalse,
      );
    },
  );

  testWidgets('a good product: no search until the user asks', (tester) async {
    await tester.pumpWidget(_app(const ScoreResult(general: 85, personal: 85)));
    expect(
      find.text('This product suits your profile: no need to replace it.'),
      findsOne,
    );
    expect(find.text('Show alternatives anyway'), findsOne);
    expect(find.text('Looking for healthier alternatives…'), findsNothing);
  });

  // In tests every real HTTP request answers 400, like Open Food Facts
  // refusing a search: the section must not pretend there is no better
  // product, it must offer to retry.
  testWidgets('a bad product: a failed search shows Retry', (tester) async {
    await tester.pumpWidget(_app(const ScoreResult(general: 20, personal: 20)));
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
    await tester.pump();

    expect(find.text("Couldn't load the alternatives right now."), findsOne);
    expect(
      find.text('No better product found in this category.'),
      findsNothing,
    );
    // The AI server isn't configured in tests: its part offers Retry too.
    expect(find.text('Retry'), findsNWidgets(2));
  });
}
