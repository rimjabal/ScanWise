import '../models/ai_results.dart';
import 'supabase_service.dart';

/// Where an AI answer was shown (column "kind" of ai_feedback).
enum FeedbackKind { product, chat, photo, mealPlan }

/// BF18: "Was this answer useful?" (thumbs up / down) under an AI answer.
/// Saved in the Supabase table "ai_feedback" (each user sees only their
/// own rows, RLS). The team reads it to improve the knowledge base.
class FeedbackService {
  /// Saves one vote. Returns false when it couldn't be saved
  /// (not logged in, offline…).
  static Future<bool> send({
    required FeedbackKind kind,
    required bool helpful,
    required String answer,
    String? question,
    List<AiSource> sources = const [],
  }) async {
    final uid = SupabaseService.userId;
    if (uid == null) return false;
    try {
      await SupabaseService.client
          .from('ai_feedback')
          .insert(
            row(
              kind: kind,
              helpful: helpful,
              answer: answer,
              question: question,
              sources: sources,
            )..['user_id'] = uid,
          );
      return true;
    } catch (_) {
      return false; // offline, or table not created yet
    }
  }

  /// The row we insert (without user_id). Public for the tests.
  static Map<String, dynamic> row({
    required FeedbackKind kind,
    required bool helpful,
    required String answer,
    String? question,
    List<AiSource> sources = const [],
  }) => {
    'kind': switch (kind) {
      FeedbackKind.product => 'product',
      FeedbackKind.chat => 'chat',
      FeedbackKind.photo => 'photo',
      FeedbackKind.mealPlan => 'meal_plan',
    },
    'helpful': helpful,
    'question': question,
    // Long answers are cut: the start is enough to find the problem.
    'answer': answer.length > 2000 ? answer.substring(0, 2000) : answer,
    'sources': sources.map((s) => s.toJson()).toList(),
  };
}
