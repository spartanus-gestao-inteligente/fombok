import 'package:fombok/src/locale/date_only.dart';
import 'package:fombok/src/locale/email.dart';
import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/locale_defaults.dart';
import 'package:fombok/src/locale/postal_code.dart';
import 'package:test/test.dart';

void main() {
  group('FombokLocale', () {
    test('covers six locales and parses tags', () {
      expect(FombokLocale.values, hasLength(6));
      expect(FombokLocale.tryParse('pt-br'), FombokLocale.ptBr);
      expect(FombokLocale.tryParse('EN_us'), FombokLocale.en);
      expect(FombokLocale.tryParse('ja'), FombokLocale.ja);
      expect(FombokLocale.tryParse('de'), isNull);
    });
  });

  group('FombokPostalCode', () {
    test('validates and formats each locale', () {
      expect(FombokPostalCode.isValid('01310-100', FombokLocale.ptBr), isTrue);
      expect(FombokPostalCode.format('01310100', FombokLocale.ptBr), '01310-100');
      expect(FombokPostalCode.mask('01310100', FombokLocale.ptBr), '01310-100');
      expect(FombokPostalCode.isValid('00000-000', FombokLocale.ptBr), isFalse);

      expect(FombokPostalCode.isValid('94107', FombokLocale.en), isTrue);
      expect(FombokPostalCode.isValid('94107-1234', FombokLocale.en), isTrue);
      expect(FombokPostalCode.isValid('SW1A 1AA', FombokLocale.en), isTrue);
      expect(FombokPostalCode.isValid('9410', FombokLocale.en), isFalse);

      expect(FombokPostalCode.isValid('28001', FombokLocale.es), isTrue);
      expect(FombokPostalCode.isValid('99001', FombokLocale.es), isFalse);

      expect(FombokPostalCode.isValid('75001', FombokLocale.fr), isTrue);
      expect(FombokPostalCode.isValid('97100', FombokLocale.fr), isTrue);
      expect(FombokPostalCode.isValid('99001', FombokLocale.fr), isFalse);

      expect(FombokPostalCode.isValid('100-0001', FombokLocale.ja), isTrue);
      expect(FombokPostalCode.format('1000001', FombokLocale.ja), '100-0001');
      expect(FombokPostalCode.mask('1000', FombokLocale.ja), '100-0');
      expect(FombokPostalCode.isValid('100000', FombokLocale.ja), isFalse);

      expect(FombokPostalCode.isValid('100000', FombokLocale.zh), isTrue);
      expect(FombokPostalCode.isValid('010000', FombokLocale.zh), isFalse);
    });

    test('every locale cites a source', () {
      for (final locale in FombokLocale.values) {
        expect(FombokPostalCode.sourceFor(locale), isNotEmpty);
      }
    });
  });

  group('FombokEmail', () {
    test('validates format only', () {
      expect(FombokEmail.isValid('dev@example.com'), isTrue);
      expect(FombokEmail.isValid('first.last+tag@sub.example.co.uk'), isTrue);
      expect(FombokEmail.isValid('no-at-sign.example.com'), isFalse);
      expect(FombokEmail.isValid('two@@example.com'), isFalse);
      expect(FombokEmail.isValid('a@b'), isFalse);
      expect(FombokEmail.isValid('a..b@example.com'), isFalse);
      expect(FombokEmail.isValid('a@example..com'), isFalse);
      expect(FombokEmail.isValid('a@-example.com'), isFalse);
      expect(FombokEmail.isValid('a@example.123'), isFalse);
      expect(FombokEmail.isValid(''), isFalse);
    });
  });

  group('FombokDateOnly', () {
    test('parses and formats by locale', () {
      final br = FombokDateOnly.tryParse('31/12/2026', FombokLocale.ptBr);
      expect(br, const FombokDateOnly(2026, 12, 31));
      expect(br!.format(FombokLocale.ptBr), '31/12/2026');
      expect(br.format(FombokLocale.en), '12/31/2026');
      expect(br.format(FombokLocale.ja), '2026/12/31');
      expect(br.format(FombokLocale.zh), '2026-12-31');

      final en = FombokDateOnly.tryParse('12/31/2026', FombokLocale.en);
      expect(en, const FombokDateOnly(2026, 12, 31));
      expect(FombokDateOnly.tryParse('2026-12-31', FombokLocale.fr), en);
      expect(FombokDateOnly.tryParse('31/02/2026', FombokLocale.ptBr), isNull);
      expect(FombokDateOnly.tryParse('29/02/2024', FombokLocale.ptBr), isNotNull);
      expect(FombokDateOnly.mask('31122026', FombokLocale.ptBr), '31/12/2026');
      expect(FombokDateOnly.mask('3112', FombokLocale.ptBr), '31/12');
      expect(FombokDateOnly.mask('20261231', FombokLocale.zh), '2026-12-31');
    });
  });

  group('locale defaults', () {
    test('currency formats and parses in minor units', () {
      expect(
        FombokLocale.ptBr.currency.format(BigInt.from(123456)),
        r'R$ 1.234,56',
      );
      expect(
        FombokLocale.ptBr.currency.parse(r'R$ 1.234,56'),
        BigInt.from(123456),
      );
      expect(FombokLocale.en.currency.format(BigInt.from(123456)), r'$ 1,234.56');
      expect(FombokLocale.en.currency.parse(r'$ 1,234.56'), BigInt.from(123456));
      expect(FombokLocale.es.currency.format(BigInt.from(123456)), '1.234,56 €');
      expect(FombokLocale.fr.currency.format(BigInt.from(123456)), '1 234,56 €');
      expect(FombokLocale.ja.currency.format(BigInt.from(123456)), '¥ 123,456');
      expect(FombokLocale.ja.currency.minorUnits, 0);
      expect(FombokLocale.zh.currency.code, 'CNY');
      expect(FombokLocale.ptBr.currency.format(BigInt.from(-50)), r'-R$ 0,50');
      expect(FombokLocale.en.currency.parse('abc'), isNull);
    });

    test('date patterns', () {
      expect(FombokLocale.ptBr.datePattern, 'dd/MM/yyyy');
      expect(FombokLocale.en.datePattern, 'MM/dd/yyyy');
      expect(FombokLocale.ja.datePattern, 'yyyy/MM/dd');
      expect(FombokLocale.zh.datePattern, 'yyyy-MM-dd');
    });
  });
}
