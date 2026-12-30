import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/ai_results.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/additive_service.dart';
import 'package:scanwise/services/alternatives_check_service.dart';
import 'package:scanwise/services/feedback_service.dart';

/// BF16: alternatives are checked again on the phone before being shown.
/// BF18: the feedback row sent to Supabase.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AdditiveService.instance.load());

  const peanutAllergy = UserProfile(
    id: 'u',
    name: '',
    email: '',
    allergies: {Allergen.peanuts},
  );
  const halal = UserProfile(
    id: 'u',
    name: '',
    email: '',
    tags: {DietTag.halal},
  );
  const hypertension = UserProfile(
    id: 'u',
    name: '',
    email: '',
    tags: {DietTag.hypertension},
  );

  Product product(String ingredients, {Nutriments? n, List<String>? traces}) =>
      Product(
        barcode: ingredients,
        name: 'P',
        ingredientsText: ingredients,
        nutriments: n ?? const Nutriments(),
        tracesTags: traces ?? const [],
      );

  group('Open Food Facts alternatives (BF16)', () {
    test('an allergen in the ingredients hides the product', () {
      final p = product('Farine, cacahuètes, sucre');
      expect(AlternativesCheckService.isSafeProduct(p, peanutAllergy), isFalse);
    });

    test('traces of an allergen also hide it', () {
      final p = product('Farine, sucre', traces: ['en:peanuts']);
      expect(AlternativesCheckService.isSafeProduct(p, peanutAllergy), isFalse);
    });

    test('a profile conflict hides it (pork for halal, salt for '
        'hypertension)', () {
      expect(
        AlternativesCheckService.isSafeProduct(product('Jambon, sel'), halal),
        isFalse,
      );
      final salty = product('Olives', n: const Nutriments(salt: 4));
      expect(
        AlternativesCheckService.isSafeProduct(salty, hypertension),
        isFalse,
      );
    });

    test('a safe product stays, order kept; no profile = no filter', () {
      final ok1 = product('Lentilles');
      final bad = product('Cacahuètes');
      final ok2 = product('Pois chiches');
      expect(
        AlternativesCheckService.safeProducts([ok1, bad, ok2], peanutAllergy),
        [ok1, ok2],
      );
      expect(AlternativesCheckService.safeProducts([bad], null), [bad]);
    });
  });

  group('AI ideas (BF16)', () {
    test('an idea naming an allergen or a conflict is hidden', () {
      const ideas = [
        AiAlternative('Beurre de cacahuète', 'riche en protéines'),
        AiAlternative('Lentilles', 'riches en fibres'),
        AiAlternative('Sandwich jambon', 'rapide'),
      ];
      expect(
        AlternativesCheckService.safeIdeas(
          ideas,
          peanutAllergy,
        ).map((i) => i.name),
        ['Lentilles', 'Sandwich jambon'],
      );
      expect(
        AlternativesCheckService.safeIdeas(ideas, halal).map((i) => i.name),
        ['Beurre de cacahuète', 'Lentilles'],
      );
    });

    test('the explanation is checked too', () {
      const idea = AiAlternative('Biscuits maison', 'avec des cacahuètes');
      expect(AlternativesCheckService.isSafeIdea(idea, peanutAllergy), isFalse);
    });
  });

  group('Feedback row (BF18)', () {
    test('kind, vote, question, answer and sources', () {
      final row = FeedbackService.row(
        kind: FeedbackKind.mealPlan,
        helpful: false,
        answer: 'x' * 3000,
        question: 'Q',
        sources: const [AiSource(title: 'T', organisation: 'O', date: '2026')],
      );
      expect(row['kind'], 'meal_plan');
      expect(row['helpful'], isFalse);
      expect(row['question'], 'Q');
      expect((row['answer'] as String).length, 2000);
      expect((row['sources'] as List).single['title'], 'T');
      // user_id is added by the service, from the session only.
      expect(row.containsKey('user_id'), isFalse);
    });
  });
}
