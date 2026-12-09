import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/food_search_service.dart';
import 'package:scanwise/services/score_service.dart';

/// Tests for the food search (local part only: no internet in tests).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Quantity parsing', () {
    test('"2 eggs" -> 2 pieces', () {
      final q = FoodSearchService.parseQuery('2 eggs');
      expect(q.name, 'eggs');
      expect(q.count, 2);
      expect(q.grams, isNull);
    });

    test('"150g riz" and "riz 150 g" -> 150 grams', () {
      expect(FoodSearchService.parseQuery('150g riz').grams, 150);
      final q = FoodSearchService.parseQuery('riz 150 g');
      expect(q.name, 'riz');
      expect(q.grams, 150);
    });

    test('Arabic digits and unit: "٢٠٠ غ أرز"', () {
      final q = FoodSearchService.parseQuery('٢٠٠ غ أرز');
      expect(q.grams, 200);
      expect(q.name, 'أرز');
    });

    test('no number -> just a name', () {
      final q = FoodSearchService.parseQuery('Harira');
      expect(q.name, 'harira');
      expect(q.count, isNull);
      expect(q.grams, isNull);
    });
  });

  group('Local foods (assets/data/foods.json)', () {
    test('the file has about 150 foods with valid values', () async {
      final foods = await FoodSearchService.localFoods();
      expect(foods.length, greaterThanOrEqualTo(150));
      for (final f in foods) {
        expect(f.names.keys, containsAll(['en', 'fr', 'ar']));
        expect(f.per100g.kcal, greaterThanOrEqualTo(0));
        for (final a in f.allergens) {
          expect(Allergen.fromName(a), isNotNull, reason: '${f.id}: $a');
        }
      }
    });

    test('"eggs", "oeufs" and "بيض" all find the egg (50 g each)', () async {
      for (final word in ['eggs', 'oeufs', 'Œufs', 'بيض']) {
        final results = await FoodSearchService.searchLocal(word);
        expect(results.first.id, 'egg', reason: word);
      }
      final egg = (await FoodSearchService.searchLocal('egg')).first;
      expect(egg.unitGrams, 50);
    });

    test('Moroccan dishes are found by their darija name', () async {
      expect(
        (await FoodSearchService.searchLocal('harira')).first.id,
        'harira',
      );
      expect(
        (await FoodSearchService.searchLocal('msemen')).first.id,
        'msemen',
      );
      expect((await FoodSearchService.searchLocal('amlou')).first.id, 'amlou');
    });

    test('macros are recomputed for the quantity', () async {
      final egg = (await FoodSearchService.searchLocal('egg')).first;
      final two = egg.per100g.forGrams(100); // 2 eggs × 50 g
      expect(two.kcal, egg.per100g.kcal);
      final one = egg.per100g.forGrams(50);
      expect(one.protein, closeTo(egg.per100g.protein / 2, 0.001));
    });

    test(
      'a food checked against the profile: egg allergy -> contains',
      () async {
        final egg = (await FoodSearchService.searchLocal('egg')).first;
        const user = UserProfile(
          id: 'u',
          name: 'T',
          email: 't@t.t',
          allergies: {Allergen.eggs},
        );
        final r = ScoreService.score(egg.toProduct(), user);
        expect(r.allergyContains, ['eggs']);
      },
    );
  });
}
