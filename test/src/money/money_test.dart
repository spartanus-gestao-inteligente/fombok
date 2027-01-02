import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokMoney', () {
    test('parses a plain decimal string into scaled units', () {
      final money = FombokMoney.parse('1234.56');
      expect(money.minorUnits, BigInt.from(123456));
      expect(money.scale, 2);
      expect(money.currency, 'BRL');
      expect(money.toWireString(), '1234.56');
    });

    test('keeps a negative amount and its scale', () {
      final money = FombokMoney.parse('-0.05');
      expect(money.minorUnits, BigInt.from(-5));
      expect(money.scale, 2);
      expect(money.toWireString(), '-0.05');
      expect(money.isNegative, isTrue);
    });

    test('two decimals round trip with zero precision loss', () {
      for (final wire in [
        '0.01',
        '0.10',
        '0.29',
        '19.99',
        '1234.56',
        '1234567.89',
      ]) {
        expect(FombokMoney.parse(wire).toWireString(), wire);
      }
    });

    test('bigger than double precision keeps every digit', () {
      const wire = '123456789012345678901234567890.12';
      expect(FombokMoney.parse(wire).toWireString(), wire);
    });

    test('rejects an exponent so a double shape is never guessed', () {
      expect(() => FombokMoney.parse('1E+2'), throwsFormatException);
      expect(() => FombokMoney.parse('12,34'), throwsFormatException);
      expect(() => FombokMoney.parse('abc'), throwsFormatException);
    });

    test('adds and subtracts with exact cents', () {
      final a = FombokMoney.parse('0.10');
      final b = FombokMoney.parse('0.20');
      expect((a + b).toWireString(), '0.30');
      expect((b - a).toWireString(), '0.10');
    });

    test('aligns scales when comparing and combining', () {
      expect(FombokMoney.parse('12.5'), FombokMoney.parse('12.50'));
      expect(
        FombokMoney.parse('12.5').hashCode,
        FombokMoney.parse('12.50').hashCode,
      );
      expect(
        (FombokMoney.parse('12.5') + FombokMoney.parse('0.05')).toWireString(),
        '12.55',
      );
    });

    test('refuses to combine different currencies', () {
      final real = FombokMoney.parse('1.00', currency: 'BRL');
      final dollar = FombokMoney.parse('1.00', currency: 'USD');
      expect(() => real + dollar, throwsArgumentError);
      expect(() => real.compareTo(dollar), throwsArgumentError);
    });

    test('rejects a wire text longer than the limit', () {
      expect(
        () => FombokMoney.parse('1' * (FombokMoney.maxWireLength + 1)),
        throwsFormatException,
      );
    });

    test('rejects a scale beyond the limit in parse', () {
      expect(
        () => FombokMoney.parse('1.${'0' * (FombokMoney.maxScale + 1)}'),
        throwsFormatException,
      );
      expect(
        () => FombokMoney.parse('1.${'0' * FombokMoney.maxScale}'),
        returnsNormally,
      );
    });

    test('refuses to combine scales beyond the limit', () {
      final hugeScale = FombokMoney(
        minorUnits: BigInt.one,
        scale: FombokMoney.maxScale + 1,
        currency: FombokMoney.defaultCurrency,
      );
      final one = FombokMoney.parse('1');
      expect(() => hugeScale + one, throwsArgumentError);
      expect(() => one + hugeScale, throwsArgumentError);
      expect(() => hugeScale.compareTo(one), throwsArgumentError);
    });

    test('rejects a negative scale', () {
      expect(
        () => FombokMoney(minorUnits: BigInt.one, scale: -1, currency: 'BRL'),
        throwsA(isA<AssertionError>()),
      );
      expect(() => FombokMoney.zero(scale: -1), throwsArgumentError);
      expect(
        () => FombokMoney.fromUnits(BigInt.one, scale: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('zero keeps the default scale', () {
      final zero = FombokMoney.zero();
      expect(zero.isZero, isTrue);
      expect(zero.toWireString(), '0.00');
    });
  });

  group('FombokMoneyHook', () {
    test('decodes with the currency declared on the field', () {
      const hook = FombokMoneyHook(currency: 'USD');
      final value = hook.beforeDecode('12.50');
      expect(value, isA<FombokMoney>());
      final money = value! as FombokMoney;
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
      expect(mapper.encode(FombokMoney.parse('1234.56')), '1234.56');
    });

    test('rejects a double over the wire', () {
      expect(() => mapper.decode(1234.56), throwsFormatException);
    });
  });
}
