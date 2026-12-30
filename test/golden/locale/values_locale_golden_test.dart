/// Golden tests of the postal code, the global email validator and the date
/// only type, per locale (decisions 0030 and 0032).
///
/// Every expected value comes from the official rule cited by the code and
/// was confirmed on 2026-12-30:
///
/// - CEP (pt-BR): Correios, eight digits, written NNNNN-NNN, range 01000-000
///   to 99999-999; the first five digits are never 00000 and 00000-000 does
///   not exist.
/// - ZIP and UK postcode (en): USPS Publication 28, ZIP NNNNN or ZIP+4
///   NNNNN-NNNN; Royal Mail / BS 7666, outward and inward code. The `en`
///   locale of decision 0030 is the United States, so a UK postcode is an
///   extra acceptance of this package, and the Irish Eircode is not part of
///   the rule.
/// - Codigo Postal (es): Correos, five digits, province code 01 to 52, where
///   51 is Ceuta and 52 is Melilla.
/// - Code postal (fr): La Poste, five digits, department 01 to 95 and the
///   overseas departments 97x and 98x.
/// - Postal code (ja): Japan Post, seven digits written NNN-NNNN.
/// - Postal code (zh): China Post, six digits, first digit 1 to 8.
/// - Email: RFC 5321 section 4.5.3.1, RFC 5322 section 3.4.1 and the WHATWG
///   HTML Living Standard email production, and decision 0032: one at sign,
///   allowed local part, a domain with at least one dot, no consecutive
///   dots, standard length limits, format only.
/// - Date: the default pattern of each locale in CLDR (dd/MM/yyyy for
///   pt-BR, es and fr, MM/dd/yyyy for en-US, yyyy/MM/dd for ja,
///   yyyy-MM-dd for zh-CN) and the Gregorian calendar for leap years.
///
/// Rows whose expected column starts with `DEFECT` record a known divergence
/// between the implementation and the rule cited by its own documentation.
/// The column states what the rule says, the last column states what the code
/// does today, so the golden pins the current behaviour and makes the fix
/// visible as a diff. They are listed in
/// `fombok_locale_known_defects_test.dart` as skipped acceptance tests and
/// reported to the owner of the code.
@Tags(['locale-golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

import '../../support/locale_golden.dart';

const List<String> _columns = [
  'input',
  'expected by the official rule',
  'isValid / format / mask',
];

/// `ptBr` becomes `pt_br`, the name every golden of this folder uses.
String _snakeCase(String name) => name.replaceAllMapped(
  RegExp(r'([A-Z])'),
  (match) => '_${match[1]!.toLowerCase()}',
);

String _postal(FombokLocale locale, String input) {
  return 'valid=${FombokPostalCodeValue.isValid(input, locale)} '
      'format="${FombokPostalCodeValue.format(input, locale)}" '
      'mask="${FombokPostalCodeValue.mask(input, locale)}"';
}

String _postalGolden(FombokLocale locale, List<(String, String)> cases) {
  return goldenFile(
    title:
        'Postal code of ${locale.tag} (${FombokPostalCodeValue.sourceFor(locale)})',
    columns: _columns,
    rows: [
      for (final (input, expected) in cases)
        goldenRow(input, expected, outcome(() => _postal(locale, input))),
    ],
  );
}

void main() {
  group('postal code golden per locale', () {
    test('pt-BR, CEP', () {
      expectMatchesGolden(
        'postal_code_pt_br',
        _postalGolden(FombokLocale.ptBr, const [
          ('01310-100', 'valid, Sao Paulo, masked'),
          ('01310100', 'valid, unmasked'),
          ('01000-000', 'valid, first CEP of Sao Paulo starts with zero'),
          ('99999-999', 'valid, highest CEP range'),
          ('01310 100', 'valid, space as separator'),
          (
            '0131-0100',
            'DEFECT invalid, a CEP is NNNNN-NNN, the hyphen is in the wrong place and the text is not eight digits',
          ),
          ('01310-10', 'invalid, seven digits'),
          ('01310-1000', 'invalid, nine digits'),
          ('00000-000', 'invalid, 00000-000 does not exist'),
          ('00000000', 'invalid, 00000-000 does not exist'),
          (
            '00001-000',
            'DEFECT invalid, the CEP range of the Correios starts at 01000-000',
          ),
          ('01310-abc', 'invalid, letters'),
          ('01310abc100', 'DEFECT invalid, letters inside'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('en, ZIP and UK postcode', () {
      expectMatchesGolden(
        'postal_code_en',
        _postalGolden(FombokLocale.en, const [
          ('94107', 'valid, US ZIP, Seattle'),
          ('94107-1234', 'valid, US ZIP+4 with hyphen'),
          ('00501', 'valid, lowest US ZIP in use'),
          ('99950', 'valid, highest US ZIP in use'),
          ('941071234', 'invalid, ZIP+4 must carry the hyphen'),
          ('9410', 'invalid, four digits'),
          ('94107-123', 'invalid, ZIP+3'),
          ('94107-12345', 'invalid, ZIP+5'),
          ('94107abc', 'invalid, letters'),
          ('SW1A 1AA', 'valid, UK postcode, Buckingham Palace'),
          ('sw1a1aa', 'valid, lowercase, without space'),
          ('EC1A 1BB', 'valid, UK postcode, inward code starts with a letter'),
          ('W1A 0AX', 'valid, UK postcode'),
          ('M1 1AE', 'valid, UK postcode, single character outward code'),
          ('B33 8TH', 'valid, UK postcode'),
          ('CR2 6XH', 'valid, UK postcode, letter digit'),
          ('DN55 1PT', 'valid, UK postcode, letter digit digit'),
          ('GIR 0AA', 'valid, special UK postcode'),
          (
            'AA1A 1AA',
            'valid, UK postcode, AA9A 9AA with A in the fourth position',
          ),
          (
            'EC1M 1AA',
            'valid, UK postcode, M is allowed in the fourth position',
          ),
          (
            'ZZ1 1ZZ',
            'invalid, UK postcode, Z is not allowed in the second position nor in the unit',
          ),
          (
            'EC1C 1AA',
            'DEFECT invalid, C is not allowed in the fourth position of a UK postcode',
          ),
          ('M1 1AC', 'invalid, C is not allowed in the unit of a UK postcode'),
          (
            'BT1 1AA',
            'DEFECT valid, Northern Ireland postcode of the UK, BT is an area of the United Kingdom',
          ),
          ('D02 X285', 'invalid, Irish Eircode is not in the rule'),
          ('ABCDE', 'invalid, not a postcode'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('es, Codigo Postal', () {
      expectMatchesGolden(
        'postal_code_es',
        _postalGolden(FombokLocale.es, const [
          ('28001', 'valid, Madrid, province 28'),
          ('01001', 'valid, Alava, province 01'),
          ('52001', 'valid, Melilla, province 52'),
          ('51001', 'valid, Ceuta, province 51'),
          ('08001', 'valid, Barcelona, province 08'),
          ('53001', 'invalid, province 53 does not exist'),
          ('00001', 'invalid, province 00 does not exist'),
          ('28-001', 'valid, separator ignored'),
          ('28 001', 'valid, separator ignored'),
          ('2800', 'invalid, four digits'),
          ('280010', 'invalid, six digits'),
          ('28001a', 'invalid, letter'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('fr, code postal', () {
      expectMatchesGolden(
        'postal_code_fr',
        _postalGolden(FombokLocale.fr, const [
          ('75001', 'valid, Paris, department 75'),
          ('01000', 'valid, Ain, department 01'),
          ('20000', 'valid, Corse, department 20'),
          ('20100', 'valid, Corse-du-Sud, department 2A'),
          ('95999', 'valid, Val-d Oise, department 95'),
          ('97400', 'valid, Reunion, overseas 974'),
          ('97600', 'valid, Mayotte, overseas 976'),
          ('98000', 'valid, Monaco, served by La Poste, 98x'),
          (
            '98800',
            'DEFECT valid, New Caledonia has the postal code 98800 served by La Poste, department 988',
          ),
          ('98700', 'valid, French Polynesia, 987'),
          (
            '98400',
            'invalid, no overseas collectivity uses 984 in this list, tolerance of the format rule only',
          ),
          ('00100', 'invalid, department 00 does not exist'),
          (
            '96200',
            'invalid, department 96 does not exist in metropolitan France',
          ),
          (
            '99000',
            'invalid, 99 is reserved for military and has no public delivery',
          ),
          ('7500', 'invalid, four digits'),
          ('750010', 'invalid, six digits'),
          ('75-001', 'valid, separator ignored'),
          ('75001a', 'invalid, letter'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('ja, postal code', () {
      expectMatchesGolden(
        'postal_code_ja',
        _postalGolden(FombokLocale.ja, const [
          ('100-0001', 'valid, Chiyoda, Tokyo, masked'),
          ('1000001', 'valid, unmasked'),
          ('060-0001', 'valid, Sapporo, leading zero'),
          ('〒100-0001', 'valid, postal mark ignored'),
          ('100-001', 'invalid, six digits'),
          ('100-00011', 'invalid, eight digits'),
          (
            '1234-567',
            'DEFECT invalid, seven digits with the hyphen in the wrong place',
          ),
          ('100abc0001', 'DEFECT invalid, letters inside'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('zh, postal code', () {
      expectMatchesGolden(
        'postal_code_zh',
        _postalGolden(FombokLocale.zh, const [
          ('100000', 'valid, Beijing, first digit 1'),
          ('200000', 'valid, Shanghai, first digit 2'),
          ('610000', 'valid, Chengdu, first digit 6'),
          ('810000', 'valid, Xining, first digit 8'),
          ('100 000', 'valid, separator ignored'),
          ('100-000', 'valid, separator ignored'),
          ('010000', 'invalid, first digit cannot be 0'),
          ('900000', 'invalid, first digit cannot be 9'),
          ('000000', 'invalid, first digit cannot be 0'),
          ('10000', 'invalid, five digits'),
          ('1000000', 'invalid, seven digits'),
          ('1abc00000', 'DEFECT invalid, letters inside'),
          ('', 'invalid, empty'),
        ]),
      );
    });

    test('the typing mask of each locale, one character at a time', () {
      const typed = <FombokLocale, String>{
        FombokLocale.ptBr: '01310100',
        FombokLocale.en: '941071234',
        FombokLocale.es: '28001',
        FombokLocale.fr: '75001',
        FombokLocale.ja: '1000001',
        FombokLocale.zh: '100000',
      };
      const british = 'SW1A1AA';
      final rows = <String>[];
      for (final entry in typed.entries) {
        var text = '';
        final steps = <String>[];
        for (final char in entry.value.split('')) {
          text += char;
          steps.add(FombokPostalCodeValue.mask(text, entry.key));
        }
        rows.add(
          goldenRow(
            entry.key.tag,
            'mask after each character',
            steps.join(' > '),
          ),
        );
      }
      var text = '';
      final steps = <String>[];
      for (final char in british.split('')) {
        text += char;
        steps.add(FombokPostalCodeValue.mask(text, FombokLocale.en));
      }
      rows.add(
        goldenRow('en UK', 'mask after each character', steps.join(' > ')),
      );
      expectMatchesGolden(
        'postal_code_masks',
        goldenFile(
          title: 'Postal code typing mask, one character at a time',
          columns: const ['locale', 'what', 'mask after each character'],
          rows: rows,
        ),
      );
    });

    test('every locale cites a source and rejects the empty text', () {
      for (final locale in FombokLocale.values) {
        expect(FombokPostalCodeValue.sourceFor(locale), isNotEmpty);
        expect(
          FombokPostalCodeValue.isValid('', locale),
          isFalse,
          reason: locale.tag,
        );
        expect(
          FombokPostalCodeValue.isValid('   ', locale),
          isFalse,
          reason: locale.tag,
        );
      }
      // The same rules as plain assertions, so a regression fails loudly and
      // not only as a golden diff.
      bool valid(String input, FombokLocale locale) =>
          FombokPostalCodeValue.isValid(input, locale);
      expect(valid('01310-100', FombokLocale.ptBr), isTrue);
      expect(valid('00000-000', FombokLocale.ptBr), isFalse);
      expect(valid('94107-1234', FombokLocale.en), isTrue);
      expect(valid('941071234', FombokLocale.en), isFalse);
      expect(valid('SW1A 1AA', FombokLocale.en), isTrue);
      expect(valid('28001', FombokLocale.es), isTrue);
      expect(valid('53001', FombokLocale.es), isFalse);
      expect(valid('75001', FombokLocale.fr), isTrue);
      expect(valid('96200', FombokLocale.fr), isFalse);
      expect(valid('100-0001', FombokLocale.ja), isTrue);
      expect(valid('100-001', FombokLocale.ja), isFalse);
      expect(valid('100000', FombokLocale.zh), isTrue);
      expect(valid('010000', FombokLocale.zh), isFalse);
      expect(valid('900000', FombokLocale.zh), isFalse);
    });
  });

  group('email golden, one global rule', () {
    test('valid and invalid addresses', () {
      const local64 =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const local65 =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final label63 = 'b' * 63;
      final label64 = 'b' * 64;
      final cases = <(String, String)>[
        ('ada@example.com', 'valid, plain address'),
        (
          'ada.lovelace@example.co.uk',
          'valid, dots in the local part, three labels',
        ),
        ('ada+tag@example.com', 'valid, plus sign of the WHATWG production'),
        ('o_hara-1@example.com', 'valid, underscore and hyphen'),
        ("o'hara@example.com", 'valid, apostrophe of the WHATWG production'),
        ('ADA@EXAMPLE.COM', 'valid, case does not matter'),
        (' ada@example.com ', 'valid, surrounding blanks are trimmed'),
        ('$local64@example.com', 'valid, local part of exactly 64 characters'),
        ('ada@$label63.com', 'valid, label of exactly 63 characters'),
        ('a@b.c', 'valid, short domain with a dot'),
        ('', 'invalid, empty'),
        ('   ', 'invalid, blanks only'),
        ('ada', 'invalid, no at sign'),
        ('ada@localhost', 'invalid, domain without a dot, decision 0032'),
        ('ada@@example.com', 'invalid, two at signs'),
        ('@example.com', 'invalid, empty local part'),
        ('ada@', 'invalid, empty domain'),
        ('.ada@example.com', 'invalid, local part starts with a dot'),
        ('ada.@example.com', 'invalid, local part ends with a dot'),
        ('ada..lovelace@example.com', 'invalid, consecutive dots'),
        ('ada@exa..mple.com', 'invalid, consecutive dots in the domain'),
        ('ada@.example.com', 'invalid, domain starts with a dot'),
        ('ada@example.com.', 'invalid, domain ends with a dot'),
        ('ada@-example.com', 'invalid, label starts with a hyphen'),
        ('ada@example-.com', 'invalid, label ends with a hyphen'),
        ('ada@example.123', 'invalid, top level domain all digits'),
        ('ada@127.0.0.1', 'invalid, numeric top level domain'),
        ('ada lovelace@example.com', 'invalid, space in the local part'),
        ('ada@example .com', 'invalid, space in the domain'),
        ('$local65@example.com', 'invalid, local part of 65 characters'),
        ('ada@$label64.com', 'invalid, label of 64 characters'),
        (
          'áda@example.com',
          'invalid outside ASCII, no internationalisation in the rule',
        ),
        (
          '用户@例子.中国',
          'invalid outside ASCII, no internationalisation in the rule',
        ),
        (
          'ada@例子.中国',
          'invalid outside ASCII, no internationalisation in the rule',
        ),
        (
          '"ada lovelace"@example.com',
          'invalid, quoted local part is out of scope of decision 0032',
        ),
        ('ada@[127.0.0.1]', 'invalid, address literal is out of scope'),
      ];
      expectMatchesGolden(
        'email',
        goldenFile(
          title: 'FombokEmailValidator, format only, one rule for every locale',
          columns: const [
            'input',
            'expected by RFC 5321, 5322, WHATWG and decision 0032',
            'isValid',
          ],
          rows: [
            for (final (input, expected) in cases)
              goldenRow(
                input.length > 40
                    ? '${input.substring(0, 12)}...${input.substring(input.length - 12)} (${input.length} chars)'
                    : input,
                expected,
                '${outcome(() => '${FombokEmailValidator.isValid(input)}')} (length ${input.trim().length})',
              ),
          ],
        ),
      );
    });

    test('the total length limit of 254 characters', () {
      // 64 + 1 + 63 + 1 + 63 + 1 + 61 = 254, and one more is 255.
      final local = 'a' * 64;
      final label = 'b' * 63;
      final last61 = 'c' * 61;
      final last62 = 'c' * 62;
      final atLimit = '$local@$label.$label.$last61';
      final overLimit = '$local@$label.$label.$last62';

      expect(atLimit, hasLength(254));
      expect(overLimit, hasLength(255));
      expect(FombokEmailValidator.isValid(atLimit), isTrue);
      expect(FombokEmailValidator.isValid(overLimit), isFalse);
    });

    test('the validator cites its source', () {
      expect(FombokEmailValidator.source, contains('RFC 5321'));
      expect(FombokEmailValidator.source, contains('RFC 5322'));
      expect(FombokEmailValidator.source, contains('WHATWG'));
    });
  });

  group('date golden per locale', () {
    test('parse and format of the same day in every locale', () {
      const day = FombokDateOnly(2026, 3, 4);
      final rows = <String>[];
      for (final locale in FombokLocale.values) {
        final shown = day.format(locale);
        final back = FombokDateOnly.tryParse(shown, locale);
        rows.add(
          goldenRow(
            locale.tag,
            'pattern ${locale.datePattern}, format then parse gives the same day',
            'format="$shown" parse=${back == null ? 'null' : '$back'} equal=${back == day}',
          ),
        );
      }
      expectMatchesGolden(
        'date_round_trip',
        goldenFile(
          title: 'FombokDateOnly, format and parse of 2026-03-04 per locale',
          columns: const ['locale', 'expected', 'actual'],
          rows: rows,
        ),
      );
    });

    test('valid and invalid dates of every locale', () {
      const cases = <FombokLocale, List<(String, String)>>{
        FombokLocale.ptBr: [
          ('31/12/2026', 'valid, day first'),
          ('04/03/2026', 'valid, 4 March'),
          ('29/02/2024', 'valid, leap year divisible by 4'),
          ('29/02/2000', 'valid, leap year divisible by 400'),
          ('29/02/2023', 'invalid, not a leap year'),
          ('29/02/1900', 'invalid, divisible by 100 and not by 400'),
          ('31/04/2026', 'invalid, April has 30 days'),
          ('00/01/2026', 'invalid, day zero'),
          ('32/01/2026', 'invalid, day 32'),
          ('13/13/2026', 'invalid, month 13'),
          ('2026-12-31', 'valid, ISO-8601 is accepted by every locale'),
          ('31-12-2026', 'invalid, separator is not the locale one'),
          ('31.12.2026', 'invalid, separator is not the locale one'),
          ('3/4/2026', 'valid, single digit day and month'),
          ('03/04/26', 'invalid, two digit year'),
          ('', 'invalid, empty'),
          ('abc', 'invalid, not a date'),
        ],
        FombokLocale.en: [
          ('12/31/2026', 'valid, month first'),
          ('03/04/2026', 'valid, 4 March'),
          ('13/01/2026', 'invalid, month 13'),
          ('2026-12-31', 'valid, ISO-8601 is accepted'),
          ('31/12/2026', 'invalid, day 31 as a month'),
        ],
        FombokLocale.es: [
          ('31/12/2026', 'valid, day first'),
          ('2026-12-31', 'valid, ISO-8601 is accepted'),
          ('29/02/2026', 'invalid, not a leap year'),
        ],
        FombokLocale.fr: [
          ('31/12/2026', 'valid, day first'),
          ('2026-12-31', 'valid, ISO-8601 is accepted'),
          ('31/06/2026', 'invalid, June has 30 days'),
        ],
        FombokLocale.ja: [
          ('2026/12/31', 'valid, year first with slashes'),
          ('2026-12-31', 'valid, ISO-8601 is accepted'),
          ('2026/1/5', 'valid, single digit month and day'),
          ('31/12/2026', 'invalid, the Japanese pattern starts with the year'),
          ('2026/13/01', 'invalid, month 13'),
        ],
        FombokLocale.zh: [
          ('2026-12-31', 'valid, year first with hyphens, the pattern itself'),
          ('2026/12/31', 'invalid, separator is a hyphen in zh'),
          ('2026-02-29', 'invalid, not a leap year'),
          ('2024-02-29', 'valid, leap year'),
          ('2026-13-01', 'invalid, month 13'),
          ('31/12/2026', 'invalid, the Chinese pattern starts with the year'),
        ],
      };
      for (final entry in cases.entries) {
        expectMatchesGolden(
          'date_${_snakeCase(entry.key.name)}',
          goldenFile(
            title:
                'FombokDateOnly.tryParse and format for ${entry.key.tag}, pattern ${entry.key.datePattern}',
            columns: const [
              'input',
              'expected by the calendar and the locale pattern',
              'parse / format / toString',
            ],
            rows: [
              for (final (input, expected) in entry.value)
                goldenRow(
                  input,
                  expected,
                  outcome(() {
                    final parsed = FombokDateOnly.tryParse(input, entry.key);
                    return parsed == null
                        ? 'parse=null'
                        : 'parse="${parsed.format(entry.key)}" iso=$parsed valid=${parsed.isValid}';
                  }),
                ),
            ],
          ),
        );
      }
    });

    test('the typing mask of each locale, one digit at a time', () {
      final rows = <String>[];
      for (final locale in FombokLocale.values) {
        var typed = '';
        final steps = <String>[];
        for (final digit in '31122026'.split('')) {
          typed += digit;
          steps.add(FombokDateOnly.mask(typed, locale));
        }
        rows.add(
          goldenRow(
            locale.tag,
            'pattern ${locale.datePattern}',
            steps.join(' > '),
          ),
        );
      }
      expectMatchesGolden(
        'date_masks',
        goldenFile(
          title: 'FombokDateOnly.mask, one digit at a time, same eight digits',
          columns: const ['locale', 'expected', 'mask after each digit'],
          rows: rows,
        ),
      );
    });

    test('the calendar rules of the constructor and of isValid', () {
      final rows = <String>[];
      const samples = <(int, int, int, String)>[
        (2026, 12, 31, 'valid, last day of the year'),
        (2024, 2, 29, 'valid, leap year'),
        (2023, 2, 29, 'invalid, not a leap year'),
        (1900, 2, 29, 'invalid, century not divisible by 400'),
        (2000, 2, 29, 'valid, century divisible by 400'),
        (2026, 4, 31, 'invalid, April has 30 days'),
        (2026, 13, 1, 'invalid, month 13'),
        (2026, 0, 1, 'invalid, month 0'),
        (2026, 1, 0, 'invalid, day 0'),
        (0, 1, 1, 'invalid, year 0'),
        (9999, 12, 31, 'valid, highest year'),
        (1, 1, 1, 'valid, lowest year'),
      ];
      for (final (year, month, day, expected) in samples) {
        final date = FombokDateOnly(year, month, day);
        rows.add(
          goldenRow(
            '$year-$month-$day',
            expected,
            'isValid=${date.isValid} iso=$date',
          ),
        );
      }
      expectMatchesGolden(
        'date_calendar',
        goldenFile(
          title: 'FombokDateOnly constructor and isValid, Gregorian calendar',
          columns: const ['year-month-day', 'expected', 'actual'],
          rows: rows,
        ),
      );
    });
  });
}
