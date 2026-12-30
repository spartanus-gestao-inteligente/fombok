import 'document_utils.dart';

/// The French company identification number, SIREN.
///
/// Source: INSEE, SIREN definition: nine digits whose last digit is the Luhn
/// check digit (modulo 10, double every second digit from the right and
/// subtract 9 when the double exceeds 9).
class FombokSiren {
  const FombokSiren._(this.value);

  /// Canonical value: nine digits.
  final String value;

  /// Official source of the SIREN rule.
  static const String source =
      'INSEE (France), SIREN: nine digits with a Luhn check digit';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid SIREN.
  static FombokSiren? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokSiren._(digits);
  }

  /// Whether [input] is a valid SIREN.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  /// Whether the already normalised [digits] is a valid SIREN.
  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{9}$').hasMatch(digits)) {
      return false;
    }
    return luhnValid(digits);
  }

  /// Luhn check shared by SIREN and SIRET.
  /// Whether [digits] pass the Luhn check shared by SIREN and SIRET.
  static bool luhnValid(String digits) {
    if (digits.isEmpty || !RegExp(r'^\d+$').hasMatch(digits)) {
      return false;
    }
    var sum = 0;
    var double = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var value = int.parse(digits[i]);
      if (double) {
        value *= 2;
        if (value > 9) {
          value -= 9;
        }
      }
      sum += value;
      double = !double;
    }
    return sum % 10 == 0;
  }

  /// Formats a valid SIREN as `000 000 000`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (digits.length != 9) {
      return digits;
    }
    return DocumentUtils.applyMask(digits, '000 000 000');
  }

  /// Formats the digits typed so far with the SIREN mask.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    final clipped = digits.length > 9 ? digits.substring(0, 9) : digits;
    return DocumentUtils.applyMask(clipped, '000 000 000');
  }

  /// Whether [other] is a FombokSiren with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokSiren && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
