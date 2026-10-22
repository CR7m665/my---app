import 'package:flutter_test/flutter_test.dart';
import 'package:khidmati/core/utils/phone_number.dart';

void main() {
  group('normalizeIraqiPhoneNumber', () {
    test('normalizes a local mobile number', () {
      expect(normalizeIraqiPhoneNumber('07 123456789'), '+9647123456789');
    });

    test('accepts a number with the international prefix', () {
      expect(normalizeIraqiPhoneNumber('+964 7 123 456 789'), '+9647123456789');
      expect(normalizeIraqiPhoneNumber('009647123456789'), '+9647123456789');
    });

    test('rejects numbers that are not Iraqi mobile numbers', () {
      expect(normalizeIraqiPhoneNumber('12345'), isNull);
      expect(normalizeIraqiPhoneNumber('0781234567'), isNull);
    });
  });
}
