import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'supabase_service.dart';

/// The user's profile, stored in the Supabase "profiles" table.
///
/// The row is created automatically by a database trigger at sign-up
/// (see supabase/schema.sql). We also keep a copy in shared_preferences,
/// so "Your score" still works when the phone is offline.
class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  static const _cacheKey = 'profile_cache';

  /// The logged-in user's profile (null when logged out).
  UserProfile? current;

  SupabaseClient get _db => SupabaseService.client;

  /// Loads the profile from Supabase, or from the local copy if offline.
  Future<void> load() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final row = await _db
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single(); // exactly one row expected
      current = UserProfile.fromRow(row, email: user.email ?? '');
      await _saveCache();
    } catch (_) {
      // Offline: use the copy saved last time (if it's the same user).
      final cached = await _readCache();
      current = (cached != null && cached.id == user.id)
          ? cached
          : UserProfile(
              id: user.id,
              name: (user.userMetadata?['full_name'] ?? '') as String,
              email: user.email ?? '',
            );
    }
  }

  /// Saves name + diets. Returns false if Supabase couldn't be reached
  /// (the change is still kept on the phone).
  Future<bool> save(UserProfile profile) async {
    current = profile;
    await _saveCache();
    try {
      // upsert (not update): also works for an account created before the
      // trigger existed, which has no profile row yet.
      await _db.from('profiles').upsert({'id': profile.id, ...profile.toRow()});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Remembers the app language in the profile (ignored when offline).
  Future<void> saveLanguage(String code) async {
    final profile = current;
    if (profile == null) return;
    await save(profile.copyWith(language: code));
  }

  /// Uploads a profile photo to the public "avatars" bucket and saves its
  /// URL in the profile. Path: `avatars/<user id>/avatar.jpg`
  /// Throws if the upload fails (the screen shows a SnackBar).
  Future<void> uploadAvatar(File photo) async {
    final profile = current;
    if (profile == null) return;
    final path = '${profile.id}/avatar.jpg';

    await _db.storage
        .from('avatars')
        .upload(
          path,
          photo,
          // upsert: replace the old photo instead of failing.
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );

    // Same file name every time, so we add "?v=<time>" to the URL:
    // otherwise the phone would keep showing the old cached image.
    final url =
        '${_db.storage.from('avatars').getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
    await _db.from('profiles').upsert({'id': profile.id, 'avatar_url': url});
    current = profile.copyWith(avatarUrl: url);
    await _saveCache();
  }

  /// Called at logout.
  Future<void> clear() async {
    current = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
  }

  Future<void> _saveCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(current!.toJson()));
  }

  Future<UserProfile?> _readCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    return raw == null ? null : UserProfile.fromJson(jsonDecode(raw));
  }
}
