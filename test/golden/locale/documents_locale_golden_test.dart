/// Golden tests of the national document value objects, valid and invalid cases
/// of every document of decision 0030 (CPF, numeric and alphanumeric CNPJ,
/// SSN, EIN, DNI, NIE, SIREN, SIRET, Japanese corporate number and Chinese
/// unified social credit code), plus the registry of documents per locale.
///
/// Every expected value was derived from the official rule cited by the
/// validator itself (`FombokCpf.source` and so on) and computed independently,
/// never copied from the implementation. Sources consulted on 2026-12-30:
///
/// - CPF and CNPJ: Receita Federal do Brasil, "CNPJ alfanumerico, perguntas
///   e respostas" (https://www.gov.br/receitafederal/pt-br/centrais-de-conteudo/publicacoes/perguntas-e-respostas/cnpj/cnpj-alfanumerico.pdf),
///   questions 2, 14 and 23, and the modulo 11 rule of the CPF. The FAQ itself
///   carries the worked example 12.ABC.345/01DE-35 and the examples
///   AA.345.678/000A-29 and 12.345.678/000A-08; its first example of question
///   23, AA345678/0003-29, does not satisfy its own algorithm (the check
///   digits of AA345678/0003 are 86) and is therefore not used as valid here.
/// - SSN: Social Security Administration, POMS RM 10201.035 "Invalid Social
///   Security Numbers" (https://secure.ssa.gov/poms.nsf/links/0110201035):
///   area 000, 666 or 900 series, group 00, serial 0000.
/// - EIN: IRS, "Valid EINs"
///   (https://www.irs.gov/businesses/small-businesses-self-employed/how-eins-are-assigned-and-valid-ein-prefixes),
///   reviewed 2026-11-04, 83 assigned prefixes.
/// - DNI and NIE: Ministerio del Interior (Spain), control letter modulo 23
///   over TRWAGMYFPDXBNJZSQVHLCKE, X, Y and Z replaced by 0, 1 and 2.
/// - SIREN and SIRET: INSEE, "Identifiants economiques: SIREN, NIC et SIRET"
///   (https://xml.insee.fr/schema/siret.html), section 8, Luhn key. The same
///   page gives 422260208 and 42226020800026 as examples, and the SIRENE
///   documentation keeps the La Poste exception.
/// - Corporate number: National Tax Agency of Japan, check digit
///   9 - (sum of weighted digits mod 9), weight 1 for odd and 2 for even
///   positions counted from the rightmost base digit.
/// - Unified social credit code: GB 32100-2015, 31 character alphabet without
///   I, O, S, V and Z, weights 1, 3, 9, 27, 19, 26, 16, 17, 20, 29, 25, 13,
///   8, 24, 10, 30, 28, check character (31 - sum mod 31) mod 31.
///
/// Every row matches the source cited by the implementation; the defects once
/// recorded here as `DEFECT` rows were corrected and their acceptance tests in
/// `fombok_locale_known_defects_test.dart` are unskipped.
///
/// Run `flutter test --update-goldens --tags=locale-golden` to rewrite the
/// committed text after a reviewed change.
@Tags(['locale-golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

import '../../support/locale_golden.dart';

const List<String> _columns = [
  'input',
  'expected by the official rule',
  'isValid / format / mask / tryParse',
];

/// Runs a document through its own class, so the golden also records the
/// canonical value of `tryParse` and the `formatted` getter.
String _runTyped(
  String title,
  List<(String, String, String Function(String))> cases,
) {
  final rows = <String>[];
  for (final (input, expected, describe) in cases) {
    rows.add(goldenRow(input, expected, outcome(() => describe(input))));
  }
  return goldenFile(title: title, columns: _columns, rows: rows);
}

void main() {
  const timeout = Timeout(Duration(minutes: 2));

  test('cpf golden, valid and invalid', () {
    final text = _runTyped('CPF, Receita Federal do Brasil, modulo 11', [
      ('529.982.247-25', 'valid, check digits 2 and 5', (s) => _describeCpf(s)),
      ('52998224725', 'valid, same digits unmasked', _describeCpf),
      ('111.444.777-35', 'valid, check digits 3 and 5', _describeCpf),
      ('01234567890', 'valid, leading zero kept', _describeCpf),
      ('000.000.001-91', 'valid, leading zeros kept', _describeCpf),
      (
        '10000002909',
        'valid, first check digit zero by remainder 10',
        _describeCpf,
      ),
      ('390.533.447-05', 'valid', _describeCpf),
      ('529.982.247-26', 'invalid, second check digit wrong', _describeCpf),
      ('529.982.247-15', 'invalid, first check digit wrong', _describeCpf),
      ('111.111.111-11', 'invalid, one repeated digit', _describeCpf),
      ('000.000.000-00', 'invalid, one repeated digit', _describeCpf),
      ('999.999.999-99', 'invalid, one repeated digit', _describeCpf),
      ('123.456.789-00', 'invalid, check digits are 0 and 9', _describeCpf),
      ('529.982.247-2', 'invalid, ten digits', _describeCpf),
      ('529.982.247-251', 'invalid, twelve digits', _describeCpf),
      ('', 'invalid, empty', _describeCpf),
      ('abcdefghijk', 'invalid, no digits', _describeCpf),
    ]);
    expectMatchesGolden('documents_cpf', text);
  }, timeout: timeout);

  test('cnpj golden, numeric and alphanumeric', () {
    final text = _runTyped(
      'CNPJ, Receita Federal do Brasil, numeric and alphanumeric of 2026',
      [
        (
          '11.222.333/0001-81',
          'valid, numeric, check digits 8 and 1',
          _describeCnpj,
        ),
        ('11222333000181', 'valid, numeric, unmasked', _describeCnpj),
        ('00.000.000/0001-91', 'valid, numeric, leading zeros', _describeCnpj),
        ('12.ABC.345/01DE-35', 'valid, FAQ worked example', _describeCnpj),
        (
          '12abc34501de35',
          'valid, lowercase accepted and upper cased',
          _describeCnpj,
        ),
        ('12ABC34501DE35', 'valid, unmasked alphanumeric', _describeCnpj),
        (
          'AA.345.678/000A-29',
          'valid, FAQ question 23 example 2',
          _describeCnpj,
        ),
        (
          '12.345.678/000A-08',
          'valid, FAQ question 23 example 3',
          _describeCnpj,
        ),
        (
          '12.ABC.345/01DE-36',
          'invalid, second check digit wrong',
          _describeCnpj,
        ),
        (
          '12.ABC.345/01DE-25',
          'invalid, first check digit wrong',
          _describeCnpj,
        ),
        (
          'AA.345.678/0003-29',
          'invalid, FAQ example 1 has wrong check digits, they are 86',
          _describeCnpj,
        ),
        ('AA.345.678/0003-86', 'valid, corrected FAQ example 1', _describeCnpj),
        (
          '00.000.000/E08G-12',
          'valid, leading zeros with letters in the branch',
          _describeCnpj,
        ),
        (
          '12.ABC.345/01DE-A5',
          'invalid, check digits are numeric only',
          _describeCnpj,
        ),
        ('12.ABC.345/01DE-3', 'invalid, thirteen characters', _describeCnpj),
        (
          '11.222.333/0001-80',
          'invalid, numeric, second check digit wrong',
          _describeCnpj,
        ),
        ('11.111.111/1111-11', 'invalid, one repeated digit', _describeCnpj),
        ('00.000.000/0000-00', 'invalid, one repeated digit', _describeCnpj),
        ('12 ABC 345 01DE 35', 'valid, separators ignored', _describeCnpj),
        ('', 'invalid, empty', _describeCnpj),
      ],
    );
    expectMatchesGolden('documents_cnpj', text);
  }, timeout: timeout);

  test('ssn golden, valid and invalid', () {
    final text = _runTyped(
      'SSN, Social Security Administration, structure only, no check digit',
      [
        ('401-01-0001', 'valid, area 401, group 01, serial 0001', _describeSsn),
        ('401010001', 'valid, unmasked', _describeSsn),
        ('123-54-6789', 'valid structurally', _describeSsn),
        ('665-01-0001', 'valid, area 665 is below 666', _describeSsn),
        ('668-01-0001', 'valid, area 668 is not 666', _describeSsn),
        (
          '899-99-9999',
          'valid, area 899 is the highest assignable',
          _describeSsn,
        ),
        (
          '001-01-0001',
          'valid, area 001 is the lowest assignable',
          _describeSsn,
        ),
        ('000-01-0001', 'invalid, area 000', _describeSsn),
        ('666-01-0001', 'invalid, area 666', _describeSsn),
        (
          '900-01-0001',
          'invalid, area in the 900 series (POMS RM 10201.035)',
          _describeSsn,
        ),
        ('999-99-9999', 'invalid, area in the 900 series', _describeSsn),
        ('401-00-0001', 'invalid, group 00', _describeSsn),
        ('401-01-0000', 'invalid, serial 0000', _describeSsn),
        ('078-05-1120', 'invalid, wallet sample', _describeSsn),
        ('123-45-6789', 'invalid, sample number', _describeSsn),
        ('111-11-1111', 'invalid, sample number', _describeSsn),
        ('333-33-3333', 'invalid, sample number', _describeSsn),
        ('219-09-9999', 'invalid, sample number', _describeSsn),
        ('987-65-4321', 'invalid, reserved range 987-65-432x', _describeSsn),
        ('899-01-000', 'invalid, eight digits', _describeSsn),
        ('899-01-00011', 'invalid, ten digits', _describeSsn),
        ('', 'invalid, empty', _describeSsn),
      ],
    );
    expectMatchesGolden('documents_ssn', text);
  }, timeout: timeout);

  test('ein golden, every prefix from 00 to 99', () {
    final cases = <(String, String, String Function(String))>[];
    const assignedByIrs = <int>{
      1,
      2,
      3,
      4,
      5,
      6,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      20,
      21,
      22,
      23,
      24,
      25,
      26,
      27,
      30,
      31,
      32,
      33,
      34,
      35,
      36,
      37,
      38,
      39,
      40,
      41,
      42,
      43,
      44,
      45,
      46,
      47,
      48,
      50,
      51,
      52,
      53,
      54,
      55,
      56,
      57,
      58,
      59,
      60,
      61,
      62,
      63,
      64,
      65,
      66,
      67,
      68,
      71,
      72,
      73,
      74,
      75,
      76,
      77,
      80,
      81,
      82,
      83,
      84,
      85,
      86,
      87,
      88,
      90,
      91,
      92,
      93,
      94,
      95,
      98,
      99,
    };
    for (var prefix = 0; prefix <= 99; prefix++) {
      final number = '${prefix.toString().padLeft(2, '0')}-1234567';
      final assigned = assignedByIrs.contains(prefix);
      cases.add((
        number,
        assigned
            ? 'valid, prefix ${prefix.toString().padLeft(2, '0')} is assigned by the IRS'
            : 'invalid, prefix ${prefix.toString().padLeft(2, '0')} is not assigned',
        _describeEin,
      ));
    }
    cases.addAll([
      ('12-345678', 'invalid, eight digits', _describeEin),
      ('12-34567890', 'invalid, ten digits', _describeEin),
      ('AB-1234567', 'invalid, letters', _describeEin),
      ('', 'invalid, empty', _describeEin),
    ]);
    expect(assignedByIrs, hasLength(83));
    expectMatchesGolden(
      'documents_ein',
      _runTyped('EIN, IRS valid prefixes, 83 of 100', cases),
    );
  }, timeout: timeout);

  test('dni and nie golden', () {
    expectMatchesGolden(
      'documents_dni',
      _runTyped('DNI, Ministerio del Interior, control letter modulo 23', [
        ('12345678Z', 'valid, 12345678 mod 23 is 14, letter Z', _describeDni),
        ('12345678z', 'valid, lowercase letter accepted', _describeDni),
        ('12345678-Z', 'valid, hyphen ignored', _describeDni),
        ('00000000T', 'valid, 0 mod 23 is 0, letter T', _describeDni),
        ('00000001R', 'valid, 1 mod 23 is 1, letter R', _describeDni),
        ('00000022E', 'valid, 22 mod 23 is 22, letter E', _describeDni),
        ('00000023T', 'valid, 23 mod 23 is 0, letter T', _describeDni),
        ('99999999R', 'valid, 99999999 mod 23 is 1, letter R', _describeDni),
        ('12345678A', 'invalid, control letter of 12345678 is Z', _describeDni),
        ('1234567Z', 'invalid, seven digits', _describeDni),
        ('123456789Z', 'invalid, nine digits', _describeDni),
        ('123456781', 'invalid, no control letter', _describeDni),
        ('X2345678Z', 'invalid, first character is not a digit', _describeDni),
        ('', 'invalid, empty', _describeDni),
      ]),
    );
    expectMatchesGolden(
      'documents_nie',
      _runTyped(
        'NIE, Ministerio del Interior, X, Y and Z replaced by 0, 1 and 2',
        [
          ('X1234567L', 'valid, 01234567 mod 23 is 16, letter L', _describeNie),
          ('x1234567l', 'valid, lowercase accepted', _describeNie),
          ('Y1234567X', 'valid, 11234567 mod 23 is 11, letter X', _describeNie),
          ('Z1234567R', 'valid, 21234567 mod 23 is 1, letter R', _describeNie),
          ('X0000000T', 'valid, 0 mod 23 is 0, letter T', _describeNie),
          ('Y0000000Z', 'valid, 10000000 mod 23 is 14, letter Z', _describeNie),
          ('Z0000001Y', 'valid, 20000001 mod 23 is 17, letter Y', _describeNie),
          (
            'X1234567A',
            'invalid, control letter of X1234567 is L',
            _describeNie,
          ),
          ('W1234567L', 'invalid, prefix must be X, Y or Z', _describeNie),
          ('12345678Z', 'invalid, that is the DNI shape', _describeNie),
          ('X123456L', 'invalid, six digits', _describeNie),
          ('X12345670', 'invalid, no control letter', _describeNie),
          ('', 'invalid, empty', _describeNie),
        ],
      ),
    );
  }, timeout: timeout);

  test('siren and siret golden', () {
    expectMatchesGolden(
      'documents_siren',
      _runTyped('SIREN, INSEE, nine digits with a Luhn key', [
        (
          '732 829 320',
          'valid, Luhn key of the example 73282932 is 0',
          _describeSiren,
        ),
        ('732829320', 'valid, unmasked', _describeSiren),
        ('422 260 208', 'valid, INSEE example of a SIREN', _describeSiren),
        ('552 100 554', 'valid, La Poste SIREN passes Luhn', _describeSiren),
        (
          '000 000 000',
          'valid, all zeros pass Luhn, existence is not checked',
          _describeSiren,
        ),
        ('732 829 321', 'invalid, Luhn key wrong', _describeSiren),
        ('123 456 789', 'invalid, fails Luhn', _describeSiren),
        ('732 829 32', 'invalid, eight digits', _describeSiren),
        ('732 829 3200', 'invalid, ten digits', _describeSiren),
        ('732 829 32A', 'invalid, letter', _describeSiren),
        ('', 'invalid, empty', _describeSiren),
      ]),
    );
    expectMatchesGolden(
      'documents_siret',
      _runTyped('SIRET, INSEE, SIREN plus NIC, fourteen digits, Luhn key', [
        ('732 829 320 00074', 'valid, Luhn key 4', _describeSiret),
        ('73282932000074', 'valid, unmasked', _describeSiret),
        (
          '422 260 208 00026',
          'valid, INSEE example of a SIRET',
          _describeSiret,
        ),
        (
          '356 000 000 00048',
          'valid, La Poste head office, passes Luhn',
          _describeSiret,
        ),
        (
          '356 000 000 00012',
          'valid, La Poste establishment, exempt from Luhn by the SIRENE rules',
          _describeSiret,
        ),
        (
          '356 000 000 00001',
          'valid, La Poste establishment, exempt from Luhn',
          _describeSiret,
        ),
        ('732 829 320 00075', 'invalid, Luhn key wrong', _describeSiret),
        ('732 829 320 0007', 'invalid, thirteen digits', _describeSiret),
        ('732 829 320 000741', 'invalid, fifteen digits', _describeSiret),
        ('732 829 320 0007A', 'invalid, letter', _describeSiret),
        ('', 'invalid, empty', _describeSiret),
      ]),
    );
  }, timeout: timeout);

  test('japanese corporate number golden', () {
    expectMatchesGolden(
      'documents_jp_corporate_number',
      _runTyped('Corporate number, National Tax Agency of Japan, 13 digits', [
        (
          '7000012050002',
          'valid, National Tax Agency example, check digit 7',
          _describeJp,
        ),
        ('7010401089914', 'valid, check digit 7', _describeJp),
        ('1180301018771', 'valid, check digit 1', _describeJp),
        ('90000000000', 'invalid, eleven digits', _describeJp),
        ('0000000000000', 'invalid, check digit is never 0', _describeJp),
        (
          '8000012050002',
          'invalid, check digit of 000012050002 is 7',
          _describeJp,
        ),
        ('700001205000', 'invalid, twelve digits', _describeJp),
        ('70000120500021', 'invalid, fourteen digits', _describeJp),
        ('700001205000A', 'invalid, letter', _describeJp),
        ('', 'invalid, empty', _describeJp),
      ]),
    );
  }, timeout: timeout);

  test('chinese unified social credit code golden', () {
    expectMatchesGolden(
      'documents_cn_unified_social_credit_code',
      _runTyped('Unified social credit code, GB 32100-2015, 18 characters', [
        ('91350100M000100Y43', 'valid, check character 3', _describeCn),
        ('91350100m000100y43', 'valid, lowercase accepted', _describeCn),
        (
          '91110000100000000R',
          'valid, registration authority 91, check R',
          _describeCn,
        ),
        ('91350100M000100Y44', 'invalid, check character is 3', _describeCn),
        (
          '91350100I000100Y43',
          'invalid, I is not in the 31 character alphabet',
          _describeCn,
        ),
        (
          '91350100O000100Y43',
          'invalid, O is not in the alphabet',
          _describeCn,
        ),
        (
          '91350100S000100Y43',
          'invalid, S is not in the alphabet',
          _describeCn,
        ),
        (
          '91350100V000100Y43',
          'invalid, V is not in the alphabet',
          _describeCn,
        ),
        (
          '91350100Z000100Y43',
          'invalid, Z is not in the alphabet',
          _describeCn,
        ),
        ('91350100M000100Y4', 'invalid, seventeen characters', _describeCn),
        ('91350100M000100Y433', 'invalid, nineteen characters', _describeCn),
        (
          '91A50100M000100Y43',
          'invalid, division code of positions 3 to 8 must be digits',
          _describeCn,
        ),
        ('91350100-M000100Y43', 'valid, separators ignored', _describeCn),
        ('', 'invalid, empty', _describeCn),
      ]),
    );
  }, timeout: timeout);

  test('the registry of documents per locale golden', () {
    final rows = <String>[];
    for (final locale in FombokLocale.values) {
      final rules = FombokDocuments.forLocale(locale);
      rows.add(
        goldenRow(
          locale.tag,
          'document rules of the locale',
          rules.map((r) => r.name).join(', '),
        ),
      );
      rows.add(
        goldenRow(
          '${locale.tag} person/company',
          'person document, company document',
          '${FombokDocuments.personFor(locale).name} / '
              '${FombokDocuments.companyFor(locale).name}',
        ),
      );
    }
    expectMatchesGolden(
      'documents_registry',
      goldenFile(
        title: 'FombokDocuments, the documents of each of the six locales',
        columns: _columns,
        rows: rows,
      ),
    );
  }, timeout: timeout);

  test('the mask of every document, typed one character at a time', () {
    const samples = <String, String>{
      'cpf': '52998224725',
      'cnpj alphanumeric': '12abc34501de35',
      'cnpj numeric': '11222333000181',
      'ssn': '401010001',
      'ein': '123456789',
      'dni': '12345678z',
      'nie': 'x1234567l',
      'siren': '732829320',
      'siret': '73282932000074',
      'corporate number': '7000012050002',
      'unified social credit code': '91350100m000100y43',
    };
    final masks = <String, String Function(String)>{
      'cpf': FombokCpf.mask,
      'cnpj alphanumeric': FombokCnpj.mask,
      'cnpj numeric': FombokCnpj.mask,
      'ssn': FombokSsn.mask,
      'ein': FombokEin.mask,
      'dni': FombokDni.mask,
      'nie': FombokNie.mask,
      'siren': FombokSiren.mask,
      'siret': FombokSiret.mask,
      'corporate number': FombokJpCorporateNumber.mask,
      'unified social credit code': FombokCnUnifiedSocialCreditCode.mask,
    };
    final rows = <String>[];
    for (final entry in samples.entries) {
      var typed = '';
      final steps = <String>[];
      for (final char in entry.value.split('')) {
        typed += char;
        steps.add(masks[entry.key]!(typed));
      }
      rows.add(
        goldenRow(entry.key, 'mask after each character', steps.join(' > ')),
      );
    }
    expectMatchesGolden(
      'documents_masks',
      goldenFile(
        title: 'Typing mask of every document, one character at a time',
        columns: const ['document', 'what', 'mask after each character'],
        rows: rows,
      ),
    );
  }, timeout: timeout);
}

String _describeCpf(String input) {
  final parsed = FombokCpf.tryParse(input);
  return 'valid=${FombokCpf.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokCpf.format(input)}" mask="${FombokCpf.mask(input)}"';
}

String _describeCnpj(String input) {
  final parsed = FombokCnpj.tryParse(input);
  return 'valid=${FombokCnpj.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokCnpj.format(input)}" mask="${FombokCnpj.mask(input)}"';
}

String _describeSsn(String input) {
  final parsed = FombokSsn.tryParse(input);
  return 'valid=${FombokSsn.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokSsn.format(input)}" mask="${FombokSsn.mask(input)}"';
}

String _describeEin(String input) {
  final parsed = FombokEin.tryParse(input);
  return 'valid=${FombokEin.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokEin.format(input)}" mask="${FombokEin.mask(input)}"';
}

String _describeDni(String input) {
  final parsed = FombokDni.tryParse(input);
  return 'valid=${FombokDni.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokDni.format(input)}" mask="${FombokDni.mask(input)}"';
}

String _describeNie(String input) {
  final parsed = FombokNie.tryParse(input);
  return 'valid=${FombokNie.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokNie.format(input)}" mask="${FombokNie.mask(input)}"';
}

String _describeSiren(String input) {
  final parsed = FombokSiren.tryParse(input);
  return 'valid=${FombokSiren.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokSiren.format(input)}" mask="${FombokSiren.mask(input)}"';
}

String _describeSiret(String input) {
  final parsed = FombokSiret.tryParse(input);
  return 'valid=${FombokSiret.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokSiret.format(input)}" mask="${FombokSiret.mask(input)}"';
}

String _describeJp(String input) {
  final parsed = FombokJpCorporateNumber.tryParse(input);
  return 'valid=${FombokJpCorporateNumber.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokJpCorporateNumber.format(input)}" mask="${FombokJpCorporateNumber.mask(input)}"';
}

String _describeCn(String input) {
  final parsed = FombokCnUnifiedSocialCreditCode.tryParse(input);
  return 'valid=${FombokCnUnifiedSocialCreditCode.isValid(input)} parse=${parsed == null ? 'null' : '"${parsed.value}"'} '
      'format="${FombokCnUnifiedSocialCreditCode.format(input)}" mask="${FombokCnUnifiedSocialCreditCode.mask(input)}"';
}
