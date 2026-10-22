import 'package:flutter_test/flutter_test.dart';
import 'package:khidmati/core/utils/google_auth.dart';

void main() {
  group('googleRedirectUrl', () {
    test('uses the configured callback scheme and host', () {
      final redirect = Uri.parse(googleRedirectUrl());

      expect(redirect.scheme, 'io.supabase.khidmati');
      expect(redirect.host, 'login-callback');
    });

    test('preserves selected registration details in the callback', () {
      final redirect = Uri.parse(
        googleRedirectUrl(
          accountType: 'عامل خدمات منزلية',
          category: 'تنصيب إنترنت منزلي',
          businessName: 'متجر خدماتي',
        ),
      );

      expect(redirect.queryParameters, {
        'account_type': 'عامل خدمات منزلية',
        'category': 'تنصيب إنترنت منزلي',
        'business_name': 'متجر خدماتي',
      });
    });
  });
}