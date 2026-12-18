import 'package:flutter_test/flutter_test.dart';
import 'package:intellicareer/core/constants/app_constants.dart';
import 'package:intellicareer/core/validators/form_validators.dart';

void main() {
  group('FormValidators.validateEmail', () {
    test('accepts valid email addresses', () {
      expect(FormValidators.validateEmail('student@gmail.com'), isNull);
      expect(FormValidators.validateEmail('user@example.com'), isNull);
    });

    test('rejects invalid email addresses', () {
      expect(FormValidators.validateEmail(''), isNotNull);
      expect(FormValidators.validateEmail('studentgmail.com'), isNotNull);
      expect(FormValidators.validateEmail('student@'), isNotNull);
      expect(FormValidators.validateEmail('@gmail.com'), isNotNull);
      expect(FormValidators.validateEmail('student@gmail'), isNotNull);
    });
  });

  group('FormValidators.evaluatePassword & validatePassword', () {
    test('starts incomplete for empty input', () {
      final state = FormValidators.evaluatePassword('');
      expect(state.startsWithUppercase, isFalse);
      expect(state.hasMinLength, isFalse);
      expect(state.hasNumber, isFalse);
      expect(state.hasSpecialChar, isFalse);
      expect(state.isValid, isFalse);
    });

    test('tracks each rule independently', () {
      final missingUpper = FormValidators.evaluatePassword('pass@123');
      expect(missingUpper.startsWithUppercase, isFalse);
      expect(missingUpper.hasMinLength, isTrue);
      expect(missingUpper.hasNumber, isTrue);
      expect(missingUpper.hasSpecialChar, isTrue);
      expect(missingUpper.isValid, isFalse);

      final valid = FormValidators.evaluatePassword('Pass@123');
      expect(valid.startsWithUppercase, isTrue);
      expect(valid.hasMinLength, isTrue);
      expect(valid.hasNumber, isTrue);
      expect(valid.hasSpecialChar, isTrue);
      expect(valid.isValid, isTrue);
      expect(FormValidators.validatePassword('Pass@123'), isNull);
    });

    test('rejects passwords missing length, digit, or special character', () {
      expect(FormValidators.validatePassword('Pass@1'), isNotNull);
      expect(FormValidators.validatePassword('Password@'), isNotNull);
      expect(FormValidators.validatePassword('Password1'), isNotNull);
      expect(FormValidators.validatePassword('password@1'), isNotNull);
    });
  });

  group('FormValidators.validateIndianPhoneDigits', () {
    test('accepts exactly 10 digits and formats +91 prefix', () {
      expect(FormValidators.validateIndianPhoneDigits('9876543210'), isNull);
      expect(
        FormValidators.formatIndianPhone('9876543210'),
        equals('+919876543210'),
      );
    });

    test('rejects fewer, more, or non-numeric characters', () {
      expect(FormValidators.validateIndianPhoneDigits(''), isNotNull);
      expect(FormValidators.validateIndianPhoneDigits('987654321'), isNotNull);
      expect(FormValidators.validateIndianPhoneDigits('98765432101'), isNotNull);
      expect(FormValidators.validateIndianPhoneDigits('98765abc10'), isNotNull);
    });
  });

  group('FormValidators.validateCgpa', () {
    test('accepts values between 0 and 10 inclusive', () {
      expect(FormValidators.validateCgpa('0'), isNull);
      expect(FormValidators.validateCgpa('8.75'), isNull);
      expect(FormValidators.validateCgpa('10'), isNull);
    });

    test('rejects negative, >10, and non-numeric values', () {
      expect(FormValidators.validateCgpa('-0.5'), isNotNull);
      expect(FormValidators.validateCgpa('10.01'), isNotNull);
      expect(FormValidators.validateCgpa('abc'), isNotNull);
      expect(FormValidators.validateCgpa(''), isNotNull);
    });
  });

  group('Academic constants', () {
    test('contains exact 6 departments, 8 semesters, and 4-year batches', () {
      expect(
        AppConstants.departments,
        equals([
          'Information Technology',
          'Computer Science',
          'Electrical and Electronics',
          'Electrical and Communication',
          'Mechanical',
          'Robotics & Artificial Intelligence',
        ]),
      );
      expect(AppConstants.semesters, equals([1, 2, 3, 4, 5, 6, 7, 8]));
      expect(
        AppConstants.defaultBatchYearRanges.take(5).toList(),
        equals([
          '2022–2026',
          '2023–2027',
          '2024–2028',
          '2025–2029',
          '2026–2030',
        ]),
      );
    });
  });
}
