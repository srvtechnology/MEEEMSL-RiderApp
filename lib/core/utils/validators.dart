import '../constants/app_constants.dart';
import 'formatters.dart';

class Validators {
  Validators._();

  static const String unsupportedCountryError =
      'Only Sierra Leone (+232) and India (+91) phone numbers are supported.';

  static String? validatePhone(String? value, {String? countryCode}) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    if (Formatters.extractExplicitUnsupportedCountryCode(value) != null) {
      return unsupportedCountryError;
    }
    if (countryCode != null &&
        countryCode.isNotEmpty &&
        !AppConstants.supportedCountryCodes.contains(countryCode)) {
      return unsupportedCountryError;
    }

    final effectiveCc = Formatters.inferCountryCode(
      value,
      fallback: countryCode ?? AppConstants.defaultCountryCode,
    );
    final nationalDigits = Formatters.extractNationalDigits(
      value,
      countryCode: effectiveCc,
    );

    if (effectiveCc == '+232') {
      if (nationalDigits.length < 7 || nationalDigits.length > 9) {
        return 'Please enter a valid Sierra Leone phone number (7–9 digits)';
      }
      return null;
    }

    if (effectiveCc == '+91') {
      if (nationalDigits.length != 10) {
        return 'Please enter a valid India phone number (10 digits)';
      }
      return null;
    }

    return unsupportedCountryError;
  }

  static String? validateOtp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter the 6-digit OTP';
    }
    if (value.trim().length != 6) {
      return 'OTP must be 6 digits';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters long.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain at least one uppercase letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain at least one number.';
    }
    if (!RegExp(r'[^a-zA-Z0-9]').hasMatch(value)) {
      return 'Password must contain at least one special character.';
    }
    return null;
  }

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    if (value.trim().toLowerCase().contains('test')) {
      return 'Name cannot contain restricted term "test"';
    }
    return null;
  }
}
