import 'document_utils.dart';
import 'siren.dart';

/// The French establishment identification number, SIRET.
///
/// Source: INSEE, SIRET definition: the nine digit SIREN followed by the five
/// digit establishment number, fourteen digits with a Luhn check digit. The
/// SIRENE rules exempt the establishments of La Poste (SIREN 356 000 000)
/// from the Luhn check.
class FombokSiret {
  const FombokSiret._(this.value);

  /// Canonical value: fourteen digits.
  final String value;

  /// Official source of the SIRET rule.
  static const String source =
      'INSEE (France), SIRET: SIREN plus five digit establishment number, '
      'Luhn check digit, La Poste establishments (SIREN 356 000 000) exempt '
      'from Luhn under the SIRENE rules';

  /// Parses [input] accepting the formatted or the raw form, or returns null
  /// when the value is not a valid SIRET.
  static FombokSiret? tryParse(String input) {
    final digits = DocumentUtils.digitsOnly(input);
    if (!isValidDigits(digits)) {
      return null;
    }
    return FombokSiret._(digits);
  }

  /// Whether [input] is a valid SIRET.
  ///
  /// The text is normalised before the check, so formatted and raw forms are
  /// both accepted.
  static bool isValid(String input) =>
      isValidDigits(DocumentUtils.digitsOnly(input));

  /// SIREN of La Poste, whose establishments the SIRENE rules exempt from
  /// the Luhn check.
  static const String _laPosteSiren = '356000000';

  /// Whether the already normalised [digits] is a valid SIRET.
  static bool isValidDigits(String digits) {
    if (!RegExp(r'^\d{14}$').hasMatch(digits)) {
      return false;
    }
    // The first nine digits are the SIREN and must satisfy the SIREN Luhn
    // check on their own (decision 0030).
    if (!FombokSiren.luhnValid(digits.substring(0, 9))) {
      return false;
    }
    if (digits.startsWith(_laPosteSiren)) {
      return true;
    }
    return FombokSiren.luhnValid(digits);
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

  /// Whether [other] is a FombokSiret with the same canonical value.
  @override
  bool operator ==(Object other) =>
      other is FombokSiret && other.value == value;

  /// Hash of the canonical value.
  @override
  int get hashCode => value.hashCode;

  /// Same text as [value].
  @override
  String toString() => value;

  /// The canonical value formatted with the mask of the type.
  String get formatted => format(value);
}
