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

  static const String source =
      'Ministerio del Interior (Spain), Orden INT/2058/2007, DNI control '
      'letter (modulo 23)';

  static const String _letters = 'TRWAGMYFPDXBNJZSQVHLCKE';

  static FombokDni? tryParse(String input) {
    final normalised = DocumentUtils.alnumUpper(input);
    if (!isValidNormalised(normalised)) {
      return null;
    }
    return FombokDni._(normalised);
  }

  static bool isValid(String input) =>
      isValidNormalised(DocumentUtils.alnumUpper(input));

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

  @override
  bool operator ==(Object other) =>
      other is FombokDni && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;

  String get formatted => format(value);
}
