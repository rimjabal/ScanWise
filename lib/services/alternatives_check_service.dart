import '../models/ai_results.dart';
import '../models/product.dart';
import '../models/user_profile.dart';
import 'score_service.dart';

/// BF16: before showing a "healthier alternative", the phone checks it
/// again with its own rules, whoever suggested it (Open Food Facts or the
/// AI server). An alternative is hidden when it:
///  - contains one of the user's allergens, or may contain traces of it,
///  - conflicts with the profile (gluten for gluten-free, pork for halal,
///    very salty for hypertension…).
/// Same rules as the scanner (ScoreService + PersonalScoreService).
class AlternativesCheckService {
  /// True when [product] is safe to suggest for [profile].
  static bool isSafeProduct(Product product, UserProfile? profile) {
    if (profile == null) return true;
    final score = ScoreService.score(product, profile);
    return score.allergyContains.isEmpty &&
        score.allergyTraces.isEmpty &&
        !score.hasConflict;
  }

  /// True when an AI idea is safe. An idea has no barcode and no
  /// nutrition values: we check its name and its explanation as if they
  /// were an ingredient list. Careful on purpose: "sans gluten" in the
  /// explanation also hides the idea for a gluten-free profile.
  static bool isSafeIdea(AiAlternative idea, UserProfile? profile) {
    if (profile == null) return true;
    final asProduct = Product(
      barcode: 'ai-idea',
      name: idea.name,
      ingredientsText: '${idea.name}. ${idea.why}',
    );
    return isSafeProduct(asProduct, profile);
  }

  /// Only the safe products, in the same order.
  static List<Product> safeProducts(List<Product> list, UserProfile? p) =>
      list.where((x) => isSafeProduct(x, p)).toList();

  /// Only the safe AI ideas, in the same order.
  static List<AiAlternative> safeIdeas(
    List<AiAlternative> list,
    UserProfile? p,
  ) => list.where((x) => isSafeIdea(x, p)).toList();
}
