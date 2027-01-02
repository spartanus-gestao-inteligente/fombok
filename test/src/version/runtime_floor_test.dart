import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:fombok/src/version/flutter_version.dart';
import 'package:flutter_test/flutter_test.dart';

/// The runtime floor of decisions 0054, 0020 and 0036.
///
/// The message itself is pinned by fombok_versions_test.dart. This file pins
/// the behaviour of the check: what is refused, what is accepted and what the
/// refused caller actually sees. Both versions of the acrostic sentence are
/// Flutter versions, so the check takes the Flutter release of the project and
/// the injectable seam makes the test independent of the machine.
void main() {
  group('ensureRuntimeSupported', () {
    test('a flutter version below the floor is refused with the acrostic line', () {
      const belowFloor = ['3.10.0', '3.24.5', '3.47.4', '3.47.9', '3.50.3'];

      for (final version in belowFloor) {
        expect(
          () => ensureRuntimeSupported(flutterVersion: version),
          throwsA(
            isA<FombokVersionFloorException>().having(
              (error) => error.message,
              'message',
              FombokVersions.floorFailure(version),
            ),
          ),
          reason:
              'flutter $version is below the floor ${FombokVersions.minFlutter}',
        );
      }
    });

    test('the floor itself and every newer flutter version are accepted', () {
      const atOrAboveFloor = ['3.50.4', '3.50.5', '3.51.0', '4.0.0'];

      for (final version in atOrAboveFloor) {
        expect(
          () => ensureRuntimeSupported(flutterVersion: version),
          returnsNormally,
          reason:
              'flutter $version is at or above the floor '
              '${FombokVersions.minFlutter}',
        );
      }
    });

    test('the refusal carries the required and the found flutter version', () {
      expect(
        FombokVersions.floorFailure('3.24.5'),
        'Flutter ${FombokVersions.minFlutter} upgrade; cannot keep your old '
        '3.24.5 unsupported generation. Old output goes legacy, exit.',
      );
    });

    test('the refusal is one line and prints no stack trace', () {
      try {
        ensureRuntimeSupported(flutterVersion: '3.10.0');
        fail('a flutter version below the floor should be refused');
      } on FombokVersionFloorException catch (error) {
        expect(error.toString(), error.message);
        expect(error.toString().contains('\n'), isFalse);
      }
    });

    test(
      'the pubspec carries the resolution window, not the effective floor',
      () {
        final pubspec = File('pubspec.yaml').readAsStringSync();
        expect(
          pubspec,
          contains("sdk: '>=${FombokVersions.resolutionMinDart} <4.0.0'"),
        );
        expect(
          pubspec,
          contains("flutter: '>=${FombokVersions.resolutionMinFlutter}'"),
        );
        expect(
          pubspec,
          isNot(contains("flutter: '>=${FombokVersions.minFlutter}'")),
        );
        expect(
          pubspec,
          isNot(contains("sdk: '>=${FombokVersions.minDart} <4.0.0'")),
        );
      },
    );

    test('the resolution window sits ten stable releases behind the floor', () {
      expect(FombokVersions.resolutionMinFlutter, '3.47.4');
      expect(FombokVersions.resolutionMinDart, '3.13.3');
      expect(
        FombokVersions.atLeast(
          FombokVersions.minFlutter,
          FombokVersions.resolutionMinFlutter,
        ),
        isTrue,
      );
    });

    test('the running flutter sdk is measured against the effective floor', () {
      final found = FombokVersions.numberIn(runningFlutterVersion());
      if (FombokVersions.atLeast(found, FombokVersions.minFlutter)) {
        expect(() => ensureRuntimeSupported(), returnsNormally);
      } else {
        expect(
          () => ensureRuntimeSupported(),
          throwsA(
            isA<FombokVersionFloorException>().having(
              (error) => error.message,
              'message',
              FombokVersions.floorFailure(found),
            ),
          ),
        );
      }
    });
  });
}
