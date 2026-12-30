import 'document_utils.dart';

/// The United States Social Security Number, SSN.
///
/// An SSN has no check digit, so this validator checks structure only and
/// never proves that the number was issued. It follows the Social Security
/// Administration rules: nine digits, area number not 000, not 666 and not
/// 900 to 999, group number not 00, serial number not 0000, plus the samples
/// and reserved numbers that circulate in the SSA and state documentation.
///
/// Collecting an SSN carries privacy obligations: see the privacy note in the
/// README of decision 0030.
class FombokSsn {
  const FombokSsn._(this.value);

  /// Canonical value: nine digits.
  final String value;

  /// Official source of the SSN rule.
  static const String source =
      'Social Security Administration (SSA), Social Security Number '
      'randomization and invalid SSN exclusions';

  /// Numbers that pass the structural rule but are documented as invalid or
  /// reserved for examples: 078-05-1120 (the wallet sample), 123-45-6789,
  /// 111-11-1111, 333-33-3333, 219-09-9999 and the 987-65-432x range.
  static const Set<String> _documentedInvalid = {
    '078051120',
    '123456789',
    '111111111',
    '333333333',
    '219099999',
    '987654320',
    '987654321',
    '987654322',
    '987654323',
    '987654324',
    '987654325',
    '987654326',
    '987654327',
    '987654328',
    '987654329',
  };

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid SSN.
  static FombokSsn? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokSsn._(digits);
  }

  /// Whether [input] is a valid SSN.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  /// Whether the already normalised [digits] is a valid SSN.
  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{9}$').hasMatch(digits)) {
      return false;
    }
    final area = int.parse(digits.substring(0, 3));
    final group = digits.substring(3, 5);
    final serial = digits.substring(5);
    if (area == 0 || area == 666 || area >= 900) {
      return false;
    }
    if (group == '00' || serial == '0000') {
      return false;
    }
    if (_documentedInvalid.contains(digits)) {
      return false;
    }
    return true;
  }

  /// Formats a valid SSN as `000-00-0000`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (digits.length != 9) {
      return digits;
    }
    return DocumentUtils.applyMask(digits, '000-00-0000');
  }

  /// Formats the digits typed so far with the SSN mask.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    final clipped = digits.length > 9 ? digits.substring(0, 9) : digits;
    return DocumentUtils.applyMask(clipped, '000-00-0000');
  }

  /// Whether [other] is a FombokSsn with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokSsn && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
