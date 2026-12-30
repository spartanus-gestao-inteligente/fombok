import 'document_utils.dart';

/// The Brazilian individual taxpayer registry number, CPF.
///
/// Source: Receita Federal do Brasil, CPF check digits by modulo 11 over the
/// first nine digits (two check digits), rejecting a repeated sequence.
class FombokCpf {
  const FombokCpf._(this.value);

  /// Canonical value: 11 digits.
  final String value;

  static const String source =
      'Receita Federal do Brasil, CPF (modulo 11 check digits)';

  static const String _maskTemplate = '000.000.000-00';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the CPF is invalid.
  static FombokCpf? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokCpf._(digits);
  }

  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  static bool isValidDigits(String digits) {
    if (digits.length != 11 || DocumentUtils.allSameCharacter(digits)) {
      return false;
    }
    if (!RegExp(r'^\d{11}$').hasMatch(digits)) {
      return false;
    }
    return _checkDigit(digits.substring(0, 9)) == digits[9] &&
        _checkDigit(digits.substring(0, 10)) == digits[10];
  }

  static String _checkDigit(String base) {
    var sum = 0;
    var weight = base.length + 1;
    for (var i = 0; i < base.length; i++) {
      sum += int.parse(base[i]) * weight;
      weight--;
    }
    final result = (sum * 10) % 11;
    return result == 10 ? '0' : result.toString();
  }

  /// Formats a valid CPF as `000.000.000-00`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (digits.length != 11) {
      return digits;
    }
    return DocumentUtils.applyMask(digits, _maskTemplate);
  }

  /// Formats the digits typed so far with the CPF mask.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    final clipped = digits.length > 11 ? digits.substring(0, 11) : digits;
    return DocumentUtils.applyMask(clipped, _maskTemplate);
  }

  @override
  bool operator ==(Object other) =>
      other is FombokCpf && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;

  String get formatted => format(value);
}
