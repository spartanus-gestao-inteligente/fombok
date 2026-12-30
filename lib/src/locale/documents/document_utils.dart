/// Shared helpers of the document validators (decision 0030).
///
/// Internal to the package, never exported from the public entrypoint.
class DocumentUtils {
  const DocumentUtils._();

  static String digitsOnly(String input) =>
      input.replaceAll(RegExp(r'\D'), '');

  static String alnumUpper(String input) =>
      input.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');

  static bool allSameCharacter(String value) {
    if (value.isEmpty) {
      return false;
    }
    final first = value[0];
    for (var i = 1; i < value.length; i++) {
      if (value[i] != first) {
        return false;
      }
    }
    return true;
  }

  /// Applies a progressive mask to [digits], where [literals] has the literal
  /// characters at the fixed positions between groups. For example the CPF
  /// mask `000.000.000-00` is expressed as the literals map of positions.
  static String applyMask(String digits, String template) {
    final buffer = StringBuffer();
    var index = 0;
    for (var i = 0; i < template.length && index < digits.length; i++) {
      final char = template[i];
      if (char == '0' || char == 'A') {
        buffer.write(digits[index]);
        index++;
      } else {
        // A literal is written only when another digit follows it.
        if (index < digits.length) {
          buffer.write(char);
        }
      }
    }
    return buffer.toString();
  }
}
