import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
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
    expect(r.cappedByAdditive, isTrue);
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

  test('Diabetic profile lowers sugary products', () {
    const profile = UserProfile(
      id: 'test-user',
      name: 'A',
      email: 'a@a.a',
      tags: {DietTag.diabetic},
    );
    const soda = Product(
      barcode: '6',
      name: 'x',
      nutriscoreGrade: 'e',
      nutriments: Nutriments(sugars: 25),
    );
    final r = ScoreService.score(soda, profile);
    expect(r.personal, r.general - 25);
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

  test('Cosmetic with a high-risk ingredient is Bad', () {
    const p = Product(
      barcode: '8',
      name: 'x',
      isCosmetic: true,
      ingredientsText: 'Aqua, Propylparaben, Parfum, Limonene',
    );
    // high -> 20, minus 3 per other risky ingredient (2) = 14
    expect(ScoreService.score(p, null).general, 14);
  });

  test('OCR text: E-numbers are found', () {
    expect(AdditiveService.instance.findENumbers('Sucre, E 330, e-250, E471'), [
      'e330',
      'e250',
      'e471',
    ]);
  });
}
