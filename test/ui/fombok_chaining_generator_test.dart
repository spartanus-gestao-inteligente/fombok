import 'dart:io';

import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fombok chaining generator', () {
    test('the checked in chaining library is the generator output', () {
      final checkedIn = File('lib/src/ui/chaining/fombok_chaining.dart')
          .readAsStringSync();
      expect(checkedIn, fombokChainingCode());
    });

    test('the switch generate.mix turns the library off by default', () {
      expect(fombokChainingLibrary(mixEnabled: false), isNull);
      expect(fombokChainingLibrary(mixEnabled: true), fombokChainingCode());
    });

    test('every helper is an extension method on Widget over Mix', () {
      final code = fombokChainingCode();
      expect(code, contains('extension FombokWidgetChaining on Widget'));
      for (final method in fombokChainingMethods) {
        expect(code, contains(method.signature));
        expect(method.expression, contains('BoxStyler()'));
      }
    });
  });
}
