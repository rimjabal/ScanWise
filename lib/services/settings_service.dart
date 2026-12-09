import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings: language, theme and "reduce motion".
///
/// Each setting is a [ValueNotifier]: when its value changes, the widgets
/// listening to it (see main.dart) rebuild automatically.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  final locale = ValueNotifier<Locale>(const Locale('fr'));
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
  final reduceMotion = ValueNotifier<bool>(false);

  /// Reads the saved settings when the app starts.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    locale.value = Locale(prefs.getString('language') ?? 'fr');
    themeMode.value = ThemeMode.values[prefs.getInt('theme') ?? 0];
    reduceMotion.value = prefs.getBool('reduceMotion') ?? false;
  }

  Future<void> setLanguage(String code) async {
    locale.value = Locale(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme', mode.index);
  }

  Future<void> setReduceMotion(bool value) async {
    reduceMotion.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reduceMotion', value);
  }

  /// Language code ("en", "fr" or "ar") used when we talk to Gemini.
  String get languageCode => locale.value.languageCode;
}
