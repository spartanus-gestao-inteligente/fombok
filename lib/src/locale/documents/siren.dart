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

  static const String source =
      'INSEE (France), SIREN: nine digits with a Luhn check digit';

  static FombokSiren? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokSiren._(digits);
  }

  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{9}$').hasMatch(digits)) {
      return false;
    }
    return luhnValid(digits);
  }

  /// Luhn check shared by SIREN and SIRET.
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

  @override
  bool operator ==(Object other) =>
      other is FombokSiren && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;

  String get formatted => format(value);
}
