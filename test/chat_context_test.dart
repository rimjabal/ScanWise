import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/ai_results.dart';
import 'package:scanwise/services/chat_context_service.dart';
import 'package:scanwise/services/chat_history_service.dart';

void main() {
  test('product chats: the last messages of each product, in order', () {
    // As Supabase returns them: newest first, all products mixed.
    final rows = [
      {'barcode': 'A', 'role': 'assistant', 'content': 'a4', 'sources': []},
      {'barcode': 'B', 'role': 'user', 'content': 'b1', 'sources': []},
      {'barcode': 'A', 'role': 'user', 'content': 'a3', 'sources': []},
      {'barcode': 'A', 'role': 'assistant', 'content': 'a2', 'sources': []},
    ];
    final chats = ChatHistoryService.groupByProduct(rows, 2);
    expect(chats['A']!.map((m) => m.text), ['a3', 'a4']);
    expect(chats['B']!.single.fromUser, isTrue);
  });

  test('a scan carries its portion size for the server', () {
    final json = ChatContextService.scanJson(
      name: 'Cotton candy',
      servingSize: '1 bag (30 g)',
      servingGrams: 30,
    );
    expect(json['serving_size'], '1 bag (30 g)');
    expect(json['serving_g'], 30);
    expect(
      ChatContextService.scanJson(name: 'X').containsKey('serving_g'),
      isFalse,
    );
  });

  test('a scan for the general chat: values, scores and its chat', () {
    final json = ChatContextService.scanJson(
      name: 'Hawai',
      perHundredGrams: {'sugars_g': 12.0, 'salt_g': null},
      generalScore: 30,
      personalScore: 15,
      chat: [const ChatMessage('Sucré ?', fromUser: true)],
    );
    expect(json['per_100g'], {'sugars_g': 12.0}); // unknown values left out
    expect(json['personal_score'], 15);
    expect(json['chat'], [
      {'role': 'user', 'text': 'Sucré ?'},
    ]);
  });
}
