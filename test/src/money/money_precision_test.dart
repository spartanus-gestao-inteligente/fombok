/// FombokMoney behaviour: exact decimals, never a double (decision 0042).
///
/// Jackson sends a `BigDecimal` as a plain decimal string and FombokMoney holds it as
/// scaled integer units in a [BigInt] plus the currency code, so two decimals
/// round trip with zero precision loss and no floating point value takes part
/// in the path. The tests here pin that contract, including the source level
/// guard that keeps `double` out of the money path and the rejection of an
/// exponent, which a double shaped payload would carry.
library;

import 'dart:convert' show jsonDecode;
import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/project_paths.dart';

/// The Dart code of [source] with its comments and its string literals removed,
/// so a guard about the code is not fooled by the documentation or by a message
/// that talks about the forbidden type.
String codeWithoutCommentsOrStrings(String source) {
  final withoutComments = source
      .split('\n')
      .where((line) {
        final trimmed = line.trimLeft();
        return !trimmed.startsWith('//') && !trimmed.startsWith('///');
      })
      .join('\n');
  return withoutComments
      .replaceAll(RegExp(r"'''[\s\S]*?'''"), "''")
      .replaceAll(RegExp(r'"""[\s\S]*?"""'), "''")
      .replaceAll(RegExp(r"'(\\.|[^'\\])*'"), "''")
      .replaceAll(RegExp(r'"(\\.|[^"\\])*"'), "''");
}

void main() {
  group('FombokMoney keeps the amount as BigInt minor units', () {
    test('the minor units are a BigInt, never a double', () {
      final money = FombokMoney.parse('1234.56');
      expect(money.minorUnits, isA<BigInt>());
      expect(money.minorUnits, BigInt.from(123456));
      expect(money.minorUnits, isNot(isA<double>()));
    });

    test('an amount far beyond double precision keeps every digit', () {
      const wire = '123456789012345678901234567890.12';
      final money = FombokMoney.parse(wire);
      expect(
        money.minorUnits,
        BigInt.parse('12345678901234567890123456789012'),
      );
      expect(money.toWireString(), wire);
    });

    test('addition and subtraction stay exact beyond the 64 bit range', () {
      final almost = FombokMoney.parse('92233720368547758.07');
      final cent = FombokMoney.parse('0.01');
      expect((almost + cent).toWireString(), '92233720368547758.08');
      expect(((almost + cent) - cent).toWireString(), '92233720368547758.07');
    });

    test('every cent of a long list survives the round trip', () {
      for (var cents = 0; cents < 2000; cents++) {
        final wire =
            '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
        expect(
          FombokMoney.parse(wire).toWireString(),
          wire,
          reason: 'The amount "$wire" must round trip unchanged.',
        );
      }
    });

    test('trailing zeros are kept, so a scale is never silently changed', () {
      expect(FombokMoney.parse('1.50').toWireString(), '1.50');
      expect(FombokMoney.parse('1.50').scale, 2);
      expect(FombokMoney.parse('1.500').toWireString(), '1.500');
      expect(FombokMoney.parse('1.500').scale, 3);
      expect(FombokMoney.parse('7').toWireString(), '7');
      expect(FombokMoney.parse('7').scale, 0);
    });

    test('the wire string never carries an exponent', () {
      final huge = FombokMoney(
        minorUnits: BigInt.parse('1${'0' * 30}'),
        scale: 2,
        currency: 'BRL',
      );
      expect(huge.toWireString(), isNot(contains('E')));
      expect(huge.toWireString(), isNot(contains('e')));

      final tiny = FombokMoney.parse('0.00000001');
      expect(tiny.toWireString(), '0.00000001');
      expect(tiny.toWireString(), isNot(contains('E')));
    });
  });

  group('FombokMoney.parse rejects what is not a plain decimal', () {
    test('rejects every shape of exponent', () {
      for (final wire in <String>[
        '1E+2',
        '1e2',
        '1E2',
        '-1.5E+3',
        '1E-2',
        '2.5e1',
      ]) {
        expect(
          () => FombokMoney.parse(wire),
          throwsFormatException,
          reason: 'The exponent form "$wire" must be rejected, never guessed.',
        );
      }
    });

    test('rejects text, separators and incomplete numbers', () {
      for (final wire in <String>[
        'abc',
        '12,34',
        '1.2.3',
        '.5',
        '1.',
        '',
        ' ',
        '--1',
      ]) {
        expect(
          () => FombokMoney.parse(wire),
          throwsFormatException,
          reason: '"$wire" is not a plain decimal string.',
        );
      }
    });

    test('accepts a leading sign and surrounding spaces', () {
      expect(FombokMoney.parse('  -0.05  ').toWireString(), '-0.05');
      expect(FombokMoney.parse('+2.50').toWireString(), '2.50');
      expect(FombokMoney.parse('0').toWireString(), '0');
    });

    test('the rejection message names the shape it expects', () {
      expect(
        () => FombokMoney.parse('1E+2'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            allOf(contains('plain decimal'), contains('1E+2')),
          ),
        ),
      );
    });
  });

  group('no double takes part in the money path', () {
    test('the guard itself notices a double and ignores a message about one', () {
      // The guard below is only worth something if it can fail, so it is
      // exercised here against a snippet that really uses the type and against
      // one that only mentions it in a message.
      expect(
        RegExp(r'\bdouble\b')
            .hasMatch(codeWithoutCommentsOrStrings('double amount;')),
        isTrue,
      );
      expect(
        RegExp(r'\bdouble\b').hasMatch(
          codeWithoutCommentsOrStrings("throw 'A double is never accepted';"),
        ),
        isFalse,
      );
      expect(
        RegExp(r'\bdouble\b').hasMatch(
          codeWithoutCommentsOrStrings(
            '/// no double in this path\nint x = 1;',
          ),
        ),
        isFalse,
      );
    });

    test('the money source file uses no double', () {
      final source = codeWithoutCommentsOrStrings(
        readProjectFile('lib/src/money/money.dart'),
      );
      expect(
        RegExp(r'\bdouble\b').hasMatch(source),
        isFalse,
        reason:
            'Decision 0042: no double participates anywhere in the money '
            'path. A double in the code of lib/src/money/money.dart is a defect.',
      );
      expect(
        source,
        contains('BigInt'),
        reason: 'The amount has to be held as scaled BigInt units.',
      );
    });

    test('the money rule of the field descriptors rejects a double value', () {
      expect(FombokMoneyRule.validate(1234.56), <String>['money.double']);
      expect(FombokMoneyRule.validate('1234.56'), isEmpty);
    });

    test('the mapper refuses a double and any other floating point shape', () {
      const mapper = FombokMoneyMapper();
      expect(() => mapper.decode(1234.56), throwsFormatException);
      expect(() => mapper.decode(0.1), throwsFormatException);
      expect(
        () => mapper.decode(1234.56),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('double'),
          ),
        ),
      );
    });
  });

  group('FombokMoneyMapper', () {
    const mapper = FombokMoneyMapper();

    test('reads the Jackson BigDecimal string and writes it back', () {
      expect(mapper.decode('1234.56').minorUnits, BigInt.from(123456));
      expect(mapper.encode(FombokMoney.parse('1234.56')), '1234.56');
    });

    test('keeps the currency it was configured with', () {
      const dollar = FombokMoneyMapper(currency: 'USD');
      expect(dollar.decode('10.00').currency, 'USD');
      expect(mapper.decode('10.00').currency, FombokMoney.defaultCurrency);
    });

    test('reads a whole number without inventing decimals', () {
      expect(mapper.decode(7).toWireString(), '7');
      expect(mapper.decode(7).scale, 0);
    });

    test('returns a FombokMoney untouched', () {
      final money = FombokMoney.parse('9.99');
      expect(identical(mapper.decode(money), money), isTrue);
    });

    test('reads every amount of the real Spring account payload', () {
      final payload = File('$springFixtureFolder/money_account.json');
      expect(
        payload.existsSync(),
        isTrue,
        reason: 'The Spring money fixture of decision 0042 is missing.',
      );
      final decoded = Map<String, dynamic>.from(
        jsonDecode(payload.readAsStringSync()) as Map,
      );
      for (final key in <String>[
        'balance',
        'overdraftLimit',
        'fee',
        'largeAmount',
      ]) {
        final wire = decoded[key] as String;
        expect(
          FombokMoney.parse(wire).toWireString(),
          wire,
          reason: 'The Spring amount "$key": "$wire" must round trip exactly.',
        );
      }
      expect(
        FombokMoney.parse(decoded['largeAmount'] as String).minorUnits,
        BigInt.parse('12345678901234567890123456789012'),
      );
      expect(FombokMoney.parse(decoded['fee'] as String).isNegative, isTrue);
      expect(
        FombokMoney.parse(decoded['overdraftLimit'] as String).isZero,
        isTrue,
      );
    });
  });
}
