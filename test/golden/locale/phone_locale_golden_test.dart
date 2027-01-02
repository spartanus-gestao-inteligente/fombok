/// Golden tests of the phone value object and of the AsYouType formatting, per
/// locale (decisions 0030 and 0032).
///
/// Decision 0032 requires, per locale: parse a raw input, validate against
/// the metadata, expose the national and the international format, expose
/// the country calling code and the area code as separate fields, and format
/// as the user types using the AsYouType behaviour, including incomplete
/// numbers one digit at a time for every locale.
///
/// Expected values were derived on 2026-12-30 from two independent sources:
///
/// - the example numbers of the Google libphonenumber metadata itself, which
///   the vendored copy still carries in
///   `lib/src/vendor/phone_numbers_parser/src/metadata/generated/metadata_examples_by_iso_code.dart`,
///   and the national formatting patterns of the same metadata;
/// - the numbering plans: Brazil (Anatel, DDD and 9th digit), United States
///   (NANP, +1, three digit area code), Spain (CNMC, nine digits starting by
///   6, 7, 8 or 9), France (Arcep, ten digits starting by 0, 06 and 07 for
///   mobiles since 2010), Japan (MIC, 0 and variable area code) and China
///   (MIIT, 11 digits for mobiles, 0 plus area code for fixed lines).
///
/// The remaining rows whose expected column starts with `DEFECT` record one
/// scope decision of decision 0030: the `en` locale is the United States, so
/// the metadata has no Canadian or United Kingdom number. Documented in the
/// README and covered by the single skipped test in
/// `fombok_locale_known_defects_test.dart`.
@Tags(['locale-golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

import '../../support/locale_golden.dart';

const List<String> _columns = [
  'input',
  'expected by the numbering plan and the metadata',
  'parse: ddi / area / national / international / e164',
];

/// What `tryParse` returns for [input] in [locale], as one readable cell.
String _describePhone(String input, FombokLocale locale) {
  final phone = FombokPhoneNumber.tryParse(input, locale: locale);
  if (phone == null) {
    return 'null';
  }
  return 'ddi=${phone.ddi} area=${phone.areaCode} ddd=${phone.ddd} '
      'national="${phone.national}" international="${phone.international}" '
      'e164=${phone.e164}';
}

String _phoneGolden(FombokLocale locale, List<(String, String)> cases) {
  return goldenFile(
    title:
        'FombokPhoneNumber.tryParse and isValid for ${locale.tag} '
        '(${FombokPhoneNumber.source})',
    columns: _columns,
    rows: [
      for (final (input, expected) in cases)
        goldenRow(
          input.isEmpty ? '<empty>' : input,
          expected,
          outcome(() => _describePhone(input, locale)),
        ),
    ],
  );
}

String _asYouTypeGolden(FombokLocale locale, List<(String, String)> cases) {
  return goldenFile(
    title:
        'FombokPhoneNumber.formatAsYouType for ${locale.tag}, one digit '
        'at a time, and the international form while typing',
    columns: const ['digits typed', 'expected', 'text after each digit'],
    rows: [
      for (final (digits, expected) in cases)
        goldenRow(
          digits,
          expected,
          outcome(() {
            var typed = '';
            final steps = <String>[];
            for (final char in digits.split('')) {
              typed += char;
              steps.add(
                FombokPhoneNumber.formatAsYouType(typed, locale: locale),
              );
            }
            return steps.join(' > ');
          }),
        ),
    ],
  );
}

void main() {
  group('parse and validate per locale', () {
    test('pt-BR', () {
      expectMatchesGolden(
        'phone_pt_br',
        _phoneGolden(FombokLocale.ptBr, const [
          ('(11) 98765-4321', 'valid mobile, Sao Paulo, DDD 11, national form'),
          ('11987654321', 'valid mobile, raw digits'),
          ('+55 11 98765-4321', 'valid mobile, international form'),
          ('+5511987654321', 'valid mobile, E.164'),
          ('11 98765 4321', 'valid mobile, spaces only'),
          (
            '011987654321',
            'valid mobile, trunk prefix 0 before the DDD, as Brazilians dial inside the country',
          ),
          ('(11) 3456-7890', 'valid fixed line, DDD 11, eight digits'),
          ('(21) 98765-4321', 'valid mobile, Rio de Janeiro, DDD 21'),
          ('(61) 3456-7890', 'valid fixed line, Brasilia, DDD 61'),
          ('(85) 98765-4321', 'valid mobile, Fortaleza, DDD 85'),
          (
            '800 123 456',
            'valid toll free, 0800 12 3456, no DDD, the area code is the prefix 800',
          ),
          ('4004-1234', 'valid shared cost, 4004-1234'),
          (
            '1198765432',
            'invalid, ten digits for a mobile, which needs eleven',
          ),
          ('1187654321', 'invalid, nine digits'),
          ('(20) 98765-4321', 'invalid, DDD 20 is not assigned'),
          ('(10) 98765-4321', 'invalid, DDD 10 is not assigned'),
          ('98765-4321', 'invalid, no DDD'),
          ('+1 415 555 2671', 'invalid, a United States number'),
          ('', 'invalid, empty'),
          ('   ', 'invalid, blanks only'),
          ('abc', 'invalid, letters'),
          ('+', 'invalid, plus sign alone'),
          ('++5511987654321', 'invalid, two plus signs'),
          (
            '(11) 98765-4321 ramal 12',
            'invalid, extension text is out of scope',
          ),
          (
            '+55 11 98765-4321 ext. 12',
            'invalid, extension text is out of scope',
          ),
        ]),
      );
    });

    test('en, United States', () {
      expectMatchesGolden(
        'phone_en',
        _phoneGolden(FombokLocale.en, const [
          ('(415) 555-2671', 'valid, California, area code 415'),
          ('415-555-2671', 'valid, dashes'),
          ('4155552671', 'valid, raw digits'),
          ('+1 415 555 2671', 'valid, international form'),
          ('+14155552671', 'valid, E.164'),
          (
            '1-415-555-2671',
            'valid, national prefix 1, as Americans dial long distance',
          ),
          (
            '4165550123',
            'DEFECT valid in the North American Numbering Plan, Canada; the metadata was pruned to the United States so only US area codes survive',
          ),
          (
            '+1 416 555 0123',
            'DEFECT valid, the same Canadian number in international form',
          ),
          ('2015550123', 'valid, the fixed line example of the metadata'),
          ('8002345678', 'valid, toll free 800'),
          ('415555267', 'invalid, nine digits'),
          ('1234567890', 'invalid, area code 123 is not assignable'),
          ('415-155-2671', 'invalid, exchange cannot start by 1'),
          ('+55 11 98765-4321', 'invalid, a Brazilian number'),
          (
            '020 7946 0958',
            'DEFECT valid, the en postal code rule accepts the United Kingdom, so a United Kingdom number is a coherent expectation; the en locale is the United States and has no UK metadata',
          ),
          ('', 'invalid, empty'),
          ('abc', 'invalid, letters'),
        ]),
      );
    });

    test('es', () {
      expectMatchesGolden(
        'phone_es',
        _phoneGolden(FombokLocale.es, const [
          ('612 34 56 78', 'valid mobile, starts by 6'),
          ('612345678', 'valid mobile, raw digits'),
          ('+34 612 34 56 78', 'valid mobile, international form'),
          ('0034612345678', 'valid mobile, international prefix 00'),
          ('912 345 678', 'valid fixed line, Madrid, starts by 9'),
          ('810 12 34 56', 'valid fixed line example of the metadata'),
          ('712 34 56 78', 'valid mobile, starts by 7'),
          ('61234567', 'invalid, eight digits'),
          (
            '512345678',
            'valid, 51x is a numbering range for company numbers (UAN), the metadata example is 511234567',
          ),
          ('599999999', 'invalid, 59 is not an assigned range'),
          ('+55 11 98765-4321', 'invalid, a Brazilian number'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('fr', () {
      expectMatchesGolden(
        'phone_fr',
        _phoneGolden(FombokLocale.fr, const [
          ('06 11 22 33 44', 'valid mobile, starts by 06'),
          ('0611223344', 'valid mobile, raw digits'),
          ('+33 6 11 22 33 44', 'valid mobile, international form'),
          ('0033611223344', 'valid mobile, international prefix 00'),
          ('01 42 68 53 00', 'valid fixed line, Ile-de-France, starts by 01'),
          ('0142685300', 'valid fixed line, raw digits'),
          ('09 12 34 56 78', 'valid voice over IP, starts by 09'),
          (
            '07 56 12 34 56',
            'valid mobile in the 07 range opened by Arcep in 2010',
          ),
          (
            '+33 7 56 12 34 56',
            'valid mobile in the 07 range, international form',
          ),
          (
            '07 11 22 33 44',
            'invalid, the 0711 block is not assigned by Arcep, which the metadata reflects',
          ),
          ('061122334', 'invalid, nine digits'),
          ('00 11 22 33 44', 'invalid, a number cannot start by 00'),
          ('+55 11 98765-4321', 'invalid, a Brazilian number'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('ja', () {
      expectMatchesGolden(
        'phone_ja',
        _phoneGolden(FombokLocale.ja, const [
          ('090-1234-5678', 'valid mobile, 090'),
          ('09012345678', 'valid mobile, raw digits'),
          ('+81 90 1234 5678', 'valid mobile, international form'),
          ('03-1234-5678', 'valid fixed line, Tokyo, area code 3'),
          ('0120-123-456', 'valid toll free, area code 120'),
          ('050-1234-5678', 'valid voice over IP, 050'),
          (
            '0901234567',
            'invalid, ten digits for a mobile, which needs eleven',
          ),
          ('01234567890', 'invalid, area code 01 does not exist'),
          ('+55 11 98765-4321', 'invalid, a Brazilian number'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('zh', () {
      expectMatchesGolden(
        'phone_zh',
        _phoneGolden(FombokLocale.zh, const [
          ('138 0013 8000', 'valid mobile, 11 digits'),
          ('13800138000', 'valid mobile, raw digits'),
          ('+86 138 0013 8000', 'valid mobile, international form'),
          ('010-12345678', 'valid fixed line, Beijing, area code 10'),
          (
            '21-12345678',
            'valid fixed line, Shanghai, area code 21 without the trunk 0',
          ),
          ('021-12345678', 'valid fixed line, Shanghai, with the trunk 0'),
          ('1380013800', 'invalid, ten digits'),
          ('23800138000', 'invalid, a mobile cannot start by 2'),
          ('95000', 'invalid, five digits'),
          ('+55 11 98765-4321', 'invalid, a Brazilian number'),
          ('', 'invalid, empty'),
        ]),
      );
    });
  });

  group('DDI and area code as separate fields', () {
    test('the country calling code of each locale', () {
      const expected = <FombokLocale, (String, String)>{
        FombokLocale.ptBr: ('55', '11'),
        FombokLocale.en: ('1', '415'),
        FombokLocale.es: ('34', '612'),
        FombokLocale.fr: ('33', '06'),
        FombokLocale.ja: ('81', '90'),
        FombokLocale.zh: ('86', '138'),
      };
      const numbers = <FombokLocale, String>{
        FombokLocale.ptBr: '(11) 98765-4321',
        FombokLocale.en: '(415) 555-2671',
        FombokLocale.es: '612 34 56 78',
        FombokLocale.fr: '06 11 22 33 44',
        FombokLocale.ja: '090-1234-5678',
        FombokLocale.zh: '138 0013 8000',
      };
      final rows = <String>[];
      for (final locale in FombokLocale.values) {
        final phone = FombokPhoneNumber.tryParse(
          numbers[locale]!,
          locale: locale,
        )!;
        final (ddi, area) = expected[locale]!;
        rows.add(
          goldenRow(
            locale.tag,
            'ddi=$ddi area=$area for ${numbers[locale]}',
            'ddi=${phone.countryCallingCode} ddiGetter=${phone.ddi} '
                'area=${phone.areaCode} ddd=${phone.ddd} '
                'nationalNumber=${phone.nationalNumber}',
          ),
        );
        expect(phone.countryCallingCode, ddi, reason: locale.tag);
        expect(phone.ddi, ddi, reason: locale.tag);
      }
      expectMatchesGolden(
        'phone_ddi_and_area',
        goldenFile(
          title: 'Country calling code and area code of one number per locale',
          columns: const ['locale', 'expected', 'actual'],
          rows: rows,
        ),
      );
    });

    test('the area code of several numbers per locale', () {
      const cases = <FombokLocale, List<(String, String)>>{
        FombokLocale.ptBr: [
          ('(11) 98765-4321', 'area 11, DDD of Sao Paulo'),
          ('(85) 98765-4321', 'area 85, DDD of Fortaleza'),
          ('(61) 3456-7890', 'area 61, DDD of Brasilia'),
          ('800 123 456', 'area 800, a toll free number has no DDD'),
        ],
        FombokLocale.en: [
          ('(415) 555-2671', 'area 415, California'),
          ('(212) 555-1234', 'area 212, New York'),
          ('(800) 555-2671', 'area 800, toll free'),
        ],
        FombokLocale.es: [
          ('612 34 56 78', 'area 612, mobile prefix'),
          ('912 345 678', 'area 912, fixed line of Madrid'),
          ('800 123 456', 'area 800, toll free prefix'),
        ],
        FombokLocale.fr: [
          (
            '06 11 22 33 44',
            'area 06, the two digit zone of the national numbering plan',
          ),
          (
            '01 42 68 53 00',
            'area 01, the two digit zone of the national numbering plan',
          ),
          (
            '04 11 22 33 44',
            'area 04, the two digit zone of the national numbering plan',
          ),
          (
            '05 11 22 33 44',
            'area 05, the two digit zone of the national numbering plan',
          ),
          (
            '09 12 34 56 78',
            'area 09, the two digit zone of the national numbering plan',
          ),
        ],
        FombokLocale.ja: [
          ('03-1234-5678', 'area 3, Tokyo, the area code without the trunk 0'),
          ('090-1234-5678', 'area 90, mobile prefix without the trunk 0'),
          ('0120-123-456', 'area 120, toll free without the trunk 0'),
        ],
        FombokLocale.zh: [
          ('138 0013 8000', 'area 138, mobile prefix'),
          ('010-12345678', 'area 10, Beijing, without the trunk 0'),
          ('21-12345678', 'area 21, Shanghai, without the trunk 0'),
        ],
      };
      for (final entry in cases.entries) {
        expectMatchesGolden(
          'phone_area_${_snakeCase(entry.key.name)}',
          goldenFile(
            title:
                'Area code of ${entry.key.tag}, derived from the national formatting pattern of the metadata',
            columns: const [
              'number',
              'expected',
              'areaCode / ddd / nationalNumber',
            ],
            rows: [
              for (final (number, expected) in entry.value)
                goldenRow(
                  number,
                  expected,
                  outcome(() {
                    final phone = FombokPhoneNumber.tryParse(
                      number,
                      locale: entry.key,
                    );
                    return phone == null
                        ? 'null'
                        : 'areaCode=${phone.areaCode} ddd=${phone.ddd} nationalNumber=${phone.nationalNumber}';
                  }),
                ),
            ],
          ),
        );
      }
    });
  });

  group('AsYouType golden per locale', () {
    test('national numbers, one digit at a time', () {
      const cases = <FombokLocale, List<(String, String)>>{
        FombokLocale.ptBr: [
          ('11987654321', '1, (11), (11) 9 and so on up to (11) 98765-4321'),
          ('1134567890', 'landline, (11) 3456-7890'),
        ],
        FombokLocale.en: [
          (
            '4155552671',
            '4, (41, (415), (415) 5 and so on up to (415) 555-2671',
          ),
          ('2125551234', 'New York, (212) 555-1234'),
        ],
        FombokLocale.es: [
          ('612345678', '6, 61, 612, 612 3 and so on up to 612 34 56 78'),
          ('912345678', 'Madrid, 912 34 56 78'),
        ],
        FombokLocale.fr: [
          ('0611223344', '0, 06, 06 1 and so on up to 06 11 22 33 44'),
          (
            '0142685300',
            'fixed line, 0, 1, 01 4 and so on up to 01 42 68 53 00',
          ),
          ('0756123456', 'mobile in the 07 range, 07 56 12 34 56'),
        ],
        FombokLocale.ja: [
          ('09012345678', '0, 09, 090, 090-1 and so on up to 090-1234-5678'),
          ('0312345678', 'Tokyo fixed line, 03-1234-5678'),
        ],
        FombokLocale.zh: [
          ('13800138000', '1, 13, 138, 138 0 and so on up to 138 0013 8000'),
          ('1012345678', 'Beijing fixed line, 010 1234 5678'),
        ],
      };
      for (final entry in cases.entries) {
        expectMatchesGolden(
          'phone_as_you_type_${_snakeCase(entry.key.name)}',
          _asYouTypeGolden(entry.key, entry.value),
        );
      }
    });

    test('international numbers, one digit at a time', () {
      const cases = <FombokLocale, List<(String, String)>>{
        FombokLocale.ptBr: [
          (
            '+5511987654321',
            '+, +5, +55, +55 1 and so on up to +55 11 98765-4321',
          ),
          ('+55', 'the calling code alone is shown as +55'),
        ],
        FombokLocale.en: [
          ('+14155552671', '+, +1, +1 4 and so on up to +1 415-555-2671'),
          ('+1', 'the calling code alone is shown as +1'),
        ],
        FombokLocale.es: [
          (
            '+34612345678',
            '+, +3, +34, +34 6 and so on up to +34 612 34 56 78',
          ),
        ],
        FombokLocale.fr: [
          (
            '+33611223344',
            '+, +3, +33, +33 6 and so on up to +33 6 11 22 33 44',
          ),
        ],
        FombokLocale.ja: [
          (
            '+819012345678',
            '+, +8, +81, +81 9 and so on up to +81 90-1234-5678',
          ),
        ],
        FombokLocale.zh: [
          (
            '+8613800138000',
            '+, +8, +86, +86 1 and so on up to +86 138 0013 8000',
          ),
        ],
      };
      for (final entry in cases.entries) {
        expectMatchesGolden(
          'phone_as_you_type_international_${_snakeCase(entry.key.name)}',
          _asYouTypeGolden(entry.key, entry.value),
        );
      }
    });

    test(
      'the digits typed are never lost and never changed, in any locale',
      () {
        const typed = <FombokLocale, String>{
          FombokLocale.ptBr: '11987654321',
          FombokLocale.en: '4155552671',
          FombokLocale.es: '612345678',
          FombokLocale.fr: '0611223344',
          FombokLocale.ja: '09012345678',
          FombokLocale.zh: '13800138000',
        };
        for (final entry in typed.entries) {
          var text = '';
          for (final digit in entry.value.split('')) {
            text += digit;
            final formatted = FombokPhoneNumber.formatAsYouType(
              text,
              locale: entry.key,
            );
            expect(
              formatted.replaceAll(RegExp(r'\D'), ''),
              text,
              reason: '${entry.key.tag}: typed "$text" became "$formatted"',
            );
            expect(
              formatted,
              isNot(anyOf(endsWith(' '), endsWith('-'))),
              reason: '${entry.key.tag}: "$formatted" ends with a separator',
            );
          }
        }
      },
    );

    test('formatting the formatted text again changes nothing', () {
      const formatted = <FombokLocale, String>{
        FombokLocale.ptBr: '(11) 98765-4321',
        FombokLocale.en: '(415) 555-2671',
        FombokLocale.es: '612 34 56 78',
        FombokLocale.fr: '06 11 22 33 44',
        FombokLocale.ja: '090-1234-5678',
        FombokLocale.zh: '138 0013 8000',
      };
      for (final entry in formatted.entries) {
        expect(
          FombokPhoneNumber.formatAsYouType(entry.value, locale: entry.key),
          entry.value,
          reason: entry.key.tag,
        );
      }
    });

    test('the mask is the same function as the AsYouType format', () {
      for (final locale in FombokLocale.values) {
        for (final partial in ['', '1', '11', '119', '11987', '(11) 987']) {
          expect(
            FombokPhoneNumber.mask(partial, locale: locale),
            FombokPhoneNumber.formatAsYouType(partial, locale: locale),
            reason: '${locale.tag} "$partial"',
          );
        }
      }
    });

    test('the empty input is the empty text, in every locale', () {
      for (final locale in FombokLocale.values) {
        expect(FombokPhoneNumber.formatAsYouType('', locale: locale), '');
        expect(FombokPhoneNumber.tryParse('', locale: locale), isNull);
        expect(FombokPhoneNumber.isValid('', locale: locale), isFalse);
      }
    });
  });

  group('value semantics', () {
    test('two parses of the same number are equal and hash alike', () {
      final a = FombokPhoneNumber.tryParse(
        '11987654321',
        locale: FombokLocale.ptBr,
      )!;
      final b = FombokPhoneNumber.tryParse(
        '+55 (11) 98765-4321',
        locale: FombokLocale.ptBr,
      )!;

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), '+55 11 98765-4321');
      expect(a.nationalNumber, '11987654321');
    });

    test('the same digits in two locales are different values', () {
      final br = FombokPhoneNumber.tryParse(
        '11987654321',
        locale: FombokLocale.ptBr,
      )!;
      final us = FombokPhoneNumber.tryParse(
        '11987654321',
        locale: FombokLocale.en,
      );

      expect(us, isNull);
      expect(br.locale, FombokLocale.ptBr);
    });

    test('the value object cites its source', () {
      expect(FombokPhoneNumber.source, contains('libphonenumber'));
      expect(FombokPhoneNumber.source, contains('Apache 2.0'));
    });
  });
}

String _snakeCase(String name) => name.replaceAllMapped(
  RegExp(r'([A-Z])'),
  (match) => '_${match[1]!.toLowerCase()}',
);
