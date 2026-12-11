import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static const String currencySymbol = 'Nle';

  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    symbol: 'Nle ',
    decimalDigits: 2,
  );

  static String formatCurrency(double amount) {
    return _currencyFormatter.format(amount);
  }

  /// Safely formats currency amounts using integer-cent rounding to prevent
  /// floating-point artifacts (e.g. 449.996 -> "NLe 450", 450.5 -> "NLe 450.50").
  static String formatRevenueAmount(
    double value, {
    String currency = 'NLe',
    bool forceDecimals = false,
  }) {
    final safeVal = value.isNaN || value.isInfinite ? 0.0 : value;
    final roundedCents = (safeVal * 100).round();
    final isNegative = roundedCents < 0;
    final absCents = roundedCents.abs();
    final whole = absCents ~/ 100;
    final cents = absCents % 100;
    final wholeStr = NumberFormat('#,##0').format(whole);
    final sign = isNegative ? '-' : '';
    if (!forceDecimals && cents == 0) {
      return '$sign$currency $wholeStr';
    }
    return '$sign$currency $wholeStr.${cents.toString().padLeft(2, '0')}';
  }

  static String formatShortDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${formatShortDate(local)}, ${formatTime(local)}';
  }

  static String formatFullDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${DateFormat('MMM d, yyyy').format(local)} • ${formatTime(local)}';
  }

  static String formatDistance(double km) {
    if (km < 1.0) {
      return '${(km * 1000).toInt()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  static String formatDuration(int minutes) {
    if (minutes < 60) {
      return '$minutes mins';
    }
    final hours = minutes ~/ 60;
    final remainingMins = minutes % 60;
    if (remainingMins == 0) return '$hours hrs';
    return '${hours}h ${remainingMins}m';
  }

  static String formatTime(DateTime dateTime) {
    return DateFormat('hh:mm a').format(dateTime);
  }

  static String formatDate(DateTime dateTime) {
    return DateFormat('EEE, MMM d, yyyy').format(dateTime);
  }

  static String formatShortDate(DateTime dateTime) {
    return DateFormat('MMM d').format(dateTime);
  }

  /// Formats a [DateTime] as `YYYY-MM-DD` for `/delivery-stats`, `/revenue`, and `/orders` query params.
  static String formatApiDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateFormat('yyyy-MM-dd').format(local);
  }

  /// Returns an error message if [startDate] > [endDate], or `null` when valid.
  static String? validateDateRange(String? startDate, String? endDate) {
    final s = startDate?.trim();
    final e = endDate?.trim();
    if (s == null || s.isEmpty || e == null || e.isEmpty) return null;
    final parsedStart = DateTime.tryParse(s);
    final parsedEnd = DateTime.tryParse(e);
    if (parsedStart == null || parsedEnd == null) {
      return 'Invalid date format. Please use YYYY-MM-DD.';
    }
    if (parsedStart.isAfter(parsedEnd)) {
      return 'Invalid date range: startDate cannot be after endDate.';
    }
    return null;
  }

  /// Strips alphabetic characters and symbols from a local phone number, keeping digits only.
  /// Conforms to MEEEM Mobile API Security Guide Section A.2.
  static String sanitizeLocalPhone(String input) {
    return input.replaceAll(RegExp(r'\D'), '');
  }

  /// Strips alphabetic characters and symbols from a phone number while preserving
  /// a single leading '+' if present (e.g. "+232 79-494-127" -> "+23279494127").
  static String sanitizePhoneNumber(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    final hasLeadingPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return hasLeadingPlus ? '+$digits' : digits;
  }

  /// Normalizes a country code strictly to supported countries (`+232` or `+91`).
  static String normalizeSupportedCountryCode(String? code) {
    final cleaned = code?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (cleaned == '91') return '+91';
    return '+232';
  }

  /// Returns an explicit unsupported international prefix (e.g. `+1`, `+44`) if the
  /// user typed one, or `null` if the number uses `+232`, `+91`, or has no foreign prefix.
  static String? extractExplicitUnsupportedCountryCode(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('+')) {
      final sanitized = sanitizePhoneNumber(trimmed);
      if (sanitized.startsWith('+232') || sanitized.startsWith('+91')) {
        return null;
      }
      final match = RegExp(r'^(\+\d{1,4})').firstMatch(sanitized);
      return match?.group(1) ?? '+';
    }
    final digits = sanitizeLocalPhone(trimmed);
    if (digits.startsWith('00')) {
      if (digits.startsWith('00232') || digits.startsWith('0091')) {
        return null;
      }
      final match = RegExp(r'^00(\d{1,4})').firstMatch(digits);
      return match != null ? '+${match.group(1)}' : '+';
    }
    return null;
  }

  /// Smartly infers `+232` or `+91` from a phone input, falling back to [fallback].
  /// Matches backend rules:
  /// - `+91` / `0091` / 12-digit `91xxxxxxxxxx` -> `+91`
  /// - `+232` / `00232` / 10-12 digit `232...` -> `+232`
  /// - 10-digit India `[6-9]xxxxxxxxx` (even with leading `0`) -> `+91`
  /// - 10-digit India starting with `91` (e.g. `9163123456`) is NOT stripped as `+91`.
  static String inferCountryCode(String phone, {String fallback = '+232'}) {
    final normalizedFallback = normalizeSupportedCountryCode(fallback);
    final trimmed = phone.trim();
    if (trimmed.isEmpty) return normalizedFallback;

    final sanitized = sanitizePhoneNumber(trimmed);
    if (sanitized.startsWith('+91')) return '+91';
    if (sanitized.startsWith('+232')) return '+232';

    final digits = sanitizeLocalPhone(trimmed);
    if (digits.startsWith('0091') && digits.length >= 14) return '+91';
    if (digits.startsWith('00232') && digits.length >= 12) return '+232';
    if (digits.startsWith('91') && digits.length == 12) return '+91';
    if (digits.startsWith('232') && digits.length >= 10 && digits.length <= 12) {
      return '+232';
    }

    final noLeadingZero = digits.replaceFirst(RegExp(r'^0+'), '');
    if (noLeadingZero.length == 10 && RegExp(r'^[6-9]\d{9}$').hasMatch(noLeadingZero)) {
      return '+91';
    }

    return normalizedFallback;
  }

  /// Extracts national digits (without country code or leading trunk `0`) when possible.
  static String extractNationalDigits(String phone, {String countryCode = '+232'}) {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) return '';

    var digits = sanitizeLocalPhone(trimmed);
    if (trimmed.startsWith('+')) {
      final sanitized = sanitizePhoneNumber(trimmed);
      if (sanitized.startsWith('+232')) {
        digits = digits.substring(3);
      } else if (sanitized.startsWith('+91')) {
        digits = digits.substring(2);
      }
    } else {
      if (digits.startsWith('00232') && digits.length >= 12) {
        digits = digits.substring(5);
      } else if (digits.startsWith('0091') && digits.length >= 14) {
        digits = digits.substring(4);
      } else if (digits.startsWith('232') && digits.length >= 10 && digits.length <= 12) {
        digits = digits.substring(3);
      } else if (digits.startsWith('91') && digits.length == 12) {
        digits = digits.substring(2);
      }
    }

    return digits.replaceFirst(RegExp(r'^0+'), '');
  }

  /// Formats a phone number into clean E.164 format (e.g. "+23279494127" or "+918420863609").
  /// Handles leading trunk zeros (`076886661`), `00`-prefixed international numbers
  /// (`00232...`, `0091...`), embedded country codes (`+232076886661`), and 10-digit
  /// India numbers starting with `[6-9]` (including `91xxxxxxxx` without stripping `91`).
  static String toE164Phone(String phone, {String countryCode = '+232'}) {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) return '';

    if (extractExplicitUnsupportedCountryCode(trimmed) != null) {
      return sanitizePhoneNumber(trimmed);
    }

    final effectiveCc = inferCountryCode(trimmed, fallback: countryCode);
    final nationalDigits = extractNationalDigits(trimmed, countryCode: effectiveCc);
    if (nationalDigits.isEmpty) return '';
    return '$effectiveCc$nationalDigits';
  }
}
