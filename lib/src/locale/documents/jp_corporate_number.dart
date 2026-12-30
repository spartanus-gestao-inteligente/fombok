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

  /// Official source of the Japanese corporate number rule.
  static const String source =
      'National Tax Agency of Japan (NTA), Corporate Number Publication Site, '
      'check digit rule (weighted modulo 9)';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid Japanese corporate number.
  static FombokJpCorporateNumber? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokJpCorporateNumber._(digits);
  }

  /// Whether [input] is a valid Japanese corporate number.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  /// Whether the already normalised [digits] is a valid Japanese corporate number.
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
  /// Formats a valid Japanese corporate number in the canonical display form.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    return digits;
  }

  /// Formats the digits typed so far, capped at thirteen digits.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    return digits.length > 13 ? digits.substring(0, 13) : digits;
  }

  /// Whether [other] is a FombokJpCorporateNumber with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokJpCorporateNumber && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
