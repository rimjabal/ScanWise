import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/score_result.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/additive_service.dart';
import 'package:scanwise/services/score_service.dart';

/// Tests for the health conditions and allergy rules
/// (services/personal_score_service.dart).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AdditiveService.instance.load());

  UserProfile profile({
    Set<DietTag> tags = const {},
    Set<Allergen> allergies = const {},
    List<String> other = const [],
  }) => UserProfile(
    id: 'u',
    name: 'Test',
    email: 't@t.t',
    tags: tags,
    allergies: allergies,
    otherAllergies: other,
  );

  ProfileNote? note(ScoreResult r, NoteType type) =>
      r.notes.where((n) => n.type == type).firstOrNull;

  group('Hypertension', () {
    final user = profile(tags: {DietTag.hypertension});

    test('salt > 1.5 g/100 g is a conflict (score capped at 15)', () {
      const p = Product(
        barcode: '1',
        name: 'Chips',
        nutriscoreGrade: 'c',
        nutriments: Nutriments(salt: 1.6),
      );
      final r = ScoreService.score(p, user);
      expect(note(r, NoteType.saltVeryHigh)?.isConflict, isTrue);
      expect(r.personal, lessThanOrEqualTo(15));
    });

    test('salt between 0.3 and 1.5 g removes 10 points', () {
      const p = Product(
        barcode: '2',
        name: 'Bread',
        nutriscoreGrade: 'b',
        nutriments: Nutriments(salt: 1.3),
      );
      final r = ScoreService.score(p, user);
      expect(note(r, NoteType.saltModerate)?.delta, -10);
      expect(r.personal, 68);
    });

    test('sodium additive sub-type (E500ii) is detected', () {
      const p = Product(
        barcode: '3',
        name: 'Biscuit',
        nutriscoreGrade: 'c',
        additivesTags: ['en:e500ii'],
      );
      expect(
        note(ScoreService.score(p, user), NoteType.sodiumAdditive),
        isNotNull,
      );
    });
  });

  group('High cholesterol', () {
    final user = profile(tags: {DietTag.highCholesterol});

    test('saturated fat > 5 g is a conflict, > 1.5 g removes 15', () {
      const p = Product(
        barcode: '4',
        name: 'Butter cookies',
        nutriscoreGrade: 'd',
        nutriments: Nutriments(saturatedFat: 12),
      );
      final r = ScoreService.score(p, user);
      expect(note(r, NoteType.saturatedFat)?.isConflict, isTrue);
      expect(r.personal, 15);

      const yogurt = Product(
        barcode: '4b',
        name: 'Yogurt',
        nutriscoreGrade: 'b',
        nutriments: Nutriments(saturatedFat: 2),
      );
      final y = ScoreService.score(yogurt, user);
      expect(note(y, NoteType.saturatedFatModerate)?.delta, -15);
      expect(y.personal, 63);
    });

    test('hydrogenated oil is a conflict (FR keyword)', () {
      const p = Product(
        barcode: '5',
        name: 'x',
        nutriscoreGrade: 'c',
        ingredientsText:
            'Farine, huile de palme partiellement hydrogénée, sucre',
      );
      expect(
        note(ScoreService.score(p, user), NoteType.transFat)?.isConflict,
        isTrue,
      );
    });
  });

  group('Scope: three diseases only', () {
    test('the profile offers exactly diabetes, hypertension, cholesterol '
        'and the five diets', () {
      expect(DietTag.values.toSet(), {
        DietTag.diabetic,
        DietTag.hypertension,
        DietTag.highCholesterol,
        DietTag.vegetarian,
        DietTag.vegan,
        DietTag.halal,
        DietTag.glutenFree,
        DietTag.lactoseIntolerant,
      });
    });

    test('a high-protein, high-calorie product gets no bonus or penalty '
        'without a disease rule', () {
      final user = profile(tags: {DietTag.halal});
      const p = Product(
        barcode: '6',
        name: 'x',
        nutriscoreGrade: 'b',
        nutriments: Nutriments(proteins: 25, energyKcal: 500),
        ingredientsText: 'Eau, protéines de soja, café, sel iodé',
      );
      final r = ScoreService.score(p, user);
      expect(r.notes, isEmpty);
      expect(r.personal, r.general);
    });
  });

  group('Allergies', () {
    test('allergen in the ingredients -> contains, score 0', () {
      final user = profile(allergies: {Allergen.eggs});
      const p = Product(
        barcode: '7',
        name: 'Cake',
        nutriscoreGrade: 'b',
        ingredientsText: 'Farine de blé, sucre, oeufs frais, beurre',
      );
      final r = ScoreService.score(p, user);
      expect(r.allergyContains, ['eggs']);
      expect(r.personal, 0);
    });

    test('"peut contenir" part only gives traces, not contains', () {
      final user = profile(allergies: {Allergen.nuts});
      const p = Product(
        barcode: '8',
        name: 'Chocolate',
        nutriscoreGrade: 'd',
        ingredientsText: 'Sucre, beurre de cacao, lait. Peut contenir des traces de noisettes.',
      );
      final r = ScoreService.score(p, user);
      expect(r.allergyContains, isEmpty);
      expect(r.allergyTraces, ['nuts']);
      expect(r.personal, greaterThan(0));
    });

    test('Open Food Facts tags are used (allergens + traces)', () {
      final user = profile(allergies: {Allergen.soy, Allergen.sesame});
      const p = Product(
        barcode: '9',
        name: 'x',
        nutriscoreGrade: 'c',
        allergensTags: ['en:soybeans'],
        tracesTags: ['en:sesame-seeds'],
      );
      final r = ScoreService.score(p, user);
      expect(r.allergyContains, ['soy']);
      expect(r.allergyTraces, ['sesame']);
    });

    test('sulphites written only as E223 are detected', () {
      final user = profile(allergies: {Allergen.sulphites});
      const p = Product(
        barcode: '10',
        name: 'Dried apricots',
        nutriscoreGrade: 'c',
        additivesTags: ['en:e223'],
      );
      expect(ScoreService.score(p, user).allergyContains, ['sulphites']);
    });

    test('Arabic keyword and custom allergy', () {
      final user = profile(allergies: {Allergen.sesame}, other: ['kiwi']);
      const p = Product(
        barcode: '11',
        name: 'x',
        nutriscoreGrade: 'c',
        ingredientsText: 'دقيق، سمسم، كيوي، kiwi',
      );
      expect(ScoreService.score(p, user).allergyContains, ['sesame', 'kiwi']);
    });
  });
}
