import 'document_utils.dart';

/// The Spanish National Identity Document, DNI.
///
/// Source: Ministerio del Interior (Spain), Orden INT/2058/2007: eight digits
/// followed by the control letter computed as the number modulo 23 over the
/// sequence TRWAGMYFPDXBNJZSQVHLCKE.
class FombokDni {
  const FombokDni._(this.value);

  /// Canonical value: eight digits plus the uppercase control letter.
  final String value;

  /// Official source of the DNI rule.
  static const String source =
      'Ministerio del Interior (Spain), Orden INT/2058/2007, DNI control '
      'letter (modulo 23)';

  static const String _letters = 'TRWAGMYFPDXBNJZSQVHLCKE';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid DNI.
  static FombokDni? tryParse(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (!isValidNormalised(normalised)) {
      return null;
    }
    return FombokDni._(normalised);
  }

  /// Whether [input] is a valid DNI.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidNormalised(DocumentUtils.alnumUpper(input));

  /// Whether the already normalised [value] is a valid DNI.
  static bool isValidNormalised(String value) {
    if (!RegExp(r'^\d{8}[A-Z]$').hasMatch(value)) {
      return false;
    }
    final number = int.parse(value.substring(0, 8));
    return _letters[number % 23] == value[8];
  }

  /// Formats a valid DNI as `00000000-L`.
  static String format(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (normalised.length != 9) {
      return normalised;
    }
    return '${normalised.substring(0, 8)}-${normalised[8]}';
  }

  /// Formats the characters typed so far: eight digits and then a letter.
  static String mask(String input) {
    final cleaned = DocumentUtils.alnumUpper(input);
    var digits = '';
    String? letter;
    for (final char in cleaned.split('')) {
      if (RegExp(r'\d').hasMatch(char)) {
        if (digits.length < 8) {
          digits += char;
        }
      } else if (digits.length == 8 && letter == null) {
        letter = char;
      }
    }
    if (digits.length == 8 && letter != null) {
      return '$digits-$letter';
    }
    return digits;
  }

  /// Whether [other] is a FombokDni with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokDni && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
