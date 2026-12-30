import 'document_utils.dart';

/// The Spanish Foreigner Identity Number, NIE.
///
/// Source: Ministerio del Interior (Spain), Orden INT/2058/2007: the prefix
/// X, Y or Z is replaced by 0, 1 or 2, the resulting number is taken modulo
/// 23 over TRWAGMYFPDXBNJZSQVHLCKE to produce the control letter.
class FombokNie {
  const FombokNie._(this.value);

  /// Canonical value: prefix plus seven digits plus the control letter.
  final String value;

  /// Official source of the NIE rule.
  static const String source =
      'Ministerio del Interior (Spain), Orden INT/2058/2007, NIE control '
      'letter (modulo 23)';

  static const String _letters = 'TRWAGMYFPDXBNJZSQVHLCKE';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid NIE.
  static FombokNie? tryParse(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (!isValidNormalised(normalised)) {
      return null;
    }
    return FombokNie._(normalised);
  }

  /// Whether [input] is a valid NIE.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidNormalised(DocumentUtils.alnumUpper(input));

  /// Whether the already normalised [value] is a valid NIE.
  static bool isValidNormalised(String value) {
    if (!RegExp(r'^[XYZ]\d{7}[A-Z]$').hasMatch(value)) {
      return false;
    }
    final prefix = switch (value[0]) {
      'X' => '0',
      'Y' => '1',
      _ => '2',
    };
    final number = int.parse('$prefix${value.substring(1, 8)}');
    return _letters[number % 23] == value[8];
  }

  /// Formats a valid NIE as `X0000000-L`.
  static String format(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (normalised.length != 9) {
      return normalised;
    }
    return '${normalised.substring(0, 8)}-${normalised[8]}';
  }

  /// Formats the characters typed so far: one prefix letter, seven digits
  /// and one control letter.
  static String mask(String input) {
    final cleaned = DocumentUtils.alnumUpper(input);
    if (cleaned.isEmpty) {
      return '';
    }
    var index = 0;
    var prefix = '';
    if ('XYZ'.contains(cleaned[0])) {
      prefix = cleaned[0];
      index = 1;
    }
    var digits = '';
    String? letter;
    for (; index < cleaned.length; index++) {
      final char = cleaned[index];
      if (RegExp(r'\d').hasMatch(char)) {
        if (digits.length < 7) {
          digits += char;
        }
      } else if (digits.length == 7 && letter == null) {
        letter = char;
      }
    }
    if (digits.length == 7 && letter != null) {
      return '$prefix$digits-$letter';
    }
    return '$prefix$digits';
  }

  /// Whether [other] is a FombokNie with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokNie && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
