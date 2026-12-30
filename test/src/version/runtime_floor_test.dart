import 'package:fombok/fombok.dart';
import 'package:fombok/src/version/runtime_floor.dart';
import 'package:test/test.dart';

/// The runtime floor of decisions 0054, 0020 and 0036.
///
/// The message itself is pinned by fombok_versions_test.dart. This file pins
/// the behaviour of the check: what is refused, what is accepted and what the
/// refused caller actually sees.
void main() {
  group('ensureRuntimeSupported', () {
    test('a dart version below the floor is refused with the acrostic line', () {
      const belowFloor = ['3.10.0', '3.13.0', '3.13.6'];

      for (final version in belowFloor) {
        expect(
          () => ensureRuntimeSupported(dartVersion: version),
          throwsA(
            isA<FombokVersionFloorException>().having(
              (error) => error.message,
              'message',
              FombokVersions.floorFailure(version),
            ),
          ),
          reason: 'dart $version is below the floor ${FombokVersions.minDart}',
        );
      }
    });

    test('the floor itself and every newer dart version are accepted', () {
      const atOrAboveFloor = ['3.13.7', '3.13.8', '3.14.0', '4.0.0'];

      for (final version in atOrAboveFloor) {
        expect(
          () => ensureRuntimeSupported(dartVersion: version),
          returnsNormally,
          reason: 'dart $version is at or above the floor ${FombokVersions.minDart}',
        );
      }
    });

    test('the refusal carries the required and the found version', () {
      expect(
        FombokVersions.floorFailure('3.13.0'),
        'Flutter ${FombokVersions.minFlutter} upgrade; cannot keep your old '
        '3.13.0 unsupported generation. Old output goes legacy, exit.',
      );
    });

    test('the refusal is one line and prints no stack trace', () {
      try {
        ensureRuntimeSupported(dartVersion: '3.10.0');
        fail('a dart version below the floor should be refused');
      } on FombokVersionFloorException catch (error) {
        expect(error.toString(), error.message);
        expect(error.toString().contains('\n'), isFalse);
      }
    });

    test('the running sdk of this machine is at the floor, so it is accepted', () {
      expect(ensureRuntimeSupported, returnsNormally);
      expect(
        FombokVersions.atLeast(
          FombokVersions.numberIn('3.13.7 (stable) on linux'),
          FombokVersions.minDart,
        ),
        isTrue,
      );
    });
  });
}
