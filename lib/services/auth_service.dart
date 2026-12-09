import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_service.dart';
import 'settings_service.dart';
import 'storage_service.dart';
import 'supabase_service.dart';

/// What can go wrong with login / register / reset password.
/// The screens translate each value (see l10n_helpers.dart → authErrorLabel).
enum AuthError {
  invalidCredentials,
  emailTaken,
  emailNotConfirmed,
  weakPassword,
  rateLimited,
  network,
  notConfigured, // no Supabase URL/key in .env
  confirmEmailSent, // not really an error: "check your inbox"
  unknown,
}

/// Email + password authentication with Supabase Auth.
/// Every method returns null on success, or an [AuthError].
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  GoTrueClient get _auth => SupabaseService.client.auth;

  /// True when a session is saved on the phone (the user stays logged in).
  bool get hasSession =>
      SupabaseService.isConfigured && _auth.currentSession != null;

  /// Creates the account. The "profiles" row is created by the database
  /// trigger, using the full_name and language we send in `data`.
  Future<AuthError?> register(String name, String email, String password) {
    return _run(() async {
      final response = await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': name.trim(),
          'language': SettingsService.instance.languageCode,
        },
      );
      // With "Confirm email" ON, Supabase doesn't say the email is taken
      // (for privacy): it returns a user with no identities instead.
      if (response.user?.identities?.isEmpty ?? false) {
        return AuthError.emailTaken;
      }
      // No session = the user must click the link in the email first.
      if (response.session == null) return AuthError.confirmEmailSent;
      await _afterLogin();
      return null;
    });
  }

  Future<AuthError?> login(String email, String password) {
    return _run(() async {
      await _auth.signInWithPassword(email: email.trim(), password: password);
      await _afterLogin();
      return null;
    });
  }

  /// Sends a "reset your password" email.
  Future<AuthError?> resetPassword(String email) {
    return _run(() async {
      await _auth.resetPasswordForEmail(email.trim());
      return null;
    });
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Offline: the local session is removed anyway.
    }
    await ProfileService.instance.clear();
  }

  /// Loads the profile, applies the saved language, and syncs the
  /// local history with Supabase.
  Future<void> _afterLogin() async {
    await ProfileService.instance.load();
    final language = ProfileService.instance.current?.language;
    if (language != null && language != SettingsService.instance.languageCode) {
      await SettingsService.instance.setLanguage(language);
    }
    unawaited(StorageService.instance.sync()); // runs in the background
  }

  /// Runs an auth call and converts its exceptions into an [AuthError].
  Future<AuthError?> _run(Future<AuthError?> Function() action) async {
    if (!SupabaseService.isConfigured) return AuthError.notConfigured;
    try {
      return await action();
    } catch (e) {
      return errorFrom(e);
    }
  }

  /// Converts a Supabase exception into an [AuthError].
  /// Error codes: https://supabase.com/docs/guides/auth/debugging/error-codes
  static AuthError errorFrom(Object e) {
    if (e is AuthRetryableFetchException ||
        e is SocketException ||
        e is TimeoutException) {
      return AuthError.network;
    }
    if (e is AuthWeakPasswordException) return AuthError.weakPassword;
    if (e is AuthException) {
      switch (e.code) {
        case 'invalid_credentials':
          return AuthError.invalidCredentials;
        case 'user_already_exists':
        case 'email_exists':
          return AuthError.emailTaken;
        case 'email_not_confirmed':
          return AuthError.emailNotConfirmed;
        case 'weak_password':
          return AuthError.weakPassword;
        case 'over_email_send_rate_limit':
        case 'over_request_rate_limit':
          return AuthError.rateLimited;
      }
    }
    return AuthError.unknown;
  }
}
