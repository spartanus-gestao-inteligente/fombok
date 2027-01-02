import 'document_utils.dart';

/// The Brazilian company registry number, CNPJ, including the alphanumeric
/// format that took effect in 2026.
///
/// Source: Receita Federal do Brasil, Instrucao Normativa RFB 2.229/2024 and
/// the CNPJ alfanumerico perguntas e respostas (July 2026): positions 1 to 12
/// accept digits and uppercase letters A to Z, positions 13 and 14 are the
/// numeric check digits, each character is valued by its ASCII code minus 48
/// (so digits keep their value and A is 17, Z is 42), and the modulo 11
/// weights are the same as the numeric CNPJ.
class FombokCnpj {
  const FombokCnpj._(this.value);

  /// Canonical value: 12 alphanumeric characters plus 2 numeric check digits.
  final String value;

  /// Official source of the CNPJ rule.
  static const String source =
      'Receita Federal do Brasil, Instrucao Normativa RFB 2.229/2024 and the '
      'CNPJ alfanumerico perguntas e respostas';

  static const String _maskTemplate = 'AA.AAA.AAA/AAAA-00';
  static const List<int> _firstWeights = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
  static const List<int> _secondWeights = [
    6,
    5,
    4,
    3,
    2,
    9,
    8,
    7,
    6,
    5,
    4,
    3,
    2,
  ];

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid CNPJ.
  static FombokCnpj? tryParse(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (!isValidNormalised(normalised)) {
      return null;
    }
    return FombokCnpj._(normalised);
  }

  /// Whether [input] is a valid CNPJ.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidNormalised(DocumentUtils.alnumUpper(input));

  /// Whether the already normalised [value] is a valid CNPJ.
  static bool isValidNormalised(String value) {
    if (value.length != 14 || !RegExp(r'^[0-9A-Z]{12}\d{2}$').hasMatch(value)) {
      return false;
    }
    if (DocumentUtils.allSameCharacter(value)) {
      return false;
    }
    final first = _checkDigit(value.substring(0, 12), _firstWeights);
    if (value[12] != first.toString()) {
      return false;
    }
    final second = _checkDigit(
      '${value.substring(0, 12)}$first',
      _secondWeights,
    );
    return value[13] == second.toString();
  }

  static int _checkDigit(String base, List<int> weights) {
    var sum = 0;
    for (var i = 0; i < base.length; i++) {
      sum += (base.codeUnitAt(i) - 48) * weights[i];
    }
    final remainder = sum % 11;
    return remainder < 2 ? 0 : 11 - remainder;
  }

  /// Formats a valid CNPJ as `AA.AAA.AAA/AAAA-00`.
  static String format(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (normalised.length != 14) {
      return normalised;
    }
    return DocumentUtils.applyMask(normalised, _maskTemplate);
  }

  /// Formats the characters typed so far with the CNPJ mask; the last two
  /// positions only accept digits.
  static String mask(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    final clipped = normalised.length > 14
        ? normalised.substring(0, 14)
        : normalised;
    // Positions 13 and 14 are numeric in the alphanumeric format.
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      final char = clipped[i];
      if (i >= 12 && !RegExp(r'\d').hasMatch(char)) {
        continue;
      }
      buffer.write(char);
    }
    return DocumentUtils.applyMask(buffer.toString(), _maskTemplate);
  }

  /// Whether [other] is a FombokCnpj with the same canonical value.
  @override
  bool operator ==(Object other) => other is FombokCnpj && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
