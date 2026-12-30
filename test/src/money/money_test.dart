import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('parses a plain decimal string into scaled units', () {
      final money = Money.parse('1234.56');
      expect(money.minorUnits, BigInt.from(123456));
      expect(money.scale, 2);
      expect(money.currency, 'BRL');
      expect(money.toWireString(), '1234.56');
    });

    test('keeps a negative amount and its scale', () {
      final money = Money.parse('-0.05');
      expect(money.minorUnits, BigInt.from(-5));
      expect(money.scale, 2);
      expect(money.toWireString(), '-0.05');
      expect(money.isNegative, isTrue);
    });

    test('two decimals round trip with zero precision loss', () {
      for (final wire in ['0.01', '0.10', '0.29', '19.99', '1234.56', '1234567.89']) {
        expect(Money.parse(wire).toWireString(), wire);
      }
    });

    test('bigger than double precision keeps every digit', () {
      const wire = '123456789012345678901234567890.12';
      expect(Money.parse(wire).toWireString(), wire);
    });

    test('rejects an exponent so a double shape is never guessed', () {
      expect(() => Money.parse('1E+2'), throwsFormatException);
      expect(() => Money.parse('12,34'), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
    });

    test('adds and subtracts with exact cents', () {
      final a = Money.parse('0.10');
      final b = Money.parse('0.20');
      expect((a + b).toWireString(), '0.30');
      expect((b - a).toWireString(), '0.10');
    });

    test('aligns scales when comparing and combining', () {
      expect(Money.parse('12.5'), Money.parse('12.50'));
      expect(Money.parse('12.5').hashCode, Money.parse('12.50').hashCode);
      expect((Money.parse('12.5') + Money.parse('0.05')).toWireString(), '12.55');
    });

    test('refuses to combine different currencies', () {
      final real = Money.parse('1.00', currency: 'BRL');
      final dollar = Money.parse('1.00', currency: 'USD');
      expect(() => real + dollar, throwsArgumentError);
      expect(() => real.compareTo(dollar), throwsArgumentError);
    });

    test('rejects a wire text longer than the limit', () {
      expect(
        () => Money.parse('1' * (Money.maxWireLength + 1)),
        throwsFormatException,
      );
    });

    test('rejects a scale beyond the limit in parse', () {
      expect(
        () => Money.parse('1.${'0' * (Money.maxScale + 1)}'),
        throwsFormatException,
      );
      expect(
        () => Money.parse('1.${'0' * Money.maxScale}'),
        returnsNormally,
      );
    });

    test('refuses to combine scales beyond the limit', () {
      final hugeScale = Money(
        minorUnits: BigInt.one,
        scale: Money.maxScale + 1,
        currency: Money.defaultCurrency,
      );
      final one = Money.parse('1');
      expect(() => hugeScale + one, throwsArgumentError);
      expect(() => one + hugeScale, throwsArgumentError);
      expect(() => hugeScale.compareTo(one), throwsArgumentError);
    });

    test('rejects a negative scale', () {
      expect(
        () => Money(minorUnits: BigInt.one, scale: -1, currency: 'BRL'),
        throwsA(isA<AssertionError>()),
      );
      expect(() => Money.zero(scale: -1), throwsArgumentError);
      expect(
        () => Money.fromUnits(BigInt.one, scale: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('zero keeps the default scale', () {
      final zero = Money.zero();
      expect(zero.isZero, isTrue);
      expect(zero.toWireString(), '0.00');
    });
  });

  group('FombokMoneyHook', () {
    test('decodes with the currency declared on the field', () {
      const hook = FombokMoneyHook(currency: 'USD');
      final value = hook.beforeDecode('12.50');
      expect(value, isA<Money>());
      final money = value! as Money;
      expect(money.currency, 'USD');
      expect(money.minorUnits, BigInt.from(1250));
      expect(hook.beforeDecode(null), isNull);
    });
  });

  group('FombokMoneyMapper', () {
    const mapper = FombokMoneyMapper();

    test('decodes a Jackson BigDecimal string', () {
      final money = mapper.decode('1234.56');
      expect(money.minorUnits, BigInt.from(123456));
    });

    test('encodes to the plain decimal string', () {
      expect(mapper.encode(Money.parse('1234.56')), '1234.56');
    });

    test('rejects a double over the wire', () {
      expect(() => mapper.decode(1234.56), throwsFormatException);
    });
  });
}
