import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/builder/generated_file_header.dart';
import 'package:fombok/src/builder/generated_literal.dart';

void main() {
  group('generated text safety (decision 0069)', () {
    test('the header replaces control characters in the source path', () {
      final header = generatedFileHeader('lib/a\n// injected\r\tname.dart');
      expect(header, contains('// Source: lib/a // injected  name.dart\n'));
      expect(
        header.split('\n').where((line) => line.startsWith('// Source:')),
        hasLength(1),
      );
      expect(header, isNot(contains('injected\r')));
    });

    test('the Dart literal escapes quotes, backslash, dollar and controls', () {
      final literal = dartStringLiteral("a'b\"c\$d\\e\nf");
      expect(literal, startsWith('"'));
      expect(literal, endsWith('"'));
      expect(literal, isNot(contains('\n')));
      expect(literal, contains(r'\"'));
      expect(literal, contains(r'\$'));
      expect(literal, contains(r'\\'));
      expect(literal, contains(r'\n'));
    });
  });
}
