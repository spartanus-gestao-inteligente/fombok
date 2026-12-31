import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokCpfRule', () {
    test('masks as the user types', () {
      expect(FombokCpfRule.formatInput('529'), '529');
      expect(FombokCpfRule.formatInput('5299'), '529.9');
      expect(FombokCpfRule.formatInput('529982'), '529.982');
      expect(FombokCpfRule.formatInput('529982247'), '529.982.247');
      expect(FombokCpfRule.formatInput('52998224725'), '529.982.247-25');
    });

    test('parses only a complete CPF', () {
      expect(FombokCpfRule.parse('529.982.247-25'), '52998224725');
      expect(FombokCpfRule.parse('529.982'), isNull);
    });

    test('formats a stored CPF for display', () {
      expect(FombokCpfRule.formatOutput('52998224725'), '529.982.247-25');
    });

    test('validates the check digits', () {
      expect(FombokCpfRule.validate('529.982.247-25'), isEmpty);
      expect(FombokCpfRule.validate('529.982.247-26'), ['cpf.invalid']);
      expect(FombokCpfRule.validate('111.111.111-11'), ['cpf.invalid']);
      expect(FombokCpfRule.validate('529.982'), ['cpf.format']);
    });
  });

  group('FombokCnpjRule', () {
    test('masks the numeric CNPJ as the user types', () {
      expect(
        FombokCnpjRule.formatInput('11222333000181'),
        '11.222.333/0001-81',
      );
    });

    test('validates the numeric CNPJ', () {
      expect(FombokCnpjRule.validate('11.222.333/0001-81'), isEmpty);
      expect(FombokCnpjRule.validate('11.222.333/0001-82'), ['cnpj.invalid']);
    });

    test('validates the alphanumeric CNPJ of 2026', () {
      expect(
        FombokCnpjRule.formatInput('12ABC34501DE35'),
        '12.ABC.345/01DE-35',
      );
      expect(FombokCnpjRule.validate('12.ABC.345/01DE-35'), isEmpty);
      expect(FombokCnpjRule.validate('12.ABC.345/01DE-36'), ['cnpj.invalid']);
    });

    test('parses only a complete CNPJ', () {
      expect(FombokCnpjRule.parse('11.222.333/0001-81'), '11222333000181');
      expect(FombokCnpjRule.parse('11.222'), isNull);
    });
  });

  group('FombokPhoneRule', () {
    test('masks a mobile number as the user types with AsYouType', () {
      expect(FombokPhoneRule.formatInput('11'), '(11)');
      expect(FombokPhoneRule.formatInput('119'), '(11) 9');
      expect(FombokPhoneRule.formatInput('1198765'), '(11) 98765');
      expect(FombokPhoneRule.formatInput('11987654321'), '(11) 98765-4321');
    });

    test('masks a landline number', () {
      expect(FombokPhoneRule.formatInput('1133334444'), '(11) 3333-4444');
    });

    test('validates area code and subscriber range', () {
      expect(FombokPhoneRule.validate('(11) 98765-4321'), isEmpty);
      expect(FombokPhoneRule.validate('(11) 3333-4444'), isEmpty);
      expect(FombokPhoneRule.validate('(00) 98765-4321'), ['phone.invalid']);
      expect(FombokPhoneRule.validate('(11) 1234-5678'), ['phone.invalid']);
      expect(FombokPhoneRule.validate('119'), ['phone.format']);
    });

    test('parses digits only', () {
      expect(FombokPhoneRule.parse('(11) 98765-4321'), '11987654321');
    });
  });

  group('FombokEmailRule', () {
    test('accepts a well formed address', () {
      expect(FombokEmailRule.validate('ada@example.com'), isEmpty);
      expect(
        FombokEmailRule.validate('ada.lovelace+dev@mail.example.com.br'),
        isEmpty,
      );
    });

    test('rejects malformed addresses', () {
      expect(FombokEmailRule.validate('ada@'), ['email.invalid']);
      expect(FombokEmailRule.validate('ada@example'), ['email.invalid']);
      expect(FombokEmailRule.validate('a@@example.com'), ['email.invalid']);
      expect(FombokEmailRule.validate('a..b@example.com'), ['email.invalid']);
      expect(FombokEmailRule.validate('.ada@example.com'), ['email.invalid']);
    });

    test('parses to the trimmed address', () {
      expect(FombokEmailRule.parse(' ada@example.com '), 'ada@example.com');
      expect(FombokEmailRule.parse('ada@'), isNull);
    });
  });

  group('FombokPostalCodeRule', () {
    test('masks CEP as the user types', () {
      expect(FombokPostalCodeRule.formatInput('01310'), '01310');
      expect(FombokPostalCodeRule.formatInput('01310100'), '01310-100');
    });

    test('validates eight digits', () {
      expect(FombokPostalCodeRule.validate('01310-100'), isEmpty);
      expect(FombokPostalCodeRule.validate('01310'), ['postalCode.format']);
      expect(FombokPostalCodeRule.validate('00000-000'), [
        'postalCode.invalid',
      ]);
    });
  });

  group('FombokMoneyRule', () {
    test('fills cents with the pt-BR mask', () {
      expect(FombokMoneyRule.formatInput('1'), '0,01');
      expect(FombokMoneyRule.formatInput('123456'), '1.234,56');
    });

    test('ignores padding zeros and keeps the significant digits', () {
      expect(FombokMoneyRule.formatInput('150050'), '1.500,50');
      expect(FombokMoneyRule.formatInput('000150050'), '1.500,50');
      expect(FombokMoneyRule.formatInput('0,015'), '0,15');
      expect(FombokMoneyRule.formatInput('001.500,50'), '1.500,50');
      expect(FombokLocale.ptBr.currency.mask('150050'), '1.500,50');
      expect(FombokLocale.ptBr.currency.mask('00150050'), '1.500,50');
      expect(FombokLocale.ja.currency.mask('000123456'), '123,456');
    });

    test('parses to a plain decimal string', () {
      expect(FombokMoneyRule.parse('1.234,56'), '1234.56');
      expect(FombokMoneyRule.parse(''), isNull);
    });

    test('formats a wire value for display', () {
      expect(FombokMoneyRule.formatOutput('1234.56'), '1.234,56');
      expect(FombokMoneyRule.formatOutput(FombokMoney.parse('19.90')), '19,90');
    });

    test('returns the original text when it is not a plain decimal', () {
      expect(FombokMoneyRule.formatOutput('not-a-number'), 'not-a-number');
      expect(FombokMoneyRule.formatOutput('1E+2'), '1E+2');
    });

    test('never accepts a double', () {
      expect(FombokMoneyRule.validate(12.34), ['money.double']);
      expect(FombokMoneyRule.validate('1234.56'), isEmpty);
      expect(FombokMoneyRule.validate('1E+2'), ['money.invalid']);
    });
  });

  group('FombokDateRule', () {
    test('masks dd/MM/yyyy as the user types', () {
      expect(FombokDateRule.formatInput('29'), '29');
      expect(FombokDateRule.formatInput('2912'), '29/12');
      expect(FombokDateRule.formatInput('29122026'), '29/12/2026');
    });

    test('parses to the ISO wire value', () {
      expect(FombokDateRule.parse('29/12/2026'), '2026-12-29');
      expect(FombokDateRule.parse('2026-12-29'), '2026-12-29');
      expect(FombokDateRule.parse('29/02/2026'), isNull);
    });

    test('formats a local date for display', () {
      expect(
        FombokDateRule.formatOutput(FombokLocalDate.parse('2026-12-29')),
        '29/12/2026',
      );
      expect(FombokDateRule.formatOutput('2026-12-29'), '29/12/2026');
    });

    test('validates a real calendar date', () {
      expect(FombokDateRule.validate('29/12/2026'), isEmpty);
      expect(FombokDateRule.validate('29/02/2026'), ['date.invalid']);
      expect(
        FombokDateRule.validate(FombokLocalDate.parse('2026-12-29')),
        isEmpty,
      );
    });
  });

  group('FombokPhoneRule options ddi, ddd and type (0078)', () {
    test('ddi prefixes the actual country code and keeps national format', () {
      expect(
        FombokPhoneRule.formatInput('11987654321', ddi: true),
        '+55 (11) 98765-4321',
      );
      expect(
        FombokPhoneRule.formatInput('1', ddi: true),
        '+55 1',
      );
      expect(
        FombokPhoneRule.formatInput('4155552671', locale: 'en', ddi: true),
        '+1 (415) 555-2671',
      );
      expect(
        FombokPhoneRule.formatInput('612345678', locale: 'es', ddi: true),
        '+34 612 34 56 78',
      );
      expect(
        FombokPhoneRule.formatInput('09012345678', locale: 'ja', ddi: true),
        '+81 090-1234-5678',
      );
      expect(
        FombokPhoneRule.formatInput('13800138000', locale: 'zh', ddi: true),
        '+86 138 0013 8000',
      );
      expect(
        FombokPhoneRule.formatOutput('11987654321', ddi: true),
        '+55 (11) 98765-4321',
      );
    });

    test('ddd false formats and validates the subscriber only', () {
      expect(
        FombokPhoneRule.formatInput(
          '987654321',
          ddd: false,
          type: FombokPhoneType.mobile,
        ),
        '98765-4321',
      );
      expect(
        FombokPhoneRule.formatInput(
          '34567890',
          ddd: false,
          type: FombokPhoneType.landline,
        ),
        '3456-7890',
      );
      expect(
        FombokPhoneRule.formatInput('5552671', locale: 'en', ddd: false),
        '555-2671',
      );
      expect(
        FombokPhoneRule.validate(
          '961234567',
          ddd: false,
          type: FombokPhoneType.mobile,
        ),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate(
          '23456789',
          ddd: false,
          type: FombokPhoneType.landline,
        ),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate('12345678', locale: 'fr', ddd: false),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate('12345678', locale: 'ja', ddd: false,
            type: FombokPhoneType.mobile),
        isEmpty,
      );
    });

    test('accepts and normalizes a DDI typed next to the mask prefix', () {
      expect(
        FombokPhoneRule.formatInput('+55 5511987654321', ddi: true),
        '+55 (11) 98765-4321',
      );
      expect(
        FombokPhoneRule.formatInput('5511987654321', ddi: true),
        '+55 (11) 98765-4321',
      );
      expect(
        FombokPhoneRule.formatInput('+5511987654321', ddi: true),
        '+55 (11) 98765-4321',
      );
      expect(
        FombokPhoneRule.validate('+55 (11) 98765-4321', ddi: true),
        isEmpty,
      );
      expect(
        FombokPhoneRule.formatInput('+55 55 99123-4567', ddi: true),
        '+55 (55) 99123-4567',
        reason: 'a real area code 55 is kept',
      );
    });

    test('type restricts validation and reports the type code', () {
      expect(
        FombokPhoneRule.validate(
          '(11) 98765-4321',
          type: FombokPhoneType.mobile,
        ),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate(
          '(11) 3456-7890',
          type: FombokPhoneType.landline,
        ),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate(
          '(11) 98765-4321',
          type: FombokPhoneType.landline,
        ),
        ['phone.landline'],
      );
      expect(
        FombokPhoneRule.validate(
          '(11) 3456-7890',
          type: FombokPhoneType.mobile,
        ),
        ['phone.mobile'],
      );
      expect(
        FombokPhoneRule.parse('(11) 98765-4321', type: FombokPhoneType.mobile),
        '11987654321',
      );
      expect(
        FombokPhoneRule.parse('(11) 3456-7890', type: FombokPhoneType.mobile),
        isNull,
      );
    });

    test('ddi true validates international forms and rejects missing DDI', () {
      expect(
        FombokPhoneRule.validate('+55 (11) 98765-4321', ddi: true),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate('+5511987654321', ddi: true),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate('+34 612 34 56 78', locale: 'es', ddi: true),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate('+1 (415) 555-2671', locale: 'en', ddi: true),
        isEmpty,
      );
      expect(
        FombokPhoneRule.validate(
          '+55 (11) 98765-4321',
          ddi: true,
          type: FombokPhoneType.mobile,
        ),
        isEmpty,
      );
      expect(
        FombokPhoneRule.parse('+55 (11) 98765-4321', ddi: true),
        '5511987654321',
      );
      expect(
        FombokPhoneRule.validate('(11) 98765-4321', ddi: true),
        isNotEmpty,
      );
      expect(
        FombokPhoneRule.validate('+34 612 34 56 78', ddi: true),
        isNotEmpty,
      );
    });

    test('describeType identifies mobile, landline and both', () {
      expect(
        FombokPhoneNumber.tryParse(
          '(11) 98765-4321',
          locale: FombokLocale.ptBr,
        )!.describeType(),
        'mobile',
      );
      expect(
        FombokPhoneNumber.tryParse(
          '(11) 3456-7890',
          locale: FombokLocale.ptBr,
        )!.describeType(),
        'landline',
      );
    });
  });

  group('locale and attribute parameters (0035)', () {
    test('phone uses the locale of the annotation', () {
      expect(
        FombokPhoneRule.formatInput('4155552671', locale: 'en'),
        '(415) 555-2671',
      );
      expect(FombokPhoneRule.validate('4155552671', locale: 'en'), isEmpty);
      expect(FombokPhoneRule.parse('4155552671', locale: 'en'), '4155552671');
    });

    test('postal code uses the locale of the annotation', () {
      expect(
        FombokPostalCodeRule.formatInput('SW1A1AA', locale: 'en'),
        'SW1A 1AA',
      );
      expect(
        FombokPostalCodeRule.validate('01310-100', locale: 'pt-BR'),
        isEmpty,
      );
      expect(FombokPostalCodeRule.parse('94107', locale: 'en'), '94107');
    });

    test('money uses the currency and scale of the annotation', () {
      expect(
        FombokMoneyRule.formatInput('123456', currency: 'USD', scale: 2),
        '1,234.56',
      );
      expect(
        FombokMoneyRule.parse('1,234.56', currency: 'USD', scale: 2),
        '1234.56',
      );
      expect(
        FombokMoneyRule.formatInput('1234', currency: 'JPY', scale: 0),
        '1,234',
      );
      expect(
        FombokMoneyRule.formatOutput('1234.56', currency: 'USD', scale: 2),
        '1,234.56',
      );
    });

    test('date uses the pattern of the annotation', () {
      expect(
        FombokDateRule.formatInput('12292026', pattern: 'MM/dd/yyyy'),
        '12/29/2026',
      );
      expect(
        FombokDateRule.parse('12/29/2026', pattern: 'MM/dd/yyyy'),
        '2026-12-29',
      );
      expect(
        FombokDateRule.formatOutput('2026-12-29', pattern: 'yyyy-MM-dd'),
        '2026-12-29',
      );
    });

    test('documents of the six locales have their own rules', () {
      expect(FombokSsnRule.validate('123-54-6789'), isEmpty);
      expect(FombokSsnRule.formatInput('123546789'), '123-54-6789');
      expect(FombokEinRule.validate('12-3456789'), isEmpty);
      expect(FombokDniRule.validate('12345678Z'), isEmpty);
      expect(FombokNieRule.validate('X1234567L'), isEmpty);
      expect(FombokSirenRule.validate('732 829 320'), isEmpty);
      expect(FombokSiretRule.validate('732 829 320 00074'), isEmpty);
      expect(FombokJpCorporateNumberRule.validate('1180301018771'), isEmpty);
      expect(
        FombokCnUnifiedSocialCreditCodeRule.validate('91350100M000100Y43'),
        isEmpty,
      );
      expect(FombokSsnRule.validate('123-54-678'), ['ssn.format']);
      expect(FombokEinRule.validate('00-1234567'), ['ein.invalid']);
      expect(FombokDniRule.validate('12345678A'), ['dni.invalid']);
      expect(FombokNieRule.validate('X1234567A'), ['nie.invalid']);
      expect(FombokSirenRule.validate('732 829 321'), ['siren.invalid']);
      expect(FombokSiretRule.validate('732 829 320 00075'), ['siret.invalid']);
      expect(FombokJpCorporateNumberRule.validate('8010401089914'), [
        'jpCorporateNumber.invalid',
      ]);
      expect(
        FombokCnUnifiedSocialCreditCodeRule.validate('91350100M000100Y44'),
        ['cnUnifiedSocialCreditCode.invalid'],
      );
    });
  });
}
