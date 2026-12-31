import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';

void main() {
  group('fombokDefaultPlaceholder (decision 0070)', () {
    test('document and email placeholders follow the type mask', () {
      expect(fombokDefaultPlaceholder(type: 'cpf'), '000.000.000-00');
      expect(fombokDefaultPlaceholder(type: 'cnpj'), 'AA.AAA.AAA/AAAA-00');
      expect(fombokDefaultPlaceholder(type: 'email'), 'fombok@email.com');
      expect(fombokDefaultPlaceholder(type: 'ssn'), '000-00-0000');
      expect(fombokDefaultPlaceholder(type: 'ein'), '00-0000000');
      expect(fombokDefaultPlaceholder(type: 'dni'), '00000000-A');
      expect(fombokDefaultPlaceholder(type: 'nie'), 'X0000000-A');
      expect(fombokDefaultPlaceholder(type: 'siren'), '000 000 000');
      expect(fombokDefaultPlaceholder(type: 'siret'), '000 000 000 00000');
      expect(
        fombokDefaultPlaceholder(type: 'jpCorporateNumber'),
        '0000000000000',
      );
      expect(
        fombokDefaultPlaceholder(type: 'cnUnifiedSocialCreditCode'),
        '000000000000000000',
      );
      expect(fombokDefaultPlaceholder(type: 'text'), isNull);
    });

    test('phone placeholder follows the locale', () {
      const expected = <String, String>{
        'pt-BR': '(00) 00000-0000',
        'en': '(000) 000-0000',
        'es': '000 00 00 00',
        'fr': '00 00 00 00 00',
        'ja': '000-0000-0000',
        'zh': '000 0000 0000',
      };
      for (final entry in expected.entries) {
        expect(
          fombokDefaultPlaceholder(type: 'phone', locale: entry.key),
          entry.value,
          reason: entry.key,
        );
      }
      expect(
        fombokDefaultPlaceholder(type: 'phone'),
        '(00) 00000-0000',
        reason: 'pt-BR is the default locale.',
      );
    });

    test('postal code placeholder follows the locale', () {
      const expected = <String, String>{
        'pt-BR': '00000-000',
        'en': '00000',
        'es': '00000',
        'fr': '00000',
        'ja': '000-0000',
        'zh': '000000',
      };
      for (final entry in expected.entries) {
        expect(
          fombokDefaultPlaceholder(type: 'postalCode', locale: entry.key),
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('date placeholder follows the pattern and the locale in letters', () {
      expect(
        fombokDefaultPlaceholder(type: 'date', datePattern: 'dd/MM/yyyy'),
        'dd/MM/yyyy',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', datePattern: 'MM/dd/yyyy'),
        'MM/dd/yyyy',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', datePattern: 'yyyy/MM/dd'),
        'yyyy/MM/dd',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', datePattern: 'yyyy-MM-dd'),
        'yyyy-MM-dd',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', locale: 'ja'),
        'yyyy/MM/dd',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', locale: 'zh'),
        'yyyy-MM-dd',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', locale: 'en'),
        'MM/dd/yyyy',
      );
      expect(
        fombokDefaultPlaceholder(type: 'date', locale: 'pt-BR'),
        'dd/MM/yyyy',
      );
    });

    test('phone placeholder follows ddi, ddd and type (decision 0078)', () {
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'pt-BR',
          phoneDdi: true,
          phoneType: FombokPhoneType.mobile,
        ),
        '+00 (00) 00000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'pt-BR',
          phoneDdi: true,
          phoneType: FombokPhoneType.landline,
        ),
        '+00 (00) 0000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'en',
          phoneDdi: true,
          phoneType: FombokPhoneType.mobile,
        ),
        '+0 (000) 000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'pt-BR',
          phoneDdd: false,
          phoneType: FombokPhoneType.mobile,
        ),
        '00000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'pt-BR',
          phoneDdd: false,
          phoneType: FombokPhoneType.landline,
        ),
        '0000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'en',
          phoneDdd: false,
        ),
        '000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'ja',
          phoneType: FombokPhoneType.landline,
        ),
        '00-0000-0000',
      );
      expect(
        fombokDefaultPlaceholder(
          type: 'phone',
          locale: 'ja',
          phoneDdi: true,
          phoneType: FombokPhoneType.mobile,
        ),
        '+00 000-0000-0000',
      );
    });

    test('money placeholder follows the currency separator and scale', () {
      expect(
        fombokDefaultPlaceholder(type: 'money', currency: 'BRL', scale: 2),
        '0,00',
      );
      expect(
        fombokDefaultPlaceholder(type: 'money', currency: 'USD', scale: 2),
        '0.00',
      );
      expect(
        fombokDefaultPlaceholder(type: 'money', currency: 'EUR', scale: 2),
        '0,00',
      );
      expect(
        fombokDefaultPlaceholder(type: 'money', currency: 'JPY', scale: 0),
        '0',
      );
      expect(
        fombokDefaultPlaceholder(type: 'money', currency: 'JPY', scale: 2),
        '0.00',
      );
    });
  });

  group('FombokFieldDescriptor placeholder', () {
    test('resolves the default by type when the descriptor has none', () {
      const descriptor = FombokFieldDescriptor(
        className: 'Person',
        fieldName: 'cpf',
        type: FombokFieldType.cpf,
        optional: false,
        inputFormatter: FombokCpfRule.formatInput,
        parser: FombokCpfRule.parse,
        outputFormatter: FombokCpfRule.formatOutput,
        validator: FombokCpfRule.validate,
      );
      expect(descriptor.placeholder, isNull);
      expect(descriptor.resolvedPlaceholder, '000.000.000-00');
    });

    test('uses the placeholder stored in the descriptor when present', () {
      const descriptor = FombokFieldDescriptor(
        className: 'Person',
        fieldName: 'cpf',
        type: FombokFieldType.cpf,
        optional: false,
        inputFormatter: FombokCpfRule.formatInput,
        parser: FombokCpfRule.parse,
        outputFormatter: FombokCpfRule.formatOutput,
        validator: FombokCpfRule.validate,
        placeholder: 'CPF do titular',
      );
      expect(descriptor.resolvedPlaceholder, 'CPF do titular');
    });
  });
}
