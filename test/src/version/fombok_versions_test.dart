import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokVersions', () {
    test('floor error is the approved acrostic sentence', () {
      final message = FombokVersions.floorError(
        required: '3.24',
        found: '3.10',
      );
      expect(
        message,
        'Flutter 3.24 upgrade; cannot keep your old 3.10 unsupported '
        'generation. Old output goes legacy, exit.',
      );
    });

    test('floor error carries thirteen words and the acrostic survives', () {
      final message = FombokVersions.floorFailure('3.10.5');
      final words = message
          .replaceAll(FombokVersions.minFlutter, '')
          .replaceAll('3.10.5', '')
          .split(RegExp(r'[\s;.]+'))
          .where((word) => word.isNotEmpty)
          .toList();
      expect(words, hasLength(13));
      final initials = words.map((word) => word[0]).join().toLowerCase();
      expect(initials, 'fuckyougoogle');
    });

    test('floor error is one line', () {
      expect(FombokVersions.floorFailure('3.10').contains('\n'), isFalse);
    });

    test('atLeast compares dotted numbers', () {
      expect(FombokVersions.atLeast('3.14.4', '3.14.4'), isTrue);
      expect(FombokVersions.atLeast('3.15.0', '3.14.4'), isTrue);
      expect(FombokVersions.atLeast('3.14.3', '3.14.4'), isFalse);
      expect(FombokVersions.atLeast('3.9.9', '3.13.0'), isFalse);
    });

    test('numberIn reads the version out of a platform string', () {
      expect(
        FombokVersions.numberIn('3.14.4 (stable) (Mon Dec 21 2026) on linux'),
        '3.14.4',
      );
    });
  });
}
