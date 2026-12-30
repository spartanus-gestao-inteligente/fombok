// ignore_for_file: constant_identifier_names

import 'package:fombok/src/vendor/phone_numbers_parser/src/parsers/phone_number_exceptions.dart';

/// ISO 3166-1 alpha-2 codes kept after the metadata was pruned to the six
/// regions of decision 0030 (decision 0032).
enum IsoCode {
  BR,
  JP,
  ES,
  US,
  CN,
  FR;

  const IsoCode();

  /// Returns the [IsoCode] for [isoCodeStr], the form written by [toJson].
  ///
  /// Throws a [PhoneNumberException] with [Code.invalidIsoCode] when
  /// [isoCodeStr] is not an ISO code this library knows about.
  static IsoCode fromJson(String isoCodeStr) {
    final isoCode = isoCodeConversionMap[isoCodeStr];
    if (isoCode == null) {
      throw PhoneNumberException(
        code: Code.invalidIsoCode,
        description: "not a known ISO code, found '$isoCodeStr'",
      );
    }
    return isoCode;
  }

  String toJson() => name;
}

const isoCodeConversionMap = {
  "BR": IsoCode.BR,
  "CN": IsoCode.CN,
  "ES": IsoCode.ES,
  "FR": IsoCode.FR,
  "JP": IsoCode.JP,
  "US": IsoCode.US,
};
