import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scanwise/models/nutriments.dart';
import 'package:scanwise/models/product.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/additive_service.dart';
import 'package:scanwise/services/ai_service.dart';
import 'package:scanwise/services/chat_context_service.dart';
import 'package:scanwise/services/nutrition_calc_service.dart';
import 'package:scanwise/services/score_service.dart';

/// The client of the ScanWise AI server (services/ai_service.dart).
/// A fake HTTP client (MockClient) plays the server: no network needed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AdditiveService.instance.load());

  const profile = UserProfile(
    id: 'user-123',
    name: 'Rim Jabal',
    email: 'rim@example.com',
    tags: {DietTag.diabetic, DietTag.hypertension, DietTag.halal},
    allergies: {Allergen.eggs},
    otherAllergies: ['kiwi'],
  );
  const product = Product(
    barcode: '611',
    name: 'Biscuits',
    nutriscoreGrade: 'd',
    nutriments: Nutriments(sugars: 30, salt: 0.5),
    ingredientsText: 'Farine de blé, sucre, oeufs',
  );
  const targets = NutritionTargets(
    bmr: 1500,
    tdee: 2000,
    kcal: 1800,
    proteinG: 90,
    carbsG: 200,
    fatG: 60,
    bmi: 22,
    bmiCategory: BmiCategory.normal,
    weeklyChangeKg: 0,
    weeksToTarget: 0,
  );

  const source = {
    'title': 'Doc A',
    'organisation': 'Org',
    'date': '2026',
    'url': '',
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({}); // no saved AI answer
    dotenv.loadFromString(envString: 'RAG_SERVER_URL=http://ai.test:8000/');
    AiService.timeoutOverride = null;
  });

  /// A fake server: [answer] gets the path and the decoded JSON body.
  void fakeServer(Object? Function(String path, Map body) answer) {
    AiService.client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map;
      final json = answer(request.url.path, body);
      return http.Response.bytes(utf8.encode(jsonEncode(json)), 200);
    });
  }

  test('a product with additives is sent (it crashed before)', () async {
    // Indomie 0089686120110: the additive list crashed before the request,
    // leaving an endless spinner.
    var sent = <String, dynamic>{};
    fakeServer((path, body) {
      sent = Map<String, dynamic>.from(body);
      return {
        'status': 'ok',
        'text': 'Ok.',
        'sources': [source],
      };
    });
    const noodles = Product(
      barcode: '0089686120110',
      name: 'Indomie',
      additivesTags: ['en:e621', 'en:e330'],
    );
    final score = ScoreService.score(noodles, profile);
    expect(score.additives, isNotEmpty);
    final insight = await AiService.analyzeProduct(noodles, score, profile);
    expect(insight!.summary, 'Ok.');
    expect(
      (sent['product'] as Map)['additives'],
      hasLength(score.additives.length),
    );
  });

  test('the portion size is sent with the product', () {
    const candy = Product(
      barcode: '1',
      name: 'Cotton candy',
      servingSize: '1 bag (30 g)',
      servingGrams: 30,
    );
    final json = AiService.productJson(candy, null);
    expect(json['serving_size'], '1 bag (30 g)');
    expect(json['serving_g'], 30);
  });

  test('Open Food Facts portion: text or number, absurd values ignored', () {
    Product read(Object? q) => Product.fromApi({
      'code': '1',
      'serving_size': '30 g',
      'serving_quantity': q,
    });
    expect(read('30').servingGrams, 30);
    expect(read(30).servingGrams, 30);
    expect(read(0).servingGrams, isNull);
    expect(read(null).servingGrams, isNull);
    expect(read(99999).servingGrams, isNull);
  });

  group('Saved analyses', () {
    test('a good analysis is reused: the AI is asked only once', () async {
      var calls = 0;
      fakeServer((path, body) {
        calls++;
        return {
          'status': 'ok',
          'text': 'Trop sucré.',
          'sources': [source],
        };
      });
      final score = ScoreService.score(product, profile);
      final first = await AiService.analyzeProduct(product, score, profile);
      final again = await AiService.analyzeProduct(product, score, profile);
      expect(first!.summary, 'Trop sucré.');
      expect(again!.summary, 'Trop sucré.');
      expect(calls, 1);
    });

    test('a new profile or a failed answer asks again', () async {
      var calls = 0;
      fakeServer((path, body) {
        calls++;
        return {'status': 'no_source', 'text': 'Pas de source.'};
      });
      final score = ScoreService.score(product, profile);
      await AiService.analyzeProduct(product, score, profile);
      await AiService.analyzeProduct(product, score, profile);
      expect(calls, 2); // "no source" is never saved

      fakeServer((path, body) {
        calls++;
        return {
          'status': 'ok',
          'text': 'Ok.',
          'sources': [source],
        };
      });
      await AiService.analyzeProduct(product, score, profile);
      await AiService.analyzeProduct(product, score, null); // other profile
      expect(calls, 4);
    });
  });

  group('AI unavailable (BF23)', () {
    test('server unreachable: every AI method returns null, scores and '
        'allergy alerts still work on the phone', () async {
      AiService.client = MockClient(
        (_) => throw const SocketException('no route to host'),
      );
      final score = ScoreService.score(product, profile);

      expect(await AiService.analyzeProduct(product, score, profile), isNull);
      expect(
        await AiService.chat(product, score, profile, [], 'Sucre ?'),
        isNull,
      );
      expect(await AiService.analyzeIngredients('sucre', profile), isNull);
      expect(await AiService.generateMealPlan(targets, profile), isNull);

      // The phone's own rules don't need the server.
      expect(score.general, inInclusiveRange(0, 100));
      expect(score.allergyContains, ['eggs']);
      expect(score.personal, 0);
    });

    test('server too slow: gives up after the timeout', () async {
      AiService.timeoutOverride = const Duration(milliseconds: 50);
      AiService.client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        return http.Response('{}', 200);
      });
      expect(await AiService.chat(null, null, profile, [], 'Sucre ?'), isNull);
    });

    test('model down (HTTP 503): null', () async {
      AiService.client = MockClient((_) async => http.Response('', 503));
      final score = ScoreService.score(product, profile);
      expect(await AiService.analyzeProduct(product, score, profile), isNull);
    });

    test('no RAG_SERVER_URL in .env: no call at all', () async {
      dotenv.loadFromString(envString: 'SUPABASE_URL=x');
      var calls = 0;
      AiService.client = MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      });
      expect(AiService.isConfigured, isFalse);
      expect(await AiService.chat(null, null, profile, [], 'x'), isNull);
      expect(calls, 0);
    });
  });

  group('Privacy: only what the server needs', () {
    test('no name, email or id is sent', () async {
      late Map sent;
      fakeServer((path, body) {
        sent = body;
        return {
          'status': 'ok',
          'text': 'Ok.',
          'sources': [source],
        };
      });
      final score = ScoreService.score(product, profile);
      await AiService.chat(product, score, profile, [], 'Sucre ?');

      final text = jsonEncode(sent);
      expect(text, isNot(contains('Rim')));
      expect(text, isNot(contains('rim@example.com')));
      expect(text, isNot(contains('user-123')));
      expect((sent['profile'] as Map).keys.toSet(), {
        'diseases',
        'diets',
        'allergies',
        'language',
      });
    });

    test('diseases, diets and allergies use the server names', () {
      final json = AiService.profileJson(profile);
      expect(json['diseases'], unorderedEquals(['diabetes', 'hypertension']));
      expect(json['diets'], ['halal']);
      expect(json['allergies'], ['eggs', 'kiwi']);
      expect(json['language'], 'fr');
    });
  });

  group('Answers with their sources (BF12)', () {
    test('product: the explanation keeps its sources', () async {
      final paths = <String>[];
      fakeServer((path, body) {
        paths.add(path);
        return {
          'status': 'ok',
          'text': 'Trop sucré.',
          'positives': ['a'],
          'cautions': ['b'],
          'sources': [source],
        };
      });
      final score = ScoreService.score(product, profile);
      final insight = await AiService.analyzeProduct(product, score, profile);

      expect(insight!.summary, 'Trop sucré.');
      expect(insight.sources.single.title, 'Doc A');
      // Only the explanation: ideas are asked by the alternatives section.
      expect(paths, ['/explain']);
    });

    test('product: a failed explanation is asked once more', () async {
      var calls = 0;
      AiService.client = MockClient((request) async {
        calls++;
        if (calls == 1) return http.Response('busy', 503);
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'text': 'Ok.',
            'sources': [source],
          }),
          200,
        );
      });
      final score = ScoreService.score(product, profile);
      final insight = await AiService.analyzeProduct(product, score, profile);
      expect(insight!.summary, 'Ok.');
      expect(calls, 2);
    });

    test('ideas keep their own sources', () async {
      fakeServer(
        (path, body) => {
          'status': 'ok',
          'text': '',
          'alternatives': [
            {'name': 'Lentilles', 'why': 'fibres'},
          ],
          'sources': [source],
        },
      );
      final score = ScoreService.score(product, profile);
      final ideas = await AiService.alternativeIdeas(product, score, profile);
      expect(ideas!.ideas.single.name, 'Lentilles');
      expect(ideas.sources.single.title, 'Doc A');
    });

    test('no reliable source: the message is shown, without ideas', () async {
      fakeServer(
        (path, body) => path == '/explain'
            ? {'status': 'no_source', 'text': 'Pas trouvé.', 'sources': []}
            : {'status': 'unsafe', 'text': 'x', 'alternatives': []},
      );
      final score = ScoreService.score(product, profile);
      final insight = await AiService.analyzeProduct(product, score, profile);
      expect(insight!.summary, 'Pas trouvé.');
      expect(insight.sources, isEmpty);
      final ideas = await AiService.alternativeIdeas(product, score, profile);
      expect(ideas!.ideas, isEmpty);
    });

    test(
      'general chat sends the recent scans; product chat does not',
      () async {
        final sent = <Map>[];
        fakeServer((path, body) {
          sent.add(body);
          return {
            'status': 'ok',
            'text': 'Ok.',
            'sources': [source],
          };
        });
        final scans = [
          ChatContextService.scanJson(name: 'Hawai', generalScore: 30),
        ];
        await AiService.chat(
          null,
          null,
          profile,
          [],
          'Hawai ?',
          scanned: scans,
        );
        final score = ScoreService.score(product, profile);
        await AiService.chat(
          product,
          score,
          profile,
          [],
          'Sucre ?',
          scanned: scans,
        );
        expect((sent[0]['scanned'] as List).single['name'], 'Hawai');
        expect(sent[1].containsKey('scanned'), isFalse);
        expect(sent[1].containsKey('product'), isTrue);
      },
    );

    test('chat answer keeps its sources; product is optional', () async {
      late Map sent;
      fakeServer((path, body) {
        sent = body;
        return {
          'status': 'ok',
          'text': 'Oui.',
          'sources': [source],
        };
      });
      final reply = await AiService.chat(null, null, profile, [], 'Dattes ?');
      expect(reply!.text, 'Oui.');
      expect(reply.sources.single.organisation, 'Org');
      expect(sent.containsKey('product'), isFalse);
    });

    test('ingredient photo: the AI explains, it gives no score', () async {
      fakeServer(
        (path, body) => {
          'status': 'ok',
          'text': 'Contient du sucre.',
          'cautions': ['sucre'],
          'sources': [source],
        },
      );
      final analysis = await AiService.analyzeIngredients('sucre', profile);
      expect(analysis!.summary, 'Contient du sucre.');
      expect(analysis.sources, isNotEmpty);
    });

    test('meal plan: sources kept, saved with the plan', () async {
      fakeServer(
        (path, body) => {
          'status': 'ok',
          'text': '',
          'title': 'Journée',
          'meals': [
            {
              'meal': 'lunch',
              'foods': ['Lentilles'],
              'kcal': 500,
              'protein': 20,
              'carbs': 60,
              'fat': 10,
            },
          ],
          'sources': [source],
        },
      );
      final plan = await AiService.generateMealPlan(targets, profile);
      expect(plan!.meals.single.foods, ['Lentilles']);
      expect(plan.toJson()['sources'], [source]);
    });

    test('meal plan refused by the server: no meals, its message', () async {
      fakeServer((path, body) => {'status': 'unsafe', 'text': 'Allergène.'});
      final plan = await AiService.generateMealPlan(targets, profile);
      expect(plan!.meals, isEmpty);
      expect(plan.notice, 'Allergène.');
    });
  });

  test('the AI never invents nutrition values (food search)', () async {
    expect(await AiService.estimateFood('harira'), isNull);
  });
}
