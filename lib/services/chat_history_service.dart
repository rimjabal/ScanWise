import '../models/ai_results.dart';
import 'supabase_service.dart';

/// Saves the product chat in the Supabase "chat_messages" table, so the
/// conversation is still there next time. Online only: when offline the
/// chat still works, it just isn't saved.
class ChatHistoryService {
  /// Previous messages about this product, oldest first.
  static Future<List<ChatMessage>> load(String barcode) async {
    final uid = SupabaseService.userId;
    if (uid == null) return [];
    try {
      final rows = await SupabaseService.client
          .from('chat_messages')
          .select('role, content')
          .eq('user_id', uid)
          .eq('barcode', barcode)
          .order('created_at')
          .limit(50);
      return [
        for (final row in rows)
          ChatMessage(
            row['content'] as String,
            fromUser: row['role'] == 'user',
          ),
      ];
    } catch (_) {
      return []; // offline
    }
  }

  static Future<void> save(String barcode, ChatMessage message) async {
    final uid = SupabaseService.userId;
    if (uid == null) return;
    try {
      await SupabaseService.client.from('chat_messages').insert({
        'user_id': uid,
        'barcode': barcode,
        'role': message.fromUser ? 'user' : 'assistant',
        'content': message.text,
      });
    } catch (_) {
      // offline: the message is only shown, not saved
    }
  }
}
