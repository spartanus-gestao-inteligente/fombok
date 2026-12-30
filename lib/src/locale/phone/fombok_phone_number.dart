import '../../vendor/phone_numbers_parser/src/formatting/phone_number_formatter.dart';
import '../../vendor/phone_numbers_parser/src/iso_codes/iso_code.dart';
import '../../vendor/phone_numbers_parser/src/metadata/metadata_finder.dart';
import '../../vendor/phone_numbers_parser/src/metadata/models/phone_metadata_formats.dart';
import '../../vendor/phone_numbers_parser/src/phone_number.dart';
import '../fombok_locale.dart';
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
  /// The value carries the locale and exposes the national, international and
  /// E.164 forms plus the country calling code and the area code.
  static FombokPhoneNumber? tryParse(String input, {required FombokLocale locale}) {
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
      return FombokPhoneNumber._(parsed, locale);
    } on Object {
      return null;
    }
  }

  /// Whether [input] is a valid phone number for [locale], per the vendored
  /// libphonenumber metadata.
  static bool isValid(String input, {required FombokLocale locale}) =>
      tryParse(input, locale: locale) != null;

  /// Formats [input] while the user types for [locale] (AsYouType behavior).
  ///
  /// Partial input is accepted and every digit the user types is kept; only
  /// the formatting is applied.
  static String formatAsYouType(
    String input, {
    required FombokLocale locale,
  }) =>
      FombokPhoneAsYouType.format(
        input,
        IsoCode.values.byName(locale.countryCode),
      );

  /// The typing mask of the phone field: same behavior as
  /// [formatAsYouType].
  static String mask(String input, {required FombokLocale locale}) =>
      formatAsYouType(input, locale: locale);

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
