import '../../vendor/phone_numbers_parser/src/iso_codes/iso_code.dart';
import '../../vendor/phone_numbers_parser/src/metadata/metadata_finder.dart';
import '../fombok_locale.dart';
import 'fombok_phone_type.dart';

/// Per country phone skeleton used by the placeholder, the subscriber mask
/// and the validation with `ddd: false` (decision 0078).
///
/// The country calling code comes from the vendored libphonenumber metadata
/// (`metadata_by_iso_code.dart`), so the DDI zeros are the length of that
/// code. The full placeholders follow the metadata formats and examples
/// (`metadata_formats_by_iso_code.dart` and `metadata_examples_by_iso_code.dart`)
/// and the six region table of decision 0078.
class FombokPhoneProfile {
  const FombokPhoneProfile({
    required this.isoCode,
    required this.mobilePlaceholder,
    required this.landlinePlaceholder,
    required this.mobileSubscriberTemplate,
    required this.landlineSubscriberTemplate,
    required this.mobileSubscriberPrefix,
    required this.landlineSubscriberPrefix,
    required this.minNationalDigits,
  });

  /// Region of the metadata for the country calling code and prefixes.
  final IsoCode isoCode;

  /// Full national placeholder with the area code for a mobile number.
  final String mobilePlaceholder;

  /// Full national placeholder with the area code for a landline number.
  final String landlinePlaceholder;

  /// Subscriber only mask (without the area code) for a mobile number.
  final String mobileSubscriberTemplate;

  /// Subscriber only mask (without the area code) for a landline number.
  final String landlineSubscriberTemplate;

  /// Valid area code digits combined with the subscriber when `ddd: false`
  /// validates a mobile number (from the metadata example number).
  final String mobileSubscriberPrefix;

  /// Valid area code digits combined with the subscriber when `ddd: false`
  /// validates a landline number (from the metadata example number).
  final String landlineSubscriberPrefix;

  /// Shortest valid national digit length used to pick the `phone.format`
  /// violation for an incomplete number.
  final int minNationalDigits;

  /// Country calling code from the vendored metadata, for example `55`.
  String get countryCode =>
      MetadataFinder.findMetadataForIsoCode(isoCode).countryCode;

  /// Number of zeros that represents the country calling code in a
  /// placeholder, for example `00` for Brazil and `0` for the United States.
  String get ddiZeros => '0' * countryCode.length;

  /// Longest national digit count between the mobile and landline shapes.
  int get maxNationalDigits =>
      templateDigits(mobilePlaceholder) >= templateDigits(landlinePlaceholder)
      ? templateDigits(mobilePlaceholder)
      : templateDigits(landlinePlaceholder);

  /// Full national placeholder of [type], or the mobile one when null.
  String fullPlaceholder(FombokPhoneType? type) =>
      type == FombokPhoneType.landline
      ? landlinePlaceholder
      : mobilePlaceholder;

  /// Subscriber template of the explicit [type].
  String subscriberTemplateFor(FombokPhoneType type) =>
      type == FombokPhoneType.landline
      ? landlineSubscriberTemplate
      : mobileSubscriberTemplate;

  /// Subscriber template for an input; with a null type Brazil picks the
  /// landline shape when the first digit is not 9, because the landline
  /// subscriber has eight digits and the mobile one has nine.
  String subscriberTemplateForInput(FombokPhoneType? type, String digits) {
    if (type != null) {
      return subscriberTemplateFor(type);
    }
    if (isoCode == IsoCode.BR && digits.isNotEmpty && digits[0] != '9') {
      return landlineSubscriberTemplate;
    }
    return mobileSubscriberTemplate;
  }

  /// Valid area prefix for [type] used by `ddd: false` validation.
  String subscriberPrefix(FombokPhoneType type) =>
      type == FombokPhoneType.landline
      ? landlineSubscriberPrefix
      : mobileSubscriberPrefix;

  /// Number of digits a subscriber template accepts.
  static int templateDigits(String template) =>
      template.replaceAll(RegExp(r'[^0]'), '').length;

  /// Placeholder of the phone field for the options of the annotation.
  String placeholder({
    required bool ddi,
    required bool ddd,
    FombokPhoneType? type,
  }) {
    final base = ddd
        ? fullPlaceholder(type)
        : subscriberTemplateForInput(type, '');
    return ddi ? '+$ddiZeros $base' : base;
  }
}

/// The profile of [locale].
FombokPhoneProfile fombokPhoneProfileFor(FombokLocale locale) =>
    switch (locale) {
      FombokLocale.ptBr => const FombokPhoneProfile(
        isoCode: IsoCode.BR,
        mobilePlaceholder: '(00) 00000-0000',
        landlinePlaceholder: '(00) 0000-0000',
        mobileSubscriberTemplate: '00000-0000',
        landlineSubscriberTemplate: '0000-0000',
        mobileSubscriberPrefix: '11',
        landlineSubscriberPrefix: '11',
        minNationalDigits: 10,
      ),
      FombokLocale.en => const FombokPhoneProfile(
        isoCode: IsoCode.US,
        mobilePlaceholder: '(000) 000-0000',
        landlinePlaceholder: '(000) 000-0000',
        mobileSubscriberTemplate: '000-0000',
        landlineSubscriberTemplate: '000-0000',
        mobileSubscriberPrefix: '201',
        landlineSubscriberPrefix: '201',
        minNationalDigits: 10,
      ),
      FombokLocale.es => const FombokPhoneProfile(
        isoCode: IsoCode.ES,
        mobilePlaceholder: '000 00 00 00',
        landlinePlaceholder: '000 00 00 00',
        mobileSubscriberTemplate: '00 00 00',
        landlineSubscriberTemplate: '00 00 00',
        mobileSubscriberPrefix: '612',
        landlineSubscriberPrefix: '810',
        minNationalDigits: 9,
      ),
      FombokLocale.fr => const FombokPhoneProfile(
        isoCode: IsoCode.FR,
        mobilePlaceholder: '00 00 00 00 00',
        landlinePlaceholder: '00 00 00 00 00',
        mobileSubscriberTemplate: '00 00 00 00',
        landlineSubscriberTemplate: '00 00 00 00',
        mobileSubscriberPrefix: '06',
        landlineSubscriberPrefix: '01',
        minNationalDigits: 9,
      ),
      FombokLocale.ja => const FombokPhoneProfile(
        isoCode: IsoCode.JP,
        mobilePlaceholder: '000-0000-0000',
        landlinePlaceholder: '00-0000-0000',
        mobileSubscriberTemplate: '0000-0000',
        landlineSubscriberTemplate: '0000-0000',
        mobileSubscriberPrefix: '090',
        landlineSubscriberPrefix: '03',
        minNationalDigits: 9,
      ),
      FombokLocale.zh => const FombokPhoneProfile(
        isoCode: IsoCode.CN,
        mobilePlaceholder: '000 0000 0000',
        landlinePlaceholder: '000 0000 0000',
        mobileSubscriberTemplate: '0000 0000',
        landlineSubscriberTemplate: '0000 0000',
        mobileSubscriberPrefix: '131',
        landlineSubscriberPrefix: '010',
        minNationalDigits: 10,
      ),
    };

/// The profile for a locale tag, defaulting to `pt-BR`.
FombokPhoneProfile fombokPhoneProfileForTag(String? tag) =>
    fombokPhoneProfileFor(
      FombokLocale.tryParse(tag ?? 'pt-BR') ?? FombokLocale.ptBr,
    );

/// Removes the country calling code from [digits] when the input carries it,
/// including a repeated copy typed next to the mask prefix (decision 0082).
///
/// A leading `+` means the input is international; one copy of the country
/// code is removed and a duplicated copy is removed while the remaining
/// digits exceed the longest national shape. Without `+`, a leading country
/// code is removed only when the digits are longer than the longest national
/// shape, so a national number whose area code equals the country code keeps
/// its digits.
String fombokStripCountryCodeDigits(
  String input,
  String digits,
  FombokPhoneProfile profile,
) {
  var result = digits;
  if (result.isEmpty) {
    return result;
  }
  final startsWithPlus = input.trimLeft().startsWith('+');
  if (startsWithPlus) {
    if (!result.startsWith(profile.countryCode)) {
      return result;
    }
    result = result.substring(profile.countryCode.length);
  }
  while (result.length > profile.maxNationalDigits &&
      result.startsWith(profile.countryCode)) {
    result = result.substring(profile.countryCode.length);
  }
  return result;
}
