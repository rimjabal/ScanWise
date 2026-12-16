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
      // weight_loss is an old column: it is no longer read.
      expect(profile.tags, {
        DietTag.halal,
        DietTag.glutenFree,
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
        tags: {DietTag.lactoseIntolerant, DietTag.highCholesterol},
      );
      final row = profile.toRow();

      expect(row['full_name'], 'Rim');
      expect(row['lactose_intolerant'], isTrue);
      expect(row['high_cholesterol'], isTrue);
      expect(row['vegan'], isFalse);
      // The removed conditions are never written.
      for (final old in ['pregnant', 'thyroid', 'athlete', 'weight_loss']) {
        expect(row.containsKey(old), isFalse);
      }
      // One column per diet/condition + full_name + language + allergies
      // + nut_allergy (always false, see the migration test).
      expect(row.length, DietTag.values.length + 4);
    });

    test('old "nut allergy" becomes the peanuts + tree nuts allergens', () {
      final profile = UserProfile.fromRow({
        'id': 'abc',
        'nut_allergy': true,
        'allergies': ['eggs'],
      }, email: 'rim@example.com');

      expect(profile.allergies, {
        Allergen.eggs,
        Allergen.peanuts,
        Allergen.nuts,
      });
      // Saving clears the old flag; the allergens keep the information.
      final row = profile.toRow();
      expect(row['nut_allergy'], isFalse);
      expect(row['allergies'], containsAll(['peanuts', 'nuts']));
    });

    test('old pregnant / thyroid / athlete columns are ignored', () {
      final profile = UserProfile.fromRow({
        'id': 'abc',
        'pregnant': true,
        'thyroid': true,
        'athlete': true,
        'diabetic': true,
      }, email: 'rim@example.com');

      expect(profile.tags, {DietTag.diabetic});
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
