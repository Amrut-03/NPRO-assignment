import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty input', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email(null), 'Email is required');
    });

    test('rejects malformed addresses', () {
      for (final value in ['abc', 'abc@', 'abc@mail', '@mail.com']) {
        expect(Validators.email(value), isNotNull, reason: value);
      }
    });

    test('accepts valid addresses and trims spaces', () {
      expect(Validators.email('shop.owner+1@npro.in'), isNull);
      expect(Validators.email('  user@mail.com  '), isNull);
    });
  });

  group('Validators.password', () {
    test('requires at least 6 characters', () {
      expect(Validators.password(''), 'Password is required');
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('strong password needs a letter and a digit', () {
      expect(Validators.strongPassword('abcdefg'), isNotNull);
      expect(Validators.strongPassword('1234567'), isNotNull);
      expect(Validators.strongPassword('abc123'), isNull);
    });

    test('confirm password must match original', () {
      final validator = Validators.confirmPassword(() => 'abc123');
      expect(validator(''), isNotNull);
      expect(validator('abc124'), 'Passwords do not match');
      expect(validator('abc123'), isNull);
    });
  });

  group('Validators.name', () {
    test('validates length', () {
      expect(Validators.name(''), 'Name is required');
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('Amrut'), isNull);
      expect(Validators.name('a' * 51), isNotNull);
    });

    test('uses custom field name', () {
      expect(
        Validators.name('', field: 'Customer name'),
        'Customer name is required',
      );
    });
  });
}
