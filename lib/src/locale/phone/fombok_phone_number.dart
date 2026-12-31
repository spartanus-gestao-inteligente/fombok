import '../../vendor/phone_numbers_parser/src/formatting/phone_number_formatter.dart';
import '../../vendor/phone_numbers_parser/src/iso_codes/iso_code.dart';
import '../../vendor/phone_numbers_parser/src/metadata/metadata_finder.dart';
import '../../vendor/phone_numbers_parser/src/metadata/models/phone_metadata_formats.dart';
import '../../vendor/phone_numbers_parser/src/phone_number.dart';
import '../../vendor/phone_numbers_parser/src/validation/phone_number_type.dart';
import '../fombok_locale.dart';
import 'fombok_phone_profile.dart';
import 'fombok_phone_type.dart';
import 'phone_as_you_type.dart';

/// The phone number value object of decision 0032, built on the libphonenumber
/// port vendored under `lib/src/vendor/phone_numbers_parser` and pruned to
/// the six regions of decision 0030.
///
/// It parses a raw input, validates against the metadata, exposes the
/// national and the international format, exposes DDI (country calling code)
/// and the area code (DDD in Brazil) as separate fields, and formats each
/// digit while the user types.
class FombokPhoneNumber {
  const FombokPhoneNumber._(this._phone, this.locale);

  final PhoneNumber _phone;

  /// The locale whose metadata validates and formats this number.
  final FombokLocale locale;

  /// Official source of the phone metadata and validation rules.
  static const String source =
      'Google libphonenumber PhoneNumberMetadata.xml (Apache 2.0) through the '
      'phone_numbers_parser port pruned to BR, US, ES, FR, JP and CN';

  /// Parses [input] for [locale], returning null when the number is not valid
  /// for that region.
  ///
  /// [type] restricts the check to mobile or landline; null accepts both
  /// (decision 0078). The value carries the locale and exposes the national,
  /// international and E.164 forms plus the country calling code and the area
  /// code.
  static FombokPhoneNumber? tryParse(
    String input, {
    required FombokLocale locale,
    FombokPhoneType? type,
  }) {
    final isoCode = IsoCode.values.byName(locale.countryCode);
    try {
      final parsed = PhoneNumber.parse(
        input,
        callerCountry: isoCode,
        destinationCountry: isoCode,
      );
      if (parsed.isoCode != isoCode || !parsed.isValid()) {
        return null;
      }
      final vendorType = _vendorType(type);
      if (vendorType != null && !parsed.isValid(type: vendorType)) {
        return null;
      }
      return FombokPhoneNumber._(parsed, locale);
    } on Object {
      return null;
    }
  }

  /// Whether [input] is a valid phone number for [locale], per the vendored
  /// libphonenumber metadata.
  ///
  /// [type] restricts the check to mobile or landline; null accepts both.
  static bool isValid(
    String input, {
    required FombokLocale locale,
    FombokPhoneType? type,
  }) => tryParse(input, locale: locale, type: type) != null;

  /// Formats [input] while the user types for [locale] (AsYouType behavior).
  ///
  /// Partial input is accepted and every digit the user types is kept; only
  /// the formatting is applied. [ddi] prefixes the country calling code,
  /// [ddd] includes the area code (false formats the subscriber only) and
  /// [type] selects the mobile or landline subscriber shape (decision 0078).
  static String formatAsYouType(
    String input, {
    required FombokLocale locale,
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) {
    final profile = fombokPhoneProfileFor(locale);
    final isoCode = IsoCode.values.byName(locale.countryCode);
    if (!ddd) {
      var digits = _digitsOnly(input);
      if (ddi) {
        digits = _stripDdiDigits(input, digits, profile);
      }
      if (digits.isEmpty) {
        return '';
      }
      final template = profile.subscriberTemplateForInput(type, digits);
      final maskedDigits = digits.length > _templateDigits(template)
          ? digits.substring(0, _templateDigits(template))
          : digits;
      final masked = _applyPhoneTemplate(maskedDigits, template);
      return ddi ? '+${profile.countryCode} $masked' : masked;
    }
    if (!ddi) {
      return FombokPhoneAsYouType.format(input, isoCode);
    }
    var digits = _digitsOnly(input);
    if (digits.isEmpty) {
      return '';
    }
    digits = _stripDdiDigits(input, digits, profile);
    if (digits.isEmpty) {
      return '';
    }
    final national = FombokPhoneAsYouType.format(digits, isoCode);
    return '+${profile.countryCode} $national';
  }

  /// The typing mask of the phone field: same behavior as
  /// [formatAsYouType].
  static String mask(
    String input, {
    required FombokLocale locale,
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) => formatAsYouType(input, locale: locale, ddi: ddi, ddd: ddd, type: type);

  /// Describes the type of this parsed number: `mobile`, `landline` or
  /// `both` when the metadata matches both patterns.
  String describeType() {
    final mobile = _phone.isValid(type: PhoneNumberType.mobile);
    final landline = _phone.isValid(type: PhoneNumberType.fixedLine);
    if (mobile && landline) {
      return 'both';
    }
    if (mobile) {
      return 'mobile';
    }
    if (landline) {
      return 'landline';
    }
    return 'unknown';
  }

  static PhoneNumberType? _vendorType(FombokPhoneType? type) => switch (type) {
    FombokPhoneType.mobile => PhoneNumberType.mobile,
    FombokPhoneType.landline => PhoneNumberType.fixedLine,
    null => null,
  };

  static String _digitsOnly(String input) =>
      input.replaceAll(RegExp(r'[^0-9]'), '');

  static String _stripDdiDigits(
    String input,
    String digits,
    FombokPhoneProfile profile,
  ) {
    if (digits.isEmpty) {
      return digits;
    }
    final trimmed = input.trimLeft();
    if (trimmed.startsWith('+')) {
      if (digits.startsWith(profile.countryCode)) {
        final rest = digits.substring(profile.countryCode.length);
        return rest;
      }
      return digits;
    }
    if (digits.length > _maxNationalDigits(profile) &&
        digits.startsWith(profile.countryCode)) {
      return digits.substring(profile.countryCode.length);
    }
    return digits;
  }

  static int _maxNationalDigits(FombokPhoneProfile profile) {
    final full = profile.mobilePlaceholder;
    final digits = full.replaceAll(RegExp(r'[^0]'), '').length;
    final landline =
        profile.landlinePlaceholder.replaceAll(RegExp(r'[^0]'), '').length;
    return digits > landline ? digits : landline;
  }

  static int _templateDigits(String template) =>
      template.replaceAll(RegExp(r'[^0]'), '').length;

  static String _applyPhoneTemplate(String digits, String template) {
    final buffer = StringBuffer();
    var index = 0;
    for (var i = 0; i < template.length && index < digits.length; i++) {
      final char = template[i];
      if (char == '0') {
        buffer.write(digits[index]);
        index++;
      } else if (index < digits.length) {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  /// The country calling code, DDI, for example `55` for Brazil.
  String get countryCallingCode => _phone.countryCode;

  /// The national significant number, without the country calling code and
  /// without the national prefix.
  String get nationalNumber => _phone.nsn;

  /// The area code derived from the national formatting pattern of the
  /// metadata: DDD in Brazil (2 digits, or the 3 digit toll free prefix 800),
  /// 3 digits in the United States, the two digit leading zone of France
  /// (01 to 09, which is the stable indicator of its numbering plan) and the
  /// leading digits of Spain, Japan and China.
  String get areaCode => _areaCodeOf(_phone, _isoCode);

  IsoCode get _isoCode => IsoCode.values.byName(locale.countryCode);

  /// The international format, for example `+55 11 98765-4321`.
  String get international =>
      _phone.format(format: PhoneNumberFormat.international);

  /// The national format, for example `(11) 98765-4321`.
  String get national => _phone.format(format: PhoneNumberFormat.national);

  /// The E.164 form, for example `+5511987654321`.
  String get e164 => _phone.format(format: PhoneNumberFormat.e164);

  /// The country calling code and the area code together, without the
  /// subscriber number, for example `+55 (11)` style pieces kept separate.
  String get ddi => countryCallingCode;

  /// The area code (DDD in Brazil), same value as [areaCode].
  String get ddd => areaCode;

  static String _areaCodeOf(PhoneNumber phone, IsoCode isoCode) {
    final nsn = phone.nsn;
    if (nsn.isEmpty) {
      return nsn;
    }
    if (isoCode == IsoCode.FR) {
      // France has no geographic area code of fixed length. The numbering
      // plan is built on ten digits starting with a two digit zone, 01 to 09,
      // so the zone is the stable area code whatever the kind of number.
      return '0${nsn[0]}';
    }
    final formats = MetadataFinder.findMetadataFormatsForIsoCode(isoCode);
    PhoneMetadataFormat? matched;
    for (final rule in formats) {
      final lengths = _groupLengths(rule.pattern);
      if (lengths.isEmpty) {
        continue;
      }
      try {
        // The pattern must match the whole national number, so a rule with a
        // variable group such as (\d{2,3}) is considered for every length it
        // accepts instead of only its largest total.
        if (RegExp('^${rule.pattern}\$').hasMatch(nsn) &&
            (rule.leadingDigits.isEmpty ||
                rule.leadingDigits.any(
                  (pattern) => RegExp(pattern).hasMatch(nsn),
                ))) {
          matched = rule;
          break;
        }
      } on FormatException {
        continue;
      }
    }
    final firstGroup = matched == null
        ? 2
        : _groupLengths(matched.pattern).first;
    if (nsn.length <= firstGroup) {
      return nsn;
    }
    return nsn.substring(0, firstGroup);
  }

  static List<int> _groupLengths(String pattern) {
    final lengths = <int>[];
    final regex = RegExp(r'\(\\d(?:\{(\d+)(?:,(\d+))?\})?\)');
    for (final match in regex.allMatches(pattern)) {
      final min = match.group(1) == null ? 1 : int.parse(match.group(1)!);
      final max = match.group(2) == null ? min : int.parse(match.group(2)!);
      lengths.add(max);
    }
    return lengths;
  }

  /// Whether [other] has the same locale and the same E.164 form.
  @override
  bool operator ==(Object other) =>
      other is FombokPhoneNumber &&
      other.locale == locale &&
      other.e164 == e164;

  /// Hash of the locale and the E.164 form.
  @override
  int get hashCode => Object.hash(locale, e164);

  /// Same text as the [international] format.
  @override
  String toString() => international;
}
