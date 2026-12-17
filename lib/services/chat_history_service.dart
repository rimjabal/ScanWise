import '../models/ai_results.dart';
import 'supabase_service.dart';

/// Saves the chat in the Supabase "chat_messages" table, so the
/// conversation is still there next time. Online only: when offline the
/// chat still works, it just isn't saved.
///
/// [barcode] = the product the chat is about, or null for the general
/// nutrition chat (BF13). AI answers are saved with their sources.
class ChatHistoryService {
  /// Previous messages of this chat (the last 50), oldest first.
  static Future<List<ChatMessage>> load(String? barcode) async {
    final uid = SupabaseService.userId;
    if (uid == null) return [];
    try {
      final query = SupabaseService.client
          .from('chat_messages')
          .select('role, content, sources')
          .eq('user_id', uid);
      final rows =
          await (barcode == null
                  ? query.isFilter('barcode', null)
                  : query.eq('barcode', barcode))
              // Supabase sorts newest first by default: we take the
              // 50 newest, then put them back in reading order below.
              .order('created_at', ascending: false)
              .limit(50);
      return fromRows(rows);
    } catch (_) {
      return []; // offline, or supabase/schema.sql not run yet
    }
  }

  /// The last [perProduct] messages of several product chats, in one
  /// request (for the general chat). Barcode -> messages, oldest first.
  static Future<Map<String, List<ChatMessage>>> recentByProduct(
    List<String> barcodes, {
    int perProduct = 4,
  }) async {
    final uid = SupabaseService.userId;
    if (uid == null || barcodes.isEmpty) return {};
    try {
      final rows = await SupabaseService.client
          .from('chat_messages')
          .select('barcode, role, content, sources')
          .eq('user_id', uid)
          .inFilter('barcode', barcodes)
          .order('created_at', ascending: false)
          .limit(barcodes.length * perProduct * 2);
      return groupByProduct(rows, perProduct);
    } catch (_) {
      return {}; // offline: the general chat works without them
    }
  }

  /// Rows (newest first) -> the last [perProduct] messages of each
  /// product, in reading order. Public for the tests.
  static Map<String, List<ChatMessage>> groupByProduct(
    List<Map<String, dynamic>> rows,
    int perProduct,
  ) {
    final byProduct = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final list = byProduct.putIfAbsent(row['barcode'] as String, () => []);
      if (list.length < perProduct) list.add(row);
    }
    return {for (final e in byProduct.entries) e.key: fromRows(e.value)};
  }

  /// Rows as loaded (newest first) -> messages in reading order
  /// (oldest first). Public for the tests.
  static List<ChatMessage> fromRows(List<Map<String, dynamic>> rows) => [
    for (final row in rows.reversed)
      ChatMessage(
        row['content'] as String,
        fromUser: row['role'] == 'user',
        sources: AiSource.listFrom(row['sources']),
      ),
  ];

  /// Deletes this whole conversation from Supabase.
  /// Returns false when it failed (offline): the messages are still saved.
  static Future<bool> clear(String? barcode) async {
    final uid = SupabaseService.userId;
    if (uid == null) return false;
    try {
      final query = SupabaseService.client
          .from('chat_messages')
          .delete()
          .eq('user_id', uid);
      await (barcode == null
          ? query.isFilter('barcode', null)
          : query.eq('barcode', barcode));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> save(String? barcode, ChatMessage message) async {
    final uid = SupabaseService.userId;
    if (uid == null) return;
    try {
      await SupabaseService.client.from('chat_messages').insert({
        'user_id': uid,
        'barcode': barcode,
        'role': message.fromUser ? 'user' : 'assistant',
        'content': message.text,
        'sources': message.sources.map((s) => s.toJson()).toList(),
      });
    } catch (_) {
      // offline: the message is only shown, not saved
    }
  }
}
