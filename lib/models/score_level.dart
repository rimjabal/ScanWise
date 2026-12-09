/// The 4 levels of a score, like Yuka.
///
/// Excellent: 75-100, Good: 50-74, Poor: 25-49, Bad: 0-24.
enum ScoreLevel {
  excellent,
  good,
  poor,
  bad;

  static ScoreLevel fromScore(int score) {
    if (score >= 75) return ScoreLevel.excellent;
    if (score >= 50) return ScoreLevel.good;
    if (score >= 25) return ScoreLevel.poor;
    return ScoreLevel.bad;
  }
}
