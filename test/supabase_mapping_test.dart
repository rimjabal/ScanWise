import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scanwise/models/allergen.dart';
import 'package:scanwise/models/user_profile.dart';
import 'package:scanwise/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tests for the Supabase layer that don't need a real server:
/// the "profiles" row <-> UserProfile mapping and the auth error mapping.
void main() {
  group('UserProfile <-> profiles row', () {
    test('reads the diet columns from a Supabase row', () {
      final profile = UserProfile.fromRow({
        'id': 'abc',
        'full_name': 'Rim Jabal',
        'avatar_url': null,
        'language': 'ar',
        'halal': true,
        'gluten_free': true,
        'diabetic': false,
        'weight_loss': true,
        'hypertension': true,
        'allergies': ['eggs', 'sesame', 'kiwi'],
      }, email: 'rim@example.com');

      expect(profile.id, 'abc');
      expect(profile.name, 'Rim Jabal');
      expect(profile.language, 'ar');
      expect(profile.initials, 'RJ');
      expect(profile.tags, {
        DietTag.halal,
        DietTag.glutenFree,
        DietTag.weightLoss,
        DietTag.hypertension,
      });
      // Known names -> allergens, the rest -> custom allergies.
      expect(profile.allergies, {Allergen.eggs, Allergen.sesame});
      expect(profile.otherAllergies, ['kiwi']);
    });

    test('writes one true/false column per diet', () {
      const profile = UserProfile(
        id: 'abc',
        name: 'Rim',
        email: 'rim@example.com',
        tags: {DietTag.lactoseIntolerant, DietTag.nutAllergy},
      );
      final row = profile.toRow();

      expect(row['full_name'], 'Rim');
      expect(row['lactose_intolerant'], isTrue);
      expect(row['nut_allergy'], isTrue);
      expect(row['vegan'], isFalse);
      // One column per diet/condition + full_name + language + allergies.
      expect(row.length, DietTag.values.length + 3);
    });

    test('the offline JSON copy gives back the same profile', () {
      const profile = UserProfile(
        id: 'abc',
        name: 'Rim',
        email: 'rim@example.com',
        avatarUrl: 'https://x.supabase.co/avatar.jpg',
        tags: {DietTag.vegan, DietTag.vegetarian},
      );
      final copy = UserProfile.fromJson(profile.toJson());

      expect(copy.id, profile.id);
      expect(copy.email, profile.email);
      expect(copy.avatarUrl, profile.avatarUrl);
      expect(copy.tags, profile.tags);
    });
  });

  group('Supabase auth errors -> AuthError', () {
    test('wrong password', () {
      expect(
        AuthService.errorFrom(
          const AuthException('Invalid login', code: 'invalid_credentials'),
        ),
        AuthError.invalidCredentials,
      );
    });

    test('email already used', () {
      expect(
        AuthService.errorFrom(
          const AuthException('exists', code: 'user_already_exists'),
        ),
        AuthError.emailTaken,
      );
    });

    test('email not confirmed', () {
      expect(
        AuthService.errorFrom(
          const AuthException('confirm', code: 'email_not_confirmed'),
        ),
        AuthError.emailNotConfirmed,
      );
    });

    test('weak password', () {
      expect(
        AuthService.errorFrom(
          AuthWeakPasswordException(
            message: 'weak',
            statusCode: '422',
            reasons: ['length'],
          ),
        ),
        AuthError.weakPassword,
      );
    });

    test('no internet', () {
      expect(
        AuthService.errorFrom(AuthRetryableFetchException()),
        AuthError.network,
      );
      expect(
        AuthService.errorFrom(const SocketException('offline')),
        AuthError.network,
      );
    });

    test('anything else', () {
      expect(AuthService.errorFrom(Exception('?')), AuthError.unknown);
    });
  });
}
