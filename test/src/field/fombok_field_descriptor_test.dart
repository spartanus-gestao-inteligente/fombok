import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

const _cpfDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'cpf',
  type: FombokFieldType.cpf,
  optional: false,
  inputFormatter: FombokCpfRule.formatInput,
  parser: FombokCpfRule.parse,
  outputFormatter: FombokCpfRule.formatOutput,
  validator: FombokCpfRule.validate,
);

const _optionalEmailDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'email',
  type: FombokFieldType.email,
  optional: true,
  inputFormatter: FombokEmailRule.formatInput,
  parser: FombokEmailRule.parse,
  outputFormatter: FombokEmailRule.formatOutput,
  validator: FombokEmailRule.validate,
  constraints: [FombokConstraint.email()],
);

const _constrainedDescriptor = FombokFieldDescriptor(
  className: 'Person',
  fieldName: 'name',
  type: FombokFieldType.text,
  optional: false,
  inputFormatter: FombokTextRule.formatInput,
  parser: FombokTextRule.parse,
  outputFormatter: FombokTextRule.formatOutput,
  validator: FombokTextRule.validate,
  constraints: [
    FombokConstraint.notNull(),
    FombokConstraint.size(min: 2, max: 10),
    FombokConstraint.pattern(r'^[A-Z][a-z]+$'),
  ],
);

void main() {
  group('FombokFieldDescriptor', () {
    test('formats input, parses and formats output through the type rule', () {
      expect(_cpfDescriptor.formatInput('52998224725'), '529.982.247-25');
      expect(_cpfDescriptor.parse('529.982.247-25'), '52998224725');
      expect(_cpfDescriptor.format('52998224725'), '529.982.247-25');
    });

    test('reports required for a missing value on a mandatory field', () {
      expect(_cpfDescriptor.validate(null), ['required']);
      expect(_cpfDescriptor.validate(''), ['required']);
      expect(_cpfDescriptor.isValid('529.982.247-25'), isTrue);
    });

    test('accepts a missing value on an optional field', () {
      expect(_optionalEmailDescriptor.validate(null), isEmpty);
      expect(_optionalEmailDescriptor.validate(''), isEmpty);
      expect(_optionalEmailDescriptor.validate('ada@example.com'), isEmpty);
      expect(_optionalEmailDescriptor.validate('ada@'), [
        'email',
        'email.invalid',
      ]);
    });

    test('runs the Bean Validation constraints', () {
      expect(_constrainedDescriptor.validate('Ada'), isEmpty);
      expect(_constrainedDescriptor.validate(null), ['notNull']);
      expect(_constrainedDescriptor.validate('A'), ['size', 'pattern']);
      expect(_constrainedDescriptor.validate('Abcdefghijk'), ['size']);
      expect(_constrainedDescriptor.validate('ada'), ['pattern']);
    });

    test('reports the type violation alongside the constraints', () {
      expect(_optionalEmailDescriptor.validate('a..b@example.com'), [
        'email',
        'email.invalid',
      ]);
    });

    test('key is ClassName.fieldName', () {
      expect(_cpfDescriptor.key, 'Person.cpf');
    });
  });

  group('FombokConstraint', () {
    test('size bounds both ends', () {
      const constraint = FombokConstraint.size(min: 1, max: 3);
      expect(constraint.check('ab'), isEmpty);
      expect(constraint.check(''), ['size']);
      expect(constraint.check('abcd'), ['size']);
    });

    test('size counts a list by its elements', () {
      const constraint = FombokConstraint.size(min: 2);
      expect(constraint.check([1, 2]), isEmpty);
      expect(constraint.check([1]), ['size']);
    });

    test('notNull rejects null and blank text', () {
      const constraint = FombokConstraint.notNull();
      expect(constraint.check(null), ['notNull']);
      expect(constraint.check('  '), ['notNull']);
      expect(constraint.check('x'), isEmpty);
    });

    test('pattern uses a regular expression', () {
      const constraint = FombokConstraint.pattern(r'^\d{3}$');
      expect(constraint.check('123'), isEmpty);
      expect(constraint.check('12a'), ['pattern']);
    });

    test('an invalid pattern reports a violation instead of throwing', () {
      const constraint = FombokConstraint.pattern('([a-z');
      expect(constraint.check('abc'), ['pattern']);
    });

    test('an overlong text is rejected without running the expression', () {
      const constraint = FombokConstraint.pattern(r'^[a-z]+$');
      expect(constraint.check('a' * 257), ['pattern']);
      expect(constraint.check('a' * 256), isEmpty);
    });

    test('a nested quantifier or ambiguous repetition pattern is rejected '
        'without running it', () {
      for (final regexp in const [
        r'^(a+)+$',
        r'^(a|aa)+$',
        r'^(?:a|ab)*$',
        r'(a?)+',
        r'(?:a?){2,}',
      ]) {
        final constraint = FombokConstraint.pattern(regexp);
        expect(constraint.check('a' * 40), ['pattern'], reason: regexp);
      }
    });
  });

  group('graphic calendar parameters and database range (0085)', () {
    const dateDescriptor = FombokFieldDescriptor(
      className: 'CalendarModel',
      fieldName: 'calendarDate',
      type: FombokFieldType.date,
      optional: true,
      inputFormatter: FombokDateRule.formatInput,
      parser: FombokDateRule.parse,
      outputFormatter: FombokDateRule.formatOutput,
      validator: FombokDateRule.validate,
      graphicCalendar: true,
      calendarLocale: 'zh-chinese',
      calendarBackgroundColor: 0xFF4E1020,
      calendarArrowColor: 0xFFD9A83F,
      calendarFontColor: 0xFF231318,
      calendarFontFamily: 'DejaVu Serif',
      calendarArrowStyle: 'triangle',
      databaseType: 'mysql',
    );

    test('stores the new date parameters', () {
      expect(dateDescriptor.graphicCalendar, isTrue);
      expect(dateDescriptor.calendarLocale, 'zh-chinese');
      expect(dateDescriptor.calendarBackgroundColor, 0xFF4E1020);
      expect(dateDescriptor.calendarArrowColor, 0xFFD9A83F);
      expect(dateDescriptor.calendarFontColor, 0xFF231318);
      expect(dateDescriptor.calendarFontFamily, 'DejaVu Serif');
      expect(dateDescriptor.calendarArrowStyle, 'triangle');
      expect(
        dateDescriptor.resolvedArrowStyle,
        FombokCalendarArrowStyle.triangle,
      );
      expect(dateDescriptor.databaseType, 'mysql');
      expect(dateDescriptor.resolvedCalendarLocale, 'zh-chinese');
      expect(
        dateDescriptor.resolvedDateRange,
        FombokDatabaseType.mysql.dateRange,
      );
    });

    test('arrow style defaults to double when omitted', () {
      const defaulted = FombokFieldDescriptor(
        className: 'CalendarModel',
        fieldName: 'defaultar',
        type: FombokFieldType.date,
        optional: true,
        inputFormatter: FombokDateRule.formatInput,
        parser: FombokDateRule.parse,
        outputFormatter: FombokDateRule.formatOutput,
        validator: FombokDateRule.validate,
        graphicCalendar: true,
      );
      expect(defaulted.calendarArrowStyle, isNull);
      expect(defaulted.resolvedArrowStyle, FombokCalendarArrowStyle.double);
      expect(FombokCalendarArrowStyle.defaultStyle.wireName, 'double');
      expect(
        FombokCalendarArrowStyle.tryParse('CHEVRONBOLD'),
        FombokCalendarArrowStyle.chevronBold,
      );
      expect(FombokCalendarArrowStyle.tryParse(''), isNull);
      expect(FombokCalendarArrowStyle.tryParse('arrow'), isNull);
    });

    test('calendar locale falls back to the field locale', () {
      const localized = FombokFieldDescriptor(
        className: 'CalendarModel',
        fieldName: 'localizedDate',
        type: FombokFieldType.date,
        optional: true,
        inputFormatter: FombokDateRule.formatInput,
        parser: FombokDateRule.parse,
        outputFormatter: FombokDateRule.formatOutput,
        validator: FombokDateRule.validate,
        locale: 'ja',
      );
      expect(localized.resolvedCalendarLocale, 'ja');
      expect(localized.graphicCalendar, isFalse);
      expect(localized.resolvedDateRange, FombokDatabaseType.dart.dateRange);
    });

    test('rejects MySQL dates before year 1000 and accepts Dart years', () {
      expect(dateDescriptor.validate('2027-05-14'), isEmpty);
      expect(dateDescriptor.validate('1000-01-01'), isEmpty);
      expect(dateDescriptor.validate('0999-12-31'), ['date.range']);
      const dartDescriptor = FombokFieldDescriptor(
        className: 'CalendarModel',
        fieldName: 'dartDate',
        type: FombokFieldType.date,
        optional: true,
        inputFormatter: FombokDateRule.formatInput,
        parser: FombokDateRule.parse,
        outputFormatter: FombokDateRule.formatOutput,
        validator: FombokDateRule.validate,
      );
      expect(dartDescriptor.validate('0001-01-01'), isEmpty);
      expect(dartDescriptor.validate('9999-12-31'), isEmpty);
      expect(dartDescriptor.validate('10000-01-01'), isNotEmpty);
    });
  });

  group('dynamic localeField and currencyField (0072)', () {
    setUp(FombokModelValues.clear);
    tearDown(FombokModelValues.clear);

    FombokFieldDescriptor dynamicDescriptor(
      FombokFieldType type, {
      String fieldName = 'value',
      String? localeField,
      String? currencyField,
    }) {
      final (input, parse, output, validate) = switch (type) {
        FombokFieldType.phone => (
          FombokPhoneRule.formatInput,
          FombokPhoneRule.parse,
          FombokPhoneRule.formatOutput,
          FombokPhoneRule.validate,
        ),
        FombokFieldType.postalCode => (
          FombokPostalCodeRule.formatInput,
          FombokPostalCodeRule.parse,
          FombokPostalCodeRule.formatOutput,
          FombokPostalCodeRule.validate,
        ),
        FombokFieldType.date => (
          FombokDateRule.formatInput,
          FombokDateRule.parse,
          FombokDateRule.formatOutput,
          FombokDateRule.validate,
        ),
        FombokFieldType.money => (
          FombokMoneyRule.formatInput,
          FombokMoneyRule.parse,
          FombokMoneyRule.formatOutput,
          FombokMoneyRule.validate,
        ),
        _ => (
          FombokTextRule.formatInput,
          FombokTextRule.parse,
          FombokTextRule.formatOutput,
          FombokTextRule.validate,
        ),
      };
      return FombokFieldDescriptor(
        className: 'DynamicModel',
        fieldName: fieldName,
        type: type,
        optional: true,
        inputFormatter: input,
        parser: parse,
        outputFormatter: output,
        validator: validate,
        localeField: localeField,
        currencyField: currencyField,
      );
    }

    test('phone follows the locale value at runtime', () {
      final phone = dynamicDescriptor(
        FombokFieldType.phone,
        fieldName: 'phone',
        localeField: 'locale',
      );
      expect(phone.formatInput('11987654321'), '(11) 98765-4321');
      expect(phone.validate('11987654321'), isEmpty);

      FombokModelValues.set('DynamicModel', 'locale', 'en');
      expect(phone.resolvedLocaleTag, 'en');
      expect(phone.formatInput('4155552671'), '(415) 555-2671');
      expect(phone.validate('4155552671'), isEmpty);
      expect(phone.validate('11987654321'), isNotEmpty);

      FombokModelValues.set('DynamicModel', 'locale', 'ja');
      expect(phone.formatInput('09012345678'), '090-1234-5678');
      expect(phone.parse('090-1234-5678'), '09012345678');
    });

    test('postal code follows the locale value at runtime', () {
      final postal = dynamicDescriptor(
        FombokFieldType.postalCode,
        fieldName: 'cep',
        localeField: 'locale',
      );
      expect(postal.validate('01001-000'), isEmpty);
      expect(postal.validate('100-0001'), isNotEmpty);

      FombokModelValues.set('DynamicModel', 'locale', 'ja');
      expect(postal.formatInput('1000001'), '100-0001');
      expect(postal.validate('100-0001'), isEmpty);
      expect(postal.validate('01001-000'), isNotEmpty);

      FombokModelValues.set('DynamicModel', 'locale', 'en');
      expect(postal.validate('94107'), isEmpty);
    });

    test('date pattern follows the locale value at runtime', () {
      final date = dynamicDescriptor(
        FombokFieldType.date,
        fieldName: 'birthDate',
        localeField: 'locale',
      );
      expect(date.resolvedDatePattern, 'dd/MM/yyyy');
      expect(date.formatInput('31121990'), '31/12/1990');

      FombokModelValues.set('DynamicModel', 'locale', 'en');
      expect(date.resolvedDatePattern, 'MM/dd/yyyy');
      expect(date.formatInput('12311990'), '12/31/1990');
      expect(date.validate('12/31/1990'), isEmpty);

      FombokModelValues.set('DynamicModel', 'locale', 'ja');
      expect(date.resolvedDatePattern, 'yyyy/MM/dd');
      expect(date.formatInput('20261231'), '2026/12/31');

      FombokModelValues.set('DynamicModel', 'locale', 'zh');
      expect(date.resolvedDatePattern, 'yyyy-MM-dd');
      expect(date.formatInput('20261231'), '2026-12-31');
    });

    test('money currency and scale follow the value at runtime', () {
      final money = dynamicDescriptor(
        FombokFieldType.money,
        fieldName: 'income',
        currencyField: 'currency',
      );
      expect(money.resolvedCurrency, 'BRL');
      expect(money.resolvedScale, 2);
      expect(money.formatInput('123456'), '1.234,56');
      expect(money.parse('1.234,56'), '1234.56');

      FombokModelValues.set('DynamicModel', 'currency', 'USD');
      expect(money.formatInput('123456'), '1,234.56');
      expect(money.validate('1234.56'), isEmpty);

      FombokModelValues.set('DynamicModel', 'currency', 'JPY');
      expect(money.resolvedScale, 0);
      expect(money.formatInput('123456'), '123,456');
      expect(money.parse('123,456'), '123456');
      expect(money.resolvedPlaceholder, '0');

      FombokModelValues.set('DynamicModel', 'currency', 'CNY');
      expect(money.formatInput('123456'), '1,234.56');
      expect(money.resolvedPlaceholder, '0.00');
    });

    test('empty store falls back to the annotation defaults', () {
      final date = dynamicDescriptor(
        FombokFieldType.date,
        fieldName: 'birthDate',
        localeField: 'locale',
      );
      FombokModelValues.set('DynamicModel', 'locale', '');
      expect(date.resolvedLocaleTag, 'pt-BR');
      expect(date.resolvedDatePattern, 'dd/MM/yyyy');
    });

    test('defaultMessageFor never returns a raw violation code', () {
      final email = dynamicDescriptor(FombokFieldType.phone);
      expect(email.defaultMessageFor('notNull'), 'Required field');
      expect(email.defaultMessageFor('email'), 'Invalid email address');
      expect(email.defaultMessageFor('email.invalid'), 'Invalid email address');
      expect(email.defaultMessageFor('phone.format'), 'Invalid phone number');
      expect(email.defaultMessageFor('phone.invalid'), 'Invalid phone number');
      expect(
        email.defaultMessageFor('postalCode.invalid'),
        'Invalid postal code',
      );
      expect(email.defaultMessageFor('money.invalid'), 'Invalid amount');
      expect(email.defaultMessageFor('date.invalid'), 'Invalid date');
      expect(email.defaultMessageFor('anything'), 'Invalid value');
    });
  });
}
