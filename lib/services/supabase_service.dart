import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One place to start Supabase and get the client.
///
/// The URL and the anon (public) key come from the .env file.
/// The anon key is safe to ship in the app: Row Level Security policies
/// (see supabase/schema.sql) make sure each user only sees their own rows.
class SupabaseService {
  static bool _ready = false;

  /// False when .env has no Supabase URL/key: login then shows an error.
  static bool get isConfigured => _ready;

  /// Called once in main.dart, before runApp.
  static Future<void> init() async {
    final url = dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
    final key = dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim() ?? '';
    if (url.isEmpty || key.isEmpty) return;

    // supabase_flutter keeps the session on the phone, so the user stays
    // logged in after closing the app (and even offline).
    // "publishableKey" is the new name of the anon key parameter.
    await Supabase.initialize(url: url, publishableKey: key);
    _ready = true;
  }

  static SupabaseClient get client => Supabase.instance.client;

  /// Id of the logged-in user, or null.
  static String? get userId => _ready ? client.auth.currentUser?.id : null;
}
