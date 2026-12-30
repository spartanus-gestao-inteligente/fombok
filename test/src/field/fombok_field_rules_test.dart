import 'package:fombok/fombok.dart';
import 'package:test/test.dart';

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
      expect(FombokCnpjRule.formatInput('11222333000181'),
          '11.222.333/0001-81');
    });

    test('validates the numeric CNPJ', () {
      expect(FombokCnpjRule.validate('11.222.333/0001-81'), isEmpty);
      expect(FombokCnpjRule.validate('11.222.333/0001-82'), ['cnpj.invalid']);
    });

    test('validates the alphanumeric CNPJ of 2026', () {
      expect(FombokCnpjRule.formatInput('12ABC34501DE35'),
          '12.ABC.345/01DE-35');
      expect(FombokCnpjRule.validate('12.ABC.345/01DE-35'), isEmpty);
      expect(FombokCnpjRule.validate('12.ABC.345/01DE-36'), ['cnpj.invalid']);
    });

    test('parses only a complete CNPJ', () {
      expect(FombokCnpjRule.parse('11.222.333/0001-81'), '11222333000181');
      expect(FombokCnpjRule.parse('11.222'), isNull);
    });
  });

  group('FombokPhoneRule', () {
    test('masks a mobile number as the user types', () {
      expect(FombokPhoneRule.formatInput('11'), '(11');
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
      expect(FombokEmailRule.validate('ada.lovelace+dev@mail.example.com.br'),
          isEmpty);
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
      expect(FombokPostalCodeRule.validate('00000-000'),
          ['postalCode.invalid']);
    });
  });

  group('FombokMoneyRule', () {
    test('fills cents with the pt-BR mask', () {
      expect(FombokMoneyRule.formatInput('1'), '0,01');
      expect(FombokMoneyRule.formatInput('123456'), '1.234,56');
    });

    test('parses to a plain decimal string', () {
      expect(FombokMoneyRule.parse('1.234,56'), '1234.56');
      expect(FombokMoneyRule.parse(''), isNull);
    });

    test('formats a wire value for display', () {
      expect(FombokMoneyRule.formatOutput('1234.56'), '1.234,56');
      expect(FombokMoneyRule.formatOutput(Money.parse('19.90')), '19,90');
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
      expect(FombokDateRule.formatOutput(FombokLocalDate.parse('2026-12-29')),
          '29/12/2026');
      expect(FombokDateRule.formatOutput('2026-12-29'), '29/12/2026');
    });

    test('validates a real calendar date', () {
      expect(FombokDateRule.validate('29/12/2026'), isEmpty);
      expect(FombokDateRule.validate('29/02/2026'), ['date.invalid']);
      expect(FombokDateRule.validate(FombokLocalDate.parse('2026-12-29')),
          isEmpty);
    });
  });
}
