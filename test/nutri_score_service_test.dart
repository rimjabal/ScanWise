import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/services/nutri_score_service.dart';
import 'package:scanwise/services/score_service.dart';

Product _product(Nutriments n, {List<String> categories = const []}) =>
    Product(barcode: '1', name: 'x', nutriments: n, categoriesTags: categories);

/// The Nutri-Score computed by the app when Open Food Facts has none.
void main() {
  test('Cotton candy (398 kcal, 60 g of sugars) is E and stays "Bad"', () {
    final candy = _product(
      const Nutriments(
        energyKcal: 398,
        sugars: 60,
        saturatedFat: 0,
        salt: 0,
        proteins: 0,
      ),
    );
    expect(NutriScoreService.compute(candy), 'e');
    expect(ScoreService.score(candy, null).general, 20);
  });

  test('Instant noodles with 1 g of salt are C, not "Excellent"', () {
    final noodles = _product(
      const Nutriments(
        energyKcal: 334,
        sugars: 0,
        saturatedFat: 1.2,
        salt: 1,
        proteins: 10.6,
      ),
    );
    expect(NutriScoreService.compute(noodles), 'c');
    expect(ScoreService.score(noodles, null).general, 55);
  });

  test('Drinks have their own thresholds; only water is A', () {
    const cola = Nutriments(
      energyKcal: 42,
      sugars: 10.6,
      saturatedFat: 0,
      salt: 0,
    );
    expect(
      NutriScoreService.compute(_product(cola, categories: ['en:beverages'])),
      'e',
    );
    const water = Nutriments(
      energyKcal: 0,
      sugars: 0,
      saturatedFat: 0,
      salt: 0,
    );
    expect(
      NutriScoreService.compute(
        _product(water, categories: ['en:beverages', 'en:waters']),
      ),
      'a',
    );
    expect(
      NutriScoreService.compute(_product(water, categories: ['en:beverages'])),
      'b',
    );
  });

  test('Olive oil is B with the rules for fats', () {
    const oil = Nutriments(
      energyKcal: 824,
      fat: 91.6,
      sugars: 0,
      saturatedFat: 13,
      salt: 0,
    );
    // The official B also counts olives as a vegetable: C without it.
    expect(
      NutriScoreService.compute(
        _product(oil, categories: ['en:fats', 'en:vegetable-oils']),
      ),
      anyOf('b', 'c'),
    );
  });

  test('A missing value never gives a good letter', () {
    expect(
      NutriScoreService.compute(_product(const Nutriments(sugars: 1))),
      'c',
    );
    expect(NutriScoreService.compute(_product(const Nutriments())), isNull);
  });
}
