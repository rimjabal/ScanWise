import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/widgets/effects/tilt_card_stack.dart';

void main() {
  testWidgets('swipe left shows older scans; a tap opens the front card', (
    tester,
  ) async {
    int? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TiltCardStack(
            cards: const [
              StackCardData(80, 'Excellent', 'Newest'),
              StackCardData(40, 'Poor', 'Older'),
              StackCardData(10, 'Bad', 'Oldest'),
            ],
            onTap: (i) => opened = i,
          ),
        ),
      ),
    );
    expect(find.text('1 / 3'), findsOne);

    await tester.fling(find.byType(TiltCardStack), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOne);

    await tester.tap(find.text('Older'));
    expect(opened, 1);

    // Swipe right comes back to the newest scan.
    await tester.fling(find.byType(TiltCardStack), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOne);
  });
}
