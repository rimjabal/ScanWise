import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/additive.dart';

/// Loads our local additives database from assets/data/additives.json:
/// food additives (E-numbers) with a risk level.
class AdditiveService {
  AdditiveService._();
  static final AdditiveService instance = AdditiveService._();

  final Map<String, Additive> _additives = {};

  Future<void> load() async {
    if (_additives.isNotEmpty) return; // already loaded

    final food = jsonDecode(
      await rootBundle.loadString('assets/data/additives.json'),
    ) as Map;
    food.forEach((code, value) {
      _additives[code] = Additive.fromJson(code, value);
    });
  }

  /// Finds an additive from an Open Food Facts tag like "en:e330" or "e150d".
  /// Unknown additives get the risk "none" with no description.
  Additive lookup(String tag) {
    final code = tag.replaceFirst(RegExp(r'^[a-z]{2}:'), '').toLowerCase();
    // "e150d" may not be in the file but "e150" is: try without the letter.
    final base = code.replaceFirst(RegExp(r'[a-z]$'), '');
    return _additives[code] ??
        _additives[base] ??
        Additive(
          code: code,
          name: code.toUpperCase(),
          risk: Risk.none,
          descriptions: {},
        );
  }

  /// Finds E-numbers written in a free text (used by the OCR offline mode).
  /// "E 330", "e-330" and "E330" are all recognized.
  List<String> findENumbers(String text) {
    final matches = RegExp(r'\b[eE][\s-]?(\d{3,4}[a-d]?)\b').allMatches(text);
    return matches.map((m) => 'e${m.group(1)!.toLowerCase()}').toSet().toList();
  }
}
