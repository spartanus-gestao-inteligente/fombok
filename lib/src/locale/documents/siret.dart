import 'document_utils.dart';
import 'siren.dart';

/// The French establishment identification number, SIRET.
///
/// Source: INSEE, SIRET definition: the nine digit SIREN followed by the five
/// digit establishment number, fourteen digits with a Luhn check digit.
class Siret {
  const Siret._(this.value);

  /// Canonical value: fourteen digits.
  final String value;

  static const String source =
      'INSEE (France), SIRET: SIREN plus five digit establishment number, '
      'Luhn check digit';

  static Siret? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return Siret._(digits);
  }

  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{14}$').hasMatch(digits)) {
      return false;
    }
    return Siren.luhnValid(digits);
  }

  /// Formats a valid SIRET as `000 000 000 00000`.
  static String format(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (digits.length != 14) {
      return digits;
    }
    return DocumentUtils.applyMask(digits, '000 000 000 00000');
  }

  /// Formats the digits typed so far with the SIRET mask.
  static String mask(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    final clipped = digits.length > 14 ? digits.substring(0, 14) : digits;
    return DocumentUtils.applyMask(clipped, '000 000 000 00000');
  }

  String get formatted => format(value);
}
