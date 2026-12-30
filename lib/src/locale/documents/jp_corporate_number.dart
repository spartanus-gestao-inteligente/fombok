import 'document_utils.dart';

/// The Japanese corporate number (法人番号, houjin bangou), 13 digits.
///
/// Source: National Tax Agency of Japan (NTA), Corporate Number Publication
/// Site: the first digit is a check digit computed over the twelve digits
/// that follow, weighted 1 and 2 alternately from the rightmost digit, with
/// check digit = 9 minus the sum modulo 9 (a remainder of 0 gives 9, so a
/// corporate number never starts with 0).
class FombokJpCorporateNumber {
  const FombokJpCorporateNumber._(this.value);

  /// Canonical value: thirteen digits.
  final String value;

  static const String source =
      'National Tax Agency of Japan (NTA), Corporate Number Publication Site, '
      'check digit rule (weighted modulo 9)';

  static FombokJpCorporateNumber? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokJpCorporateNumber._(digits);
  }

  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{13}$').hasMatch(digits)) {
      return false;
    }
    final base = digits.substring(1);
    var sum = 0;
    for (var i = 0; i < base.length; i++) {
      // Position 1 is the rightmost digit, weight 1 for odd, 2 for even.
      final position = base.length - i;
      final weight = position.isOdd ? 1 : 2;
      sum += int.parse(base[i]) * weight;
    }
    final remainder = sum % 9;
    final check = 9 - remainder;
    return digits[0] == check.toString();
  }

  /// Formats a corporate number as thirteen digits. The National Tax Agency
  /// publishes it without separators; the invoice form prefixes `T`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    return digits;
  }

  /// Formats the digits typed so far, capped at thirteen digits.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    return digits.length > 13 ? digits.substring(0, 13) : digits;
  }

  @override
  bool operator ==(Object other) =>
      other is FombokJpCorporateNumber && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;

  String get formatted => format(value);
}
