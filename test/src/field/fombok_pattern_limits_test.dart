import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/field/fombok_pattern_limits.dart';

void main() {
  group('fombokPatternHasNestedQuantifier (decision 0069)', () {
    test('reports a repeated group that already repeats', () {
      for (final pattern in <String>[
        r'^(\w+)+$',
        r'^(a*)*$',
        r'(a+)*',
        r'(?:a+)+',
        r'((a+)+)+',
        r'(a+){2,}',
        r'^(a|aa)+$',
        r'^(?:a|aa)*$',
        r'^(a|ab)+$',
        r'^(a|aa){2,}$',
        r'(a?)+',
        r'(?:a?){2,}',
        r'((a|aa))+',
        r'((ab)?)+',
        r'^((a+))+$',
      ]) {
        expect(
          fombokPatternHasNestedQuantifier(pattern),
          isTrue,
          reason: pattern,
        );
      }
    });

    test('accepts ordinary patterns and group prefixes', () {
      for (final pattern in <String>[
        r'^[A-Z][a-z]+$',
        r'^\d{3}$',
        r'(ab)+',
        r'(?:ab)+',
        r'(?=a+)b',
        r'^[a-z]+@[a-z]+$',
        r'^\(a+\)+$',
        r'^[(a+)]+$',
        r'^\d{1,3}(\.\d{3})*$',
      ]) {
        expect(
          fombokPatternHasNestedQuantifier(pattern),
          isFalse,
          reason: pattern,
        );
      }
    });
  });
}
