import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/phone/fombok_phone.dart';
import 'package:test/test.dart';

void main() {
  group('FombokPhone', () {
    test('parses Brazil, exposes DDI and DDD and both formats', () {
      final phone = FombokPhone.tryParse(
        '(11) 98765-4321',
        locale: FombokLocale.ptBr,
      );
      expect(phone, isNotNull);
      expect(phone!.countryCallingCode, '55');
      expect(phone.ddi, '55');
      expect(phone.areaCode, '11');
      expect(phone.ddd, '11');
      expect(phone.national, '(11) 98765-4321');
      expect(phone.international, '+55 11 98765-4321');
      expect(phone.e164, '+5511987654321');
    });

    test('parses the other five locales', () {
      final us = FombokPhone.tryParse(
        '415-555-2671',
        locale: FombokLocale.en,
      );
      expect(us!.countryCallingCode, '1');
      expect(us.areaCode, '415');
      expect(us.national, '(415) 555-2671');

      final es = FombokPhone.tryParse('612 34 56 78', locale: FombokLocale.es);
      expect(es!.countryCallingCode, '34');
      expect(es.national, '612 34 56 78');

      final fr = FombokPhone.tryParse(
        '06 11 22 33 44',
        locale: FombokLocale.fr,
      );
      expect(fr!.countryCallingCode, '33');
      expect(fr.national, '06 11 22 33 44');
      expect(fr.international, '+33 6 11 22 33 44');

      final jp = FombokPhone.tryParse(
        '090-1234-5678',
        locale: FombokLocale.ja,
      );
      expect(jp!.countryCallingCode, '81');
      expect(jp.national, '090-1234-5678');

      final zh = FombokPhone.tryParse(
        '138 0013 8000',
        locale: FombokLocale.zh,
      );
      expect(zh!.countryCallingCode, '86');
      expect(zh.national, '138 0013 8000');
    });

    test('rejects invalid numbers and numbers of another region', () {
      expect(
        FombokPhone.isValid('119876', locale: FombokLocale.ptBr),
        isFalse,
      );
      expect(
        FombokPhone.isValid('+55 11 98765-4321', locale: FombokLocale.en),
        isFalse,
      );
      expect(
        FombokPhone.isValid('0000000000', locale: FombokLocale.en),
        isFalse,
      );
    });

    test('formats AsYouType one digit at a time for Brazil', () {
      const typed = '11987654321';
      final steps = <String>[];
      var current = '';
      for (final digit in typed.split('')) {
        current += digit;
        steps.add(
          FombokPhone.formatAsYouType(current, locale: FombokLocale.ptBr),
        );
      }
      expect(steps.first, '1');
      expect(steps[1], '(11)');
      expect(steps[2], '(11) 9');
      expect(steps.last, '(11) 98765-4321');
    });

    test('formats AsYouType one digit at a time for France', () {
      const typed = '0611223344';
      var current = '';
      final steps = <String>[];
      for (final digit in typed.split('')) {
        current += digit;
        steps.add(
          FombokPhone.formatAsYouType(current, locale: FombokLocale.fr),
        );
      }
      expect(steps.first, '0');
      expect(steps[1], '06');
      expect(steps.last, '06 11 22 33 44');
    });

    test('formats AsYouType for the United States, Spain, Japan and China', () {
      expect(
        FombokPhone.formatAsYouType('4155552671', locale: FombokLocale.en),
        '(415) 555-2671',
      );
      expect(
        FombokPhone.formatAsYouType('612345678', locale: FombokLocale.es),
        '612 34 56 78',
      );
      expect(
        FombokPhone.formatAsYouType('09012345678', locale: FombokLocale.ja),
        '090-1234-5678',
      );
      expect(
        FombokPhone.formatAsYouType('13800138000', locale: FombokLocale.zh),
        '138 0013 8000',
      );
    });

    test('formats international input while typing', () {
      expect(
        FombokPhone.formatAsYouType('+5511987654321', locale: FombokLocale.ptBr),
        '+55 11 98765-4321',
      );
    });
  });
}
