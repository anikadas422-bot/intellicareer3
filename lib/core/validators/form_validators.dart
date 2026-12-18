import 'package:flutter/foundation.dart';

/// Represents the live evaluation state of IntelliCareer password rules.
@immutable
class PasswordValidationState {
  const PasswordValidationState({
    required this.startsWithUppercase,
    required this.hasMinLength,
    required this.hasNumber,
    required this.hasSpecialChar,
  });

  factory PasswordValidationState.empty() => const PasswordValidationState(
        startsWithUppercase: false,
        hasMinLength: false,
        hasNumber: false,
        hasSpecialChar: false,
      );

  final bool startsWithUppercase;
  final bool hasMinLength;
  final bool hasNumber;
  final bool hasSpecialChar;

  bool get isValid =>
      startsWithUppercase && hasMinLength && hasNumber && hasSpecialChar;
}

/// Shared form validation helpers used across login and all five registration forms.
class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _startsWithUpperRegex = RegExp(r'^[A-Z]');
  static final RegExp _numberRegex = RegExp(r'[0-9]');
  static final RegExp _specialCharRegex = RegExp(
    r'''[!@#$%^&*(),.?":{}|<>_\-\[\]\\\/~`+=;']''',
  );
  static final RegExp _tenDigitsRegex = RegExp(r'^[0-9]{10}$');

  static PasswordValidationState evaluatePassword(String value) {
    if (value.isEmpty) {
      return PasswordValidationState.empty();
    }
    return PasswordValidationState(
      startsWithUppercase: _startsWithUpperRegex.hasMatch(value),
      hasMinLength: value.length >= 8,
      hasNumber: _numberRegex.hasMatch(value),
      hasSpecialChar: _specialCharRegex.hasMatch(value),
    );
  }

  static String? validateRequired(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required.';
    }
    return null;
  }

  static String? validateFullName(String? value, {String label = 'Full Name'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    if (value.trim().length < 2) {
      return '$label must be at least 2 characters.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email Address is required.';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address (e.g., student@gmail.com).';
    }
    return null;
  }

  static String? validateLoginIdentifier(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email or username is required.';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid registered email address (e.g., student@gmail.com).';
    }
    return null;
  }

  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    final state = evaluatePassword(value);
    if (!state.startsWithUppercase) {
      return 'Password must start with an uppercase letter.';
    }
    if (!state.hasMinLength) {
      return 'Password must contain at least 8 characters.';
    }
    if (!state.hasNumber) {
      return 'Password must contain at least one number.';
    }
    if (!state.hasSpecialChar) {
      return 'Password must contain at least one special character.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? validateIndianPhoneDigits(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone Number is required.';
    }
    final trimmed = value.trim();
    if (!_tenDigitsRegex.hasMatch(trimmed)) {
      return 'Enter exactly 10 numeric digits (excluding +91).';
    }
    return null;
  }

  static String formatIndianPhone(String tenDigits) {
    return '+91${tenDigits.trim()}';
  }

  static String? validateCgpa(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Current CGPA is required.';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null) {
      return 'Enter a valid numeric CGPA between 0 and 10.';
    }
    if (parsed < 0) {
      return 'CGPA cannot be negative.';
    }
    if (parsed > 10) {
      return 'CGPA cannot be greater than 10.';
    }
    return null;
  }

  static String? validateDateOfBirth(DateTime? dob) {
    if (dob == null) {
      return 'Date of Birth is required.';
    }
    final now = DateTime.now();
    if (dob.isAfter(now)) {
      return 'Date of Birth cannot be in the future.';
    }
    return null;
  }
}
