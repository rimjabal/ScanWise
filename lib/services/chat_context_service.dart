import '../models/ai_results.dart';
import 'chat_history_service.dart';
import 'profile_service.dart';
import 'score_service.dart';
import 'storage_service.dart';

/// What the general chat knows about the user's products: the last scans
/// (name, values, scores) and the last messages of each product's own chat.
/// So the user can ask "is the yogurt I scanned good for me?" there.
///
/// Sent only to the team's AI server, like the rest of the chat.
class ChatContextService {
  static const maxProducts = 10; // most recent scans sent
  static const messagesPerProduct = 4; // last messages of each product chat

  /// The recent scans, newest first, in the shape the server expects.
  static Future<List<Map<String, dynamic>>> recentScans() async {
    final history = await StorageService.instance.getHistory(refresh: false);
    final products = history
        .where((s) => !s.isPhoto && s.product.barcode.isNotEmpty)
        .take(maxProducts)
        .toList();
    final chats = await ChatHistoryService.recentByProduct([
      for (final s in products) s.product.barcode,
    ], perProduct: messagesPerProduct);
    final profile = ProfileService.instance.current;

    final result = <Map<String, dynamic>>[];
    for (final saved in products) {
      final barcode = saved.product.barcode;
      // The full product (with its values) if the phone kept a copy.
      final full = await StorageService.instance.getCachedProduct(barcode);
      final product = full ?? saved.product;
      final score = full == null ? null : ScoreService.score(full, profile);
      final n = product.nutriments;
      result.add(
        scanJson(
          name: product.name,
          brand: product.brand,
          category: product.categoryName,
          servingSize: product.servingSize,
          servingGrams: product.servingGrams,
          perHundredGrams: full == null
              ? const {}
              : {
                  'kcal': n.energyKcal,
                  'carbohydrates_g': n.carbohydrates,
                  'sugars_g': n.sugars,
                  'salt_g': n.salt,
                  'saturated_fat_g': n.saturatedFat,
                },
          generalScore: score?.general ?? saved.score,
          personalScore: score?.personal,
          chat: chats[barcode] ?? const [],
        ),
      );
    }
    return result;
  }

  /// One scan as JSON (public for the tests).
  static Map<String, dynamic> scanJson({
    required String name,
    String brand = '',
    String category = '',
    String servingSize = '',
    double? servingGrams,
    Map<String, double?> perHundredGrams = const {},
    int? generalScore,
    int? personalScore,
    List<ChatMessage> chat = const [],
  }) => {
    'name': name,
    if (brand.isNotEmpty) 'brand': brand,
    if (category.isNotEmpty) 'category': category,
    // The portion: the server computes grams per portion from it.
    if (servingSize.isNotEmpty)
      'serving_size': servingSize.length > 100
          ? servingSize.substring(0, 100)
          : servingSize,
    'serving_g': ?servingGrams,
    if (perHundredGrams.isNotEmpty)
      'per_100g': {
        for (final e in perHundredGrams.entries)
          if (e.value != null) e.key: e.value,
      },
    'general_score': ?generalScore,
    'personal_score': ?personalScore,
    'chat': [
      for (final m in chat)
        {
          'role': m.fromUser ? 'user' : 'assistant',
          // Short: the server only needs the gist of earlier answers.
          'text': m.text.length > 400 ? m.text.substring(0, 400) : m.text,
        },
    ],
  };
}
