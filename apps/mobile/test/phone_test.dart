import 'package:edu_guardian/state/phone.dart';
import 'package:edu_guardian/state/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Saudi mobile in any common form', () {
    for (final input in [
      '0551234567',
      '551234567',
      '+966551234567',
      '00966551234567',
      '966 55 123 4567',
      '٠٥٥١٢٣٤٥٦٧',
      '۰۵۵۱۲۳۴۵۶۷',
    ]) {
      expect(normalizeSaudiMobile(input), '+966551234567', reason: input);
    }
  });

  test('rejects what is not a Saudi mobile', () {
    for (final input in ['', '0123456789', '05512345', '+201001234567', 'abc']) {
      expect(normalizeSaudiMobile(input), isNull, reason: input);
    }
  });

  test('mask keeps the first digit and the last four', () {
    expect(maskPhone('+966551234412'), '+966 5• ••• 4412');
  });

  test('server address', () {
    expect(Settings.normalizeServer('http://192.168.1.10:8080/'), 'http://192.168.1.10:8080');
    expect(Settings.normalizeServer(' https://demo.example '), 'https://demo.example');
    expect(Settings.normalizeServer('192.168.1.10'), isNull);
    expect(Settings.normalizeServer('ftp://x'), isNull);
  });
}
