import 'document_utils.dart';

/// The Chinese Unified Social Credit Code (统一社会信用代码), 18 characters.
///
/// Source: GB 32100-2015, 法人和其他组织统一社会信用代码编码规则: 31 character
/// alphabet (digits plus A to Y excluding I, O, S, V and Z), positions 1 and
/// 2 the registration authority and institution category, positions 3 to 8
/// the six digit administrative division, positions 9 to 17 the subject
/// identifier and position 18 the check character computed modulo 31 with the
/// weights 1, 3, 9, 27, 19, 26, 16, 17, 20, 29, 25, 13, 8, 24, 10, 30, 28.
class FombokCnUnifiedSocialCreditCode {
  const FombokCnUnifiedSocialCreditCode._(this.value);

  /// Canonical value: 18 uppercase characters.
  final String value;

  /// Official source of the Chinese unified social credit code rule.
  static const String source =
      'GB 32100-2015, 法人和其他组织统一社会信用代码编码规则 (State '
      'Administration for Market Regulation)';

  static const String _alphabet = '0123456789ABCDEFGHJKLMNPQRTUWXY';
  static const List<int> _weights = [
    1,
    3,
    9,
    27,
    19,
    26,
    16,
    17,
    20,
    29,
    25,
    13,
    8,
    24,
    10,
    30,
    28,
  ];

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid Chinese unified social credit code.
  static FombokCnUnifiedSocialCreditCode? tryParse(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (!isValidNormalised(normalised)) {
      return null;
    }
    return FombokCnUnifiedSocialCreditCode._(normalised);
  }

  /// Whether [input] is a valid Chinese unified social credit code.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidNormalised(DocumentUtils.alnumUpper(input));

  /// Whether the already normalised [value] is a valid Chinese unified social credit code.
  static bool isValidNormalised(String value) {
    if (value.length != 18) {
      return false;
    }
    for (var i = 0; i < 18; i++) {
      if (!_alphabet.contains(value[i])) {
        return false;
      }
    }
    // Positions 3 to 8 are the administrative division, always digits.
    if (!RegExp(r'^\d{6}$').hasMatch(value.substring(2, 8))) {
      return false;
    }
    var sum = 0;
    for (var i = 0; i < 17; i++) {
      final charValue = _alphabet.indexOf(value[i]);
      sum += charValue * _weights[i];
    }
    var check = 31 - (sum % 31);
    if (check == 31) {
      check = 0;
    }
    return value[17] == _alphabet[check];
  }

  /// Formats a valid code as 18 uppercase characters, the standard form with
  /// no separators.
  static String format(String input) {
    return DocumentUtils.alnumUpper(input);
  }

  /// Formats the characters typed so far: uppercase alphanumeric, capped at
  /// 18 characters.
  static String mask(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    return normalised.length > 18 ? normalised.substring(0, 18) : normalised;
  }

  /// Whether [other] is a FombokCnUnifiedSocialCreditCode with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokCnUnifiedSocialCreditCode && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
