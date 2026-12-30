import 'fombok_locale.dart';

/// Postal code validation, formatting and typing mask, per locale
/// (decision 0030).
///
/// Sources per locale:
/// - pt-BR: Correios, CEP format `NNNNN-NNN` (8 digits, first five not zero).
/// - en: USPS Publication 28, ZIP `NNNNN` or ZIP+4 `NNNNN-NNNN`, and Royal
///   Mail / BS 7666 British postcode outward code plus inward `NLL`.
/// - es: Correos, Codigo Postal de 5 digits with the first two between 01
///   and 52.
/// - fr: La Poste, code postal de 5 digits, metropolitan departments 01 to
///   95 and overseas 97x/98x.
/// - ja: Japan Post, 7 digits written `NNN-NNNN`.
/// - zh: China Post, 6 digits starting with 1 to 8.
class FombokPostalCodeValue {
  const FombokPostalCodeValue._();

  /// Official source of the rule of [locale].
  static String sourceFor(FombokLocale locale) {
    switch (locale) {
      case FombokLocale.ptBr:
        return 'Correios (Brazil), CEP format NNNNN-NNN';
      case FombokLocale.en:
        return 'USPS Publication 28 (ZIP and ZIP+4) and Royal Mail / BS 7666 '
            '(United Kingdom postcode)';
      case FombokLocale.es:
        return 'Correos (Spain), Codigo Postal NNNNN with province 01 to 52';
      case FombokLocale.fr:
        return 'La Poste (France), code postal NNNNN, department 01 to 95 '
            'and overseas 97x/98x';
      case FombokLocale.ja:
        return 'Japan Post, postal code NNN-NNNN (7 digits)';
      case FombokLocale.zh:
        return 'China Post, postal code NNNNNN (6 digits, first digit 1 to 8)';
    }
  }

  /// Whether [input] is a valid postal code for [locale].
  static bool isValid(String input, FombokLocale locale) {
    final value = input.trim();
    switch (locale) {
      case FombokLocale.ptBr:
        final digits = _digitsOf(value);
        return digits.length == 8 && digits != '00000000';
      case FombokLocale.en:
        return _isUsZip(value) || _isUkPostcode(value);
      case FombokLocale.es:
        final digits = _digitsOf(value);
        if (digits.length != 5 || digits != value.replaceAll(RegExp(r'[\s-]'), '')) {
          return false;
        }
        final province = int.parse(digits.substring(0, 2));
        return province >= 1 && province <= 52;
      case FombokLocale.fr:
        final digits = _digitsOf(value);
        if (digits.length != 5 || digits != value.replaceAll(RegExp(r'[\s-]'), '')) {
          return false;
        }
        final department = int.parse(digits.substring(0, 2));
        return (department >= 1 && department <= 95) ||
            (department >= 97 && department <= 98);
      case FombokLocale.ja:
        final digits = _digitsOf(value);
        return digits.length == 7;
      case FombokLocale.zh:
        final digits = _digitsOf(value);
        return digits.length == 6 && RegExp(r'^[1-8]\d{5}$').hasMatch(digits);
    }
  }

  /// Canonical display form of a valid postal code, or the cleaned input when
  /// it does not validate.
  static String format(String input, FombokLocale locale) {
    final value = input.trim();
    switch (locale) {
      case FombokLocale.ptBr:
        final digits = _digitsOf(value);
        if (digits.length != 8) {
          return digits;
        }
        return '${digits.substring(0, 5)}-${digits.substring(5)}';
      case FombokLocale.en:
        if (_isUsZip(value)) {
          final digits = _digitsOf(value);
          if (digits.length == 9) {
            return '${digits.substring(0, 5)}-${digits.substring(5)}';
          }
          return digits;
        }
        return _formatUkPostcode(value);
      case FombokLocale.es:
      case FombokLocale.fr:
        return _digitsOf(value);
      case FombokLocale.ja:
        final digits = _digitsOf(value);
        if (digits.length != 7) {
          return digits;
        }
        return '${digits.substring(0, 3)}-${digits.substring(3)}';
      case FombokLocale.zh:
        return _digitsOf(value);
    }
  }

  /// Formats the partial input while the user types.
  static String mask(String input, FombokLocale locale) {
    final value = input.trim();
    switch (locale) {
      case FombokLocale.ptBr:
        final digits = _digitsOf(value);
        final clipped = digits.length > 8 ? digits.substring(0, 8) : digits;
        if (clipped.length <= 5) {
          return clipped;
        }
        return '${clipped.substring(0, 5)}-${clipped.substring(5)}';
      case FombokLocale.en:
        if (_looksBritish(value)) {
          return _ukPostcodeMask(value);
        }
        final digits = _digitsOf(value);
        final clipped = digits.length > 9 ? digits.substring(0, 9) : digits;
        if (clipped.length <= 5) {
          return clipped;
        }
        return '${clipped.substring(0, 5)}-${clipped.substring(5)}';
      case FombokLocale.es:
      case FombokLocale.fr:
      case FombokLocale.zh:
        final digits = _digitsOf(value);
        final max = locale == FombokLocale.zh ? 6 : 5;
        return digits.length > max ? digits.substring(0, max) : digits;
      case FombokLocale.ja:
        final digits = _digitsOf(value);
        final clipped = digits.length > 7 ? digits.substring(0, 7) : digits;
        if (clipped.length <= 3) {
          return clipped;
        }
        return '${clipped.substring(0, 3)}-${clipped.substring(3)}';
    }
  }

  static bool _isUsZip(String value) =>
      RegExp(r'^\d{5}(?:-\d{4})?$').hasMatch(value.trim());

  static bool _isUkPostcode(String input) {
    final normalised = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    return RegExp(
      r'^(?:GIR0AA|[A-PR-UWYZ](?:[0-9]{1,2}|[A-HK-Y][0-9]{1,2}|[0-9][A-HJKPS-UW]|[A-HK-Y][0-9][ABD-HJLNP-UW-Z])[0-9][ABD-HJLNP-UW-Z]{2})$',
    ).hasMatch(normalised);
  }

  static bool _looksBritish(String input) =>
      RegExp(r'[A-Za-z]').hasMatch(input);

  static String _formatUkPostcode(String input) {
    final normalised = input.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (normalised.length < 4) {
      return normalised;
    }
    return '${normalised.substring(0, normalised.length - 3)} '
        '${normalised.substring(normalised.length - 3)}';
  }

  static String _ukPostcodeMask(String input) {
    final cleaned = input
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final clipped = cleaned.length > 7 ? cleaned.substring(0, 7) : cleaned;
    if (clipped.length <= 3) {
      return clipped;
    }
    return '${clipped.substring(0, clipped.length - 3)} '
        '${clipped.substring(clipped.length - 3)}';
  }

  static String _digitsOf(String value) =>
      value.replaceAll(RegExp(r'\D'), '');
}
