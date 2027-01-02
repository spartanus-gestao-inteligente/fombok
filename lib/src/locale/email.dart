/// The single global email validator (decision 0032).
///
/// Format only, by decision: one at sign, an allowed local part, a domain with
/// at least one dot, no consecutive dots and the standard length limits. No
/// existence check, no MX lookup and no paid verification; anything beyond
/// format is out of scope permanently.
///
/// ```dart
/// final ok = FombokEmailValidator.isValid('user@example.com');
/// ```
class FombokEmailValidator {
  const FombokEmailValidator._();

  /// Official rule set cited for the validator: RFC 5321 section 4.5.3.1 for
  /// the local part and domain lengths, RFC 5322 section 3.4.1 for the
  /// address shape, and the WHATWG HTML Living Standard email production for
  /// the allowed characters.
  static const String source =
      'RFC 5321 section 4.5.3.1, RFC 5322 section 3.4.1 and the WHATWG HTML '
      'Living Standard email production';

  static final RegExp _localPart = RegExp(
    r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*$",
  );

  static final RegExp _domainLabel = RegExp(
    r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$',
  );

  /// Whether [input] has a valid email format.
  ///
  /// The text is trimmed before the check; an empty text, a local part over
  /// 64 characters, a domain over 253 characters, a missing dot in the domain
  /// or an all-numeric top level domain returns false.
  static bool isValid(String input) {
    final value = input.trim();
    if (value.isEmpty || value.length > 254) {
      return false;
    }
    // Exactly one at sign.
    final firstAt = value.indexOf('@');
    if (firstAt <= 0 || firstAt != value.lastIndexOf('@')) {
      return false;
    }
    final local = value.substring(0, firstAt);
    final domain = value.substring(firstAt + 1);
    if (local.length > 64 || local.startsWith('.') || local.endsWith('.')) {
      return false;
    }
    if (local.contains('..')) {
      return false;
    }
    if (!_localPart.hasMatch(local)) {
      return false;
    }
    if (domain.isEmpty || domain.length > 253) {
      return false;
    }
    if (domain.startsWith('.') ||
        domain.endsWith('.') ||
        domain.contains('..')) {
      return false;
    }
    final labels = domain.split('.');
    if (labels.length < 2) {
      return false;
    }
    for (final label in labels) {
      if (label.isEmpty ||
          label.length > 63 ||
          label.startsWith('-') ||
          label.endsWith('-') ||
          !_domainLabel.hasMatch(label)) {
        return false;
      }
    }
    // The top level domain cannot be all digits.
    if (RegExp(r'^\d+$').hasMatch(labels.last)) {
      return false;
    }
    return true;
  }
}
