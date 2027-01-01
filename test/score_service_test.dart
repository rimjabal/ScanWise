import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/score_result.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/additive_service.dart';
import 'package:scanwise/services/score_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AdditiveService.instance.load());

  test('Nutri-Score B + limited additive = 71 (Good)', () {
    const p = Product(
      barcode: '1',
      name: 'x',
      nutriscoreGrade: 'b',
      additivesTags: ['en:e471'],
    );
    // 0.6*80 + 0.3*75 + 0 = 70.5 -> 71
    expect(ScoreService.score(p, null).general, 71);
  });

  test('High-risk additive caps the score at 49', () {
    const p = Product(
      barcode: '2',
      name: 'x',
      nutriscoreGrade: 'a',
      additivesTags: ['en:e250'],
      labelsTags: ['en:organic'],
    );
    final r = ScoreService.score(p, null);
    expect(r.general, 49);
    expect(r.cap, ScoreCap.additive);
  });

  group('Ceilings', () {
    ScoreResult byGrade(String grade, {List<String> labels = const []}) =>
        ScoreService.score(
          Product(
            barcode: grade,
            name: 'x',
            nutriscoreGrade: grade,
            labelsTags: labels,
          ),
          null,
        );

    test('Nutri-Score C, D and E are capped, A and B are not', () {
      expect(byGrade('a').general, 90);
      expect(byGrade('b').general, 78);
      expect(byGrade('c').general, 55);
      expect(byGrade('d').general, 35);
      expect(byGrade('e').general, 20);
      expect(byGrade('b').cap, isNull);
      expect(byGrade('d').cap, ScoreCap.nutrition);
      expect(byGrade('d').capValue, 35);
    });

    test('an organic label does not lift the ceiling', () {
      expect(byGrade('e', labels: ['en:organic']).general, 20);
    });

    test('no nutrition data: 49 at most, never "Good"', () {
      final r = ScoreService.score(
        const Product(barcode: 'n', name: 'x'),
        null,
      );
      expect(r.general, 49);
      expect(r.cap, ScoreCap.missingData);
    });

    test('the lowest ceiling wins (E + high-risk additive)', () {
      const p = Product(
        barcode: 'l',
        name: 'x',
        nutriscoreGrade: 'e',
        additivesTags: ['en:e330'],
      );
      expect(ScoreService.score(p, null).general, 20);
      expect(ScoreService.nutritionCeiling(10), 20);
      expect(ScoreService.nutritionCeiling(56), 100);
    });
  });

  test('Organic adds 10 points', () {
    const p = Product(
      barcode: '3',
      name: 'x',
      nutriscoreGrade: 'a',
      labelsTags: ['en:organic'],
    );
    expect(ScoreService.score(p, null).general, 100);
  });

  test('Halal profile: gelatin is a conflict, vinaigre is not wine', () {
    const profile = UserProfile(
      id: 'test-user',
      name: 'A',
      email: 'a@a.a',
      tags: {DietTag.halal},
    );
    const gummies = Product(
      barcode: '4',
      name: 'x',
      nutriscoreGrade: 'c',
      ingredientsText: 'Sucre, sirop de glucose, gélatine, arômes',
    );
    const pickles = Product(
      barcode: '5',
      name: 'x',
      nutriscoreGrade: 'c',
      ingredientsText: 'Cornichons, vinaigre, sel',
    );
    expect(ScoreService.score(gummies, profile).hasConflict, isTrue);
    expect(ScoreService.score(gummies, profile).personal, 15);
    expect(ScoreService.score(pickles, profile).hasConflict, isFalse);
  });

  test('Diabetic profile: sugar is graded, then a conflict', () {
    const profile = UserProfile(
      id: 'test-user',
      name: 'A',
      email: 'a@a.a',
      tags: {DietTag.diabetic},
    );
    ScoreResult withSugar(double sugars) => ScoreService.score(
      Product(
        barcode: '6',
        name: 'x',
        nutriscoreGrade: 'b',
        nutriments: Nutriments(sugars: sugars),
      ),
      profile,
    );
    expect(withSugar(4.9).personal, 78);
    expect(withSugar(5).personal, 68);
    expect(withSugar(10).personal, 53);
    expect(withSugar(22.5).personal, 15);
    expect(withSugar(22.5).hasConflict, isTrue);
  });

  test('Arabic keyword is detected (pork)', () {
    const profile = UserProfile(
      id: 'test-user',
      name: 'A',
      email: 'a@a.a',
      tags: {DietTag.halal},
    );
    const p = Product(
      barcode: '7',
      name: 'x',
      nutriscoreGrade: 'c',
      ingredientsText: 'لحم خنزير، ملح',
    );
    expect(ScoreService.score(p, profile).hasConflict, isTrue);
  });

  test('OCR text: E-numbers are found', () {
    expect(AdditiveService.instance.findENumbers('Sucre, E 330, e-250, E471'), [
      'e330',
      'e250',
      'e471',
    ]);
  });
}
