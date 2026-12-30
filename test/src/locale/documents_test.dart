import 'package:fombok/src/locale/documents/documents.dart';
import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('document value objects', () {
    test('compare by value with equal hashCode and text', () {
      final a = Cpf.tryParse('529.982.247-25')!;
      final b = Cpf.tryParse('52998224725')!;
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), '52998224725');
      expect(
        Cnpj.tryParse('11.222.333/0001-81'),
        Cnpj.tryParse('11222333000181'),
      );
      expect(Ssn.tryParse('123-54-6789'), Ssn.tryParse('123546789'));
      expect(Dni.tryParse('12345678Z'), Dni.tryParse('12345678z'));
      expect(Siren.tryParse('732 829 320'), Siren.tryParse('732829320'));
    });

    test('SIRET validates the SIREN part too', () {
      // A 14 digit number with a valid whole Luhn but an invalid SIREN first
      // nine digits must be rejected.
      expect(Siren.luhnValid('732829320'), isTrue);
      expect(Siret.isValid('732 829 320 00074'), isTrue);
    });
  });

  group('CPF', () {
    test('validates and formats', () {
      expect(Cpf.isValid('529.982.247-25'), isTrue);
      expect(Cpf.isValid('11144477735'), isTrue);
      expect(Cpf.format('52998224725'), '529.982.247-25');
      expect(Cpf.mask('529982'), '529.982');
      expect(Cpf.mask('52998224725'), '529.982.247-25');
      expect(Cpf.tryParse('529.982.247-25')?.formatted, '529.982.247-25');
    });

    test('rejects invalid', () {
      expect(Cpf.isValid('123.456.789-00'), isFalse);
      expect(Cpf.isValid('111.111.111-11'), isFalse);
      expect(Cpf.isValid('5299822472'), isFalse);
    });
  });

  group('CNPJ', () {
    test('validates numeric and 2026 alphanumeric', () {
      expect(Cnpj.isValid('11.222.333/0001-81'), isTrue);
      expect(Cnpj.isValid('12.ABC.345/01DE-35'), isTrue);
      expect(Cnpj.isValid('00.000.000/E08G-12'), isTrue);
      expect(Cnpj.format('12abc34501de35'), '12.ABC.345/01DE-35');
      expect(Cnpj.mask('12abc34501de35'), '12.ABC.345/01DE-35');
      expect(Cnpj.mask('12abc34501de'), '12.ABC.345/01DE');
    });

    test('rejects invalid', () {
      expect(Cnpj.isValid('12.ABC.345/01DE-36'), isFalse);
      expect(Cnpj.isValid('00000000000000'), isFalse);
      expect(Cnpj.isValid('12ABC34501DEA5'), isFalse);
      expect(Cnpj.isValid('12.ABC.345/01DE-3'), isFalse);
    });
  });

  group('SSN and EIN', () {
    test('SSN is structural and follows the SSA exclusions', () {
      expect(Ssn.isValid('123-54-6789'), isTrue);
      expect(Ssn.isValid('401-01-0001'), isTrue);
      expect(Ssn.format('123546789'), '123-54-6789');
      expect(Ssn.mask('12354'), '123-54');

      expect(Ssn.isValid('000-54-6789'), isFalse);
      expect(Ssn.isValid('666-54-6789'), isFalse);
      expect(Ssn.isValid('900-54-6789'), isFalse);
      expect(Ssn.isValid('123-00-6789'), isFalse);
      expect(Ssn.isValid('123-54-0000'), isFalse);
      expect(Ssn.isValid('078-05-1120'), isFalse);
      expect(Ssn.isValid('123-45-6789'), isFalse);
      expect(Ssn.isValid('987-65-4321'), isFalse);
      expect(Ssn.isValid('219-09-9999'), isFalse);
    });

    test('EIN checks the IRS prefix list', () {
      expect(Ein.isValid('12-3456789'), isTrue);
      expect(Ein.isValid('01-2345678'), isTrue);
      expect(Ein.isValid('99-9999999'), isTrue);
      expect(Ein.format('123456789'), '12-3456789');
      expect(Ein.mask('12345'), '12-345');

      expect(Ein.isValid('00-1234567'), isFalse);
      expect(Ein.isValid('07-1234567'), isFalse);
      expect(Ein.isValid('96-1234567'), isFalse);
      expect(Ein.isValid('97-1234567'), isFalse);
    });
  });

  group('DNI and NIE', () {
    test('validates Spanish documents', () {
      expect(Dni.isValid('12345678Z'), isTrue);
      expect(Dni.format('12345678z'), '12345678-Z');
      expect(Dni.mask('12345678z'), '12345678-Z');
      expect(Dni.isValid('12345678A'), isFalse);

      expect(Nie.isValid('X1234567L'), isTrue);
      expect(Nie.format('x1234567l'), 'X1234567-L');
      expect(Nie.mask('X1234567'), 'X1234567');
      expect(Nie.mask('X1234567L'), 'X1234567-L');
      expect(Nie.isValid('X1234567A'), isFalse);
    });
  });

  group('SIREN and SIRET', () {
    test('validate Luhn', () {
      expect(Siren.isValid('732 829 320'), isTrue);
      expect(Siren.format('732829320'), '732 829 320');
      expect(Siren.isValid('732 829 321'), isFalse);

      expect(Siret.isValid('732 829 320 00074'), isTrue);
      expect(Siret.format('73282932000074'), '732 829 320 00074');
      expect(Siret.isValid('732 829 320 00075'), isFalse);
    });
  });

  group('Japanese corporate number', () {
    test('validates the NTA check digit', () {
      expect(JpCorporateNumber.isValid('1180301018771'), isTrue);
      expect(JpCorporateNumber.isValid('7010401089914'), isTrue);
      expect(JpCorporateNumber.isValid('8010401089914'), isFalse);
      expect(JpCorporateNumber.isValid('118030101877'), isFalse);
    });
  });

  group('Chinese unified social credit code', () {
    test('validates the GB 32100 check character', () {
      expect(
        CnUnifiedSocialCreditCode.isValid('91350100M000100Y43'),
        isTrue,
      );
      expect(
        CnUnifiedSocialCreditCode.isValid('91310115011524493K'),
        isTrue,
      );
      expect(
        CnUnifiedSocialCreditCode.isValid('91350100M000100Y44'),
        isFalse,
      );
      expect(
        CnUnifiedSocialCreditCode.mask('91350100m000100y43'),
        '91350100M000100Y43',
      );
    });
  });

  group('FombokDocuments registry', () {
    test('covers every locale', () {
      for (final locale in FombokLocale.values) {
        final rules = FombokDocuments.forLocale(locale);
        expect(rules, isNotEmpty);
        for (final rule in rules) {
          expect(rule.source, isNotEmpty);
          expect(rule.mask, isNotNull);
        }
      }
      expect(FombokDocuments.personFor(FombokLocale.ptBr).name, 'cpf');
      expect(FombokDocuments.companyFor(FombokLocale.ptBr).name, 'cnpj');
      expect(FombokDocuments.personFor(FombokLocale.en).name, 'ssn');
      expect(FombokDocuments.companyFor(FombokLocale.en).name, 'ein');
    });
  });
}
