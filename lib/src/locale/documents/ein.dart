import 'document_utils.dart';

/// The United States Employer Identification Number, EIN.
///
/// Source: Internal Revenue Service (IRS), valid EIN prefixes (IRM 21.7.13
/// and Publication 1635). Two prefix digits plus seven digits, with the
/// prefix checked against the 83 prefixes the IRS publishes. The list has no
/// checksum, so the structure does not prove that the number exists.
class FombokEin {
  const FombokEin._(this.value);

  /// Canonical value: nine digits.
  final String value;

  /// Official source of the EIN rule.
  static const String source =
      'Internal Revenue Service (IRS), valid EIN prefixes (IRM 21.7.13 and '
      'Publication 1635)';

  /// The two digit prefixes the IRS does not assign: 00, 07, 08, 09, 17, 18,
  /// 19, 28, 29, 49, 69, 70, 78, 79, 89, 96 and 97.
  static const Set<int> _invalidPrefixes = {
    0,
    7,
    8,
    9,
    17,
    18,
    19,
    28,
    29,
    49,
    69,
    70,
    78,
    79,
    89,
    96,
    97,
  };

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid EIN.
  static FombokEin? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokEin._(digits);
  }

  /// Whether [input] is a valid EIN.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  /// Whether the already normalised [digits] is a valid EIN.
  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{9}$').hasMatch(digits)) {
      return false;
    }
    final prefix = int.parse(digits.substring(0, 2));
    return !_invalidPrefixes.contains(prefix);
  }

  /// Formats a valid EIN as `00-0000000`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (digits.length != 9) {
      return digits;
    }
    return DocumentUtils.applyMask(digits, '00-0000000');
  }

  /// Formats the digits typed so far with the EIN mask.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    final clipped = digits.length > 9 ? digits.substring(0, 9) : digits;
    return DocumentUtils.applyMask(clipped, '00-0000000');
  }

  /// Whether [other] is a FombokEin with the same canonical value.
  @override
  bool operator ==(Object other) => other is FombokEin && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
