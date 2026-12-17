import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/services/chat_history_service.dart';

/// Supabase returns the chat rows newest first: the chat must still show
/// them in reading order (question, then its answer).
void main() {
  test('rows newest first -> messages oldest first, with sources', () {
    // As Supabase returns them: .order('created_at', ascending: false)
    final rows = [
      {
        'role': 'assistant',
        'content': 'Answer',
        'sources': [
          {'title': 'Doc A', 'organisation': 'Org', 'date': '2026'},
        ],
      },
      {'role': 'user', 'content': 'Question', 'sources': []},
    ];

    final messages = ChatHistoryService.fromRows(rows);

    expect(messages.map((m) => m.text), ['Question', 'Answer']);
    expect(messages.first.fromUser, isTrue);
    expect(messages.last.fromUser, isFalse);
    expect(messages.last.sources.single.title, 'Doc A');
  });

  test('old rows without a sources column still load', () {
    final messages = ChatHistoryService.fromRows([
      {'role': 'user', 'content': 'Q'},
    ]);
    expect(messages.single.sources, isEmpty);
  });
}
