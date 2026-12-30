/// Expected behaviour of the value objects by locale that the current source
/// does not have (decisions 0030 and 0032).
///
/// Every test in this file is skipped on purpose. The defect each one stands
/// for is written above it, with the file and the line, and the source that
/// states the rule. They are the acceptance tests of the defect report sent
/// to the owner of the production code: when a defect is corrected, its test
/// is unskipped and must pass. They never turn the suite red on the current
/// source and they are never removed.
///
/// Owner of the code: Jessica (front-end). Reported by the front-end test
/// suite on 2026-12-30, decision 0051 (behaviour tests).
///
/// The goldens under `test/golden/locale` pin the current behaviour of the
/// same inputs, marked `DEFECT` in their second column, so the fix shows up
/// as a reviewed diff of the golden together with an unskipped test here.
///
/// The group carries the tag `known_defect`, see `dart_test.yaml`, so
/// `flutter test --tags=known_defect` lists them.
@Tags(['known_defect'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

void main() {
  group('document validator defects (0030)', () {
    // Defect: lib/src/locale/documents/siret.dart:29-34 accepts only the
    // Luhn key. The SIRENE rules of the INSEE exempt every establishment of
    // La Poste, SIREN 356 000 000, from the Luhn key; only its head office
    // 356 000 000 00048 satisfies it. Source: INSEE, documentation of the
    // Sirene API, and the SIRENE legal unit record of LA POSTE on
    // annuaire-entreprises.data.gouv.fr, consulted on 2026-12-30.
    test('a SIRET of La Poste is valid without the Luhn key', () {
      expect(Siret.isValid('356 000 000 00012'), isTrue);
      expect(Siret.isValid('356 000 000 00001'), isTrue);
      expect(Siret.isValid('356 000 000 00048'), isTrue);
    });
  });

  group('postal code defects (0030)', () {
    // Defect: lib/src/locale/postal_code.dart:43-45 rejects only the single
    // value 00000000. The Correios CEP range is 01000-000 to 99999-999, so
    // 00001-000, 00100-000 and every other value below 01000-000 cannot be a
    // CEP. Source: Correios, structure of the CEP, consulted on 2026-12-30.
    test('a CEP below 01000-000 is invalid', () {
      expect(
        FombokPostalCodeValue.isValid('00001-000', FombokLocale.ptBr),
        isFalse,
      );
      expect(
        FombokPostalCodeValue.isValid('00999-999', FombokLocale.ptBr),
        isFalse,
      );
      expect(
        FombokPostalCodeValue.isValid('00100-000', FombokLocale.ptBr),
        isFalse,
      );
      expect(
        FombokPostalCodeValue.isValid('01000-000', FombokLocale.ptBr),
        isTrue,
      );
    });

    // Defect: lib/src/locale/postal_code.dart:44 and :177 strip every
    // non-digit before validating, so '0131-0100' and '01310abc100' pass as
    // if they were '01310100'. The Spanish and French branches of the same
    // function reject letters, so the Brazilian and Japanese branches are
    // inconsistent with them. Expected: only blanks and the separator of the
    // locale are accepted, as the code does for es and fr.
    test(
      'a CEP with letters or with the hyphen in the wrong place is invalid',
      () {
        expect(
          FombokPostalCodeValue.isValid('0131-0100', FombokLocale.ptBr),
          isFalse,
        );
        expect(
          FombokPostalCodeValue.isValid('01310abc100', FombokLocale.ptBr),
          isFalse,
        );
      },
    );

    // Defect: lib/src/locale/postal_code.dart:63-65 and :95-100 do the same
    // for Japan: '1234-567' validates and formats to '123-4567', silently
    // moving the hyphen, and '100abc0001' validates.
    test(
      'a Japanese postal code with letters or a misplaced hyphen is invalid',
      () {
        expect(
          FombokPostalCodeValue.isValid('1234-567', FombokLocale.ja),
          isFalse,
        );
        expect(
          FombokPostalCodeValue.format('1234-567', FombokLocale.ja),
          '1234-567',
        );
        expect(
          FombokPostalCodeValue.isValid('100abc0001', FombokLocale.ja),
          isFalse,
        );
      },
    );

    // Defect: lib/src/locale/postal_code.dart:83-91. The en locale formats
    // '9410' as '9 410' and '94107-123' as '94107- 123', which is not a ZIP
    // nor a UK postcode, while the doc comment says "or the cleaned input
    // when it does not validate".
    test(
      'an invalid en postal code is returned cleaned, not cut in pieces',
      () {
        expect(FombokPostalCodeValue.format('9410', FombokLocale.en), '9410');
        expect(
          FombokPostalCodeValue.format('94107-123', FombokLocale.en),
          '94107-123',
        );
      },
    );

    // Defect: lib/src/locale/postal_code.dart:153-175. The typing mask of a
    // UK postcode is wrong while the user types: 'SW1A' becomes 'S W1A' and
    // 'SW1A1' becomes 'SW 1A1', because the last three characters are taken
    // as the inward code before the inward code is complete. Expected: the
    // space appears only when the text has more than three characters and a
    // complete outward code, as in 'SW1A 1'.
    test('the UK postcode mask never splits the outward code', () {
      const expected = {
        'S': 'S',
        'SW': 'SW',
        'SW1': 'SW1',
        'SW1A': 'SW1A',
        'SW1A1': 'SW1A 1',
        'SW1A1A': 'SW1A 1A',
        'SW1A1AA': 'SW1A 1AA',
      };
      expected.forEach((typed, masked) {
        expect(
          FombokPostalCodeValue.mask(typed, FombokLocale.en),
          masked,
          reason: 'typed "$typed"',
        );
      });
    });

    // Defect (rule scope, for the owner to decide):
    // lib/src/locale/postal_code.dart:143-151. The regular expression of the
    // UK postcode accepts any letter in the third and fourth position of the
    // outward code. The BS 7666 specification allows only A to H, J, K, P,
    // S, T, U and W in the third position and A, B, E, H, M, N, P, R, V, W,
    // X and Y in the fourth, so 'EC1C 1AA' is not a postcode and is accepted.
    // Sources: BS 7666, summarised in the Royal Mail programmers guide.
    test(
      'a UK postcode with a letter that the standard forbids is invalid',
      () {
        expect(
          FombokPostalCodeValue.isValid('EC1C 1AA', FombokLocale.en),
          isFalse,
        );
        expect(
          FombokPostalCodeValue.isValid('EC1M 1AA', FombokLocale.en),
          isTrue,
        );
      },
    );

    // Defect (rule scope, for the owner to decide):
    // lib/src/locale/postal_code.dart:46-47 and :24-26. The `en` locale
    // mixes the United States ZIP and the United Kingdom postcode, but
    // rejects BT1 1AA, a Northern Ireland postcode, and the locale has no
    // Eircode, although the doc comment cites Royal Mail and BS 7666 for the
    // whole United Kingdom.
    test('a Northern Ireland postcode is valid in the en locale', () {
      expect(FombokPostalCodeValue.isValid('BT1 1AA', FombokLocale.en), isTrue);
    });

    // Defect (rule scope, for the owner to decide):
    // lib/src/locale/postal_code.dart:55-62 accepts the overseas
    // collectivities of France by accident (97 and 98) and calls 01 to 95
    // and 97x/98x "overseas". New Caledonia 98800, French Polynesia 98700 and
    // Saint-Pierre and Miquelon 97500 are served by La Poste; the comment
    // and the source string should say so, and 98400 is accepted without
    // existing.
    test('the French postal code rule accepts exactly the departments La Poste serves', () {
      expect(FombokPostalCodeValue.isValid('98800', FombokLocale.fr), isTrue);
      expect(FombokPostalCodeValue.isValid('98700', FombokLocale.fr), isTrue);
      expect(FombokPostalCodeValue.isValid('98400', FombokLocale.fr), isFalse);
    });
  });

  group('phone defects (0032)', () {
    // Defect: lib/src/locale/phone/fombok_phone_number.dart:101-145 derives
    // the area code by cutting the national significant number with the
    // length of the first group of the national formatting pattern of the
    // metadata. For '0800 123 456' in Brazil the pattern groups two digits
    // ('0800 12 3456'), so areaCode and ddd return '80' instead of '800',
    // and a toll free number has no DDD at all. The same happens for 0500
    // and for '4004-1234', where areaCode is '4004'.
    test(
      'a Brazilian toll free number reports the prefix 800, and the national '
      'format of the numbering plan',
      () {
        final tollFree = FombokPhoneNumber.tryParse(
          '800 123 456',
          locale: FombokLocale.ptBr,
        )!;

        expect(tollFree.areaCode, '800');
        // The grouping is the one of the libphonenumber metadata, checked
        // against python phonenumbers: national 0800 12 3456 and
        // international +55 800 12 3456.
        expect(tollFree.national, '0800 12 3456');
        expect(tollFree.international, '+55 800 12 3456');
      },
    );

    // Defect: same function, France. The metadata pattern of a French number
    // is (\\d)(\\d{2})(\\d{2})(\\d{2})(\\d{2}), so the first group has one
    // digit: '06 11 22 33 44' reports areaCode '6', '04 11 22 33 44' reports
    // '4' and '09 12 34 56 78' reports '912'. Decision 0032 asks for "DDI and
    // area code as separate fields"; France has no geographic area code of
    // fixed length, so the field should be the two digit indicator or be
    // empty for a mobile, and the doc comment of the getter already calls it
    // "the leading digital zone".
    test('a French number reports a consistent area code', () {
      final mobile = FombokPhoneNumber.tryParse(
        '06 11 22 33 44',
        locale: FombokLocale.fr,
      )!;
      final fixed = FombokPhoneNumber.tryParse(
        '01 42 68 53 00',
        locale: FombokLocale.fr,
      )!;
      final voip = FombokPhoneNumber.tryParse(
        '09 12 34 56 78',
        locale: FombokLocale.fr,
      )!;

      expect(mobile.areaCode, isNot('6'));
      expect(voip.areaCode, isNot('912'));
      expect(fixed.areaCode.length, 2);
    });

    // Defect: the same two digit fallback is applied when no pattern
    // matches, so the area code of '04 11 22 33 44' depends on which pattern
    // matched the number, which makes the field unstable between numbers of
    // the same country.
    test('the area code of a country has one rule, whatever the number', () {
      const numbers = [
        '01 42 68 53 00',
        '04 11 22 33 44',
        '05 11 22 33 44',
        '06 11 22 33 44',
        '09 12 34 56 78',
      ];
      for (final number in numbers) {
        final phone = FombokPhoneNumber.tryParse(
          number,
          locale: FombokLocale.fr,
        )!;
        expect(
          phone.areaCode.length,
          2,
          reason: '$number gave "${phone.areaCode}"',
        );
      }
    });

    // Defect (rule scope, for the owner to decide):
    // lib/src/locale/phone/fombok_phone_number.dart:31-46 refuses every
    // number of another region, so a Canadian number (+1 416 555 0123) is
    // invalid in the en locale although the North American Numbering Plan
    // shares the calling code 1, and the same happens with the Dominican
    // Republic and Puerto Rico. In the same way, the en locale refuses a
    // United Kingdom number (020 7946 0958) although the postal code rule of
    // the same locale accepts the United Kingdom.
    test(
      'the en locale states and follows one country set for calling code 1',
      () {
        expect(
          FombokPhoneNumber.isValid('+1 416 555 0123', locale: FombokLocale.en),
          isTrue,
        );
      },
      skip: true,
    );
  });
}
