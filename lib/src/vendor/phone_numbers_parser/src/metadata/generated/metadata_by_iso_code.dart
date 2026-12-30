import "../../iso_codes/iso_code.dart";
import "../models/phone_metadata.dart";

const metadataByIsoCode = {
  IsoCode.BR: PhoneMetadata(
    countryCode: r"55",
    isoCode: IsoCode.BR,
    leadingDigits: null,
    internationalPrefix: r"00(?:1[245]|2[1-35]|31|4[13]|[56]5|99)",
    nationalPrefix: r"0",
    isMainCountryForDialCode: false,
  ),
  IsoCode.CN: PhoneMetadata(
    countryCode: r"86",
    isoCode: IsoCode.CN,
    leadingDigits: null,
    internationalPrefix: r"00|1(?:[12]\d|79)\d\d00",
    nationalPrefix: r"0",
    isMainCountryForDialCode: false,
  ),
  IsoCode.ES: PhoneMetadata(
    countryCode: r"34",
    isoCode: IsoCode.ES,
    leadingDigits: null,
    internationalPrefix: r"00",
    nationalPrefix: null,
    isMainCountryForDialCode: false,
  ),
  IsoCode.FR: PhoneMetadata(
    countryCode: r"33",
    isoCode: IsoCode.FR,
    leadingDigits: null,
    internationalPrefix: r"00",
    nationalPrefix: r"0",
    isMainCountryForDialCode: false,
  ),
  IsoCode.JP: PhoneMetadata(
    countryCode: r"81",
    isoCode: IsoCode.JP,
    leadingDigits: null,
    internationalPrefix: r"010",
    nationalPrefix: r"0",
    isMainCountryForDialCode: false,
  ),
  IsoCode.US: PhoneMetadata(
    countryCode: r"1",
    isoCode: IsoCode.US,
    leadingDigits: null,
    internationalPrefix: r"011",
    nationalPrefix: r"1",
    isMainCountryForDialCode: true,
  ),
};
