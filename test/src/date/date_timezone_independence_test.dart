/// Dates without timezone drift (decision 0042).
///
/// A Spring `LocalDateTime` has no timezone: it is a civil date and time, the
/// same wall clock everywhere. Decision 0042 asks for a test that asserts a
/// naive datetime is not shifted by the device timezone, so this file proves it
/// the only way that is honest in Dart: the same payload is read by child
/// processes started in four different device zones, and the answers have to be
/// identical. The explicit opt-in conversion to a device `DateTime` is checked
/// in the same run, because that is the one place the device zone is allowed
/// to appear.
library;

import 'dart:convert';
import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:test/test.dart';

import '../../support/project_paths.dart';

/// The device zones the same payload is read in. They were chosen to cover a
/// zero offset, a negative offset, the largest positive offset in use and a
/// half hour offset, which is where a hidden shift usually shows up.
const List<String> probeTimezones = <String>[
  'UTC',
  'America/Sao_Paulo',
  'Pacific/Kiritimati',
  'Asia/Kolkata',
];

/// Runs the timezone probe of the package in a child process with [timezone]
/// as the device zone, and returns the JSON answer it printed.
Future<Map<String, dynamic>> readPayloadIn(String timezone) async {
  final result = await Process.run(
    'dart',
    <String>[
      'run',
      '--packages=${projectPath('.dart_tool/package_config.json')}',
      projectPath('test/support/timezone_probe.dart'),
    ],
    environment: <String, String>{'TZ': timezone},
    includeParentEnvironment: true,
  );
  if (result.exitCode != 0) {
    throw StateError(
      'The timezone probe failed in $timezone with exit code '
      '${result.exitCode}.\n${result.stdout}\n${result.stderr}',
    );
  }
  return Map<String, dynamic>.from(jsonDecode(result.stdout as String) as Map);
}

/// Whether the child process probe can run at all in this environment.
bool get _probeAvailable {
  final executable = File(Platform.resolvedExecutable);
  return executable.existsSync() &&
      File(projectPath('.dart_tool/package_config.json')).existsSync() &&
      File(projectPath('test/support/timezone_probe.dart')).existsSync();
}

void main() {
  group(
    'a naive LocalDateTime is not shifted by the device timezone (0042)',
    () {
      test(
        'the components and the text are identical in every device zone',
        () async {
          if (!_probeAvailable) {
            markTestSkipped(
              'The dart executable or the package configuration is not available, '
              'so the child process probe cannot run.',
            );
            return;
          }
          final answers = <String, Map<String, dynamic>>{};
          for (final timezone in probeTimezones) {
            answers[timezone] = await readPayloadIn(timezone);
          }

          final reference = answers[probeTimezones.first]!;
          for (final timezone in probeTimezones.skip(1)) {
            final answer = answers[timezone]!;
            expect(
              answer['naiveComponents'],
              reference['naiveComponents'],
              reason:
                  'The components of a naive LocalDateTime changed between '
                  '${probeTimezones.first} and $timezone.',
            );
            expect(answer['naiveIso'], reference['naiveIso']);
            expect(answer['naiveDatePart'], reference['naiveDatePart']);
            expect(answer['localDateIso'], reference['localDateIso']);
            expect(
              answer['localDateComponents'],
              reference['localDateComponents'],
            );
            expect(answer['offsetIso'], reference['offsetIso']);
            expect(answer['offsetMinutes'], reference['offsetMinutes']);
            expect(answer['offsetLocalHour'], reference['offsetLocalHour']);
            expect(answer['offsetUtc'], reference['offsetUtc']);
            expect(answer['mapperRoundTrip'], reference['mapperRoundTrip']);
          }

          expect(
            reference['naiveComponents'],
            <int>[2026, 12, 29, 14, 30, 15, 0],
            reason:
                'The payload components have to be read exactly as written.',
          );
          expect(reference['naiveIso'], '2026-12-29T14:30:15');
          expect(reference['localDateIso'], '2026-12-29');
          expect(reference['offsetIso'], '2026-12-29T14:30:15-03:00');
          expect(reference['mapperRoundTrip'], '2026-12-29T14:30:15');
        },
      );

      test(
        'only the explicit device conversion consults the device zone',
        () async {
          if (!_probeAvailable) {
            markTestSkipped(
              'The dart executable or the package configuration is not available, '
              'so the child process probe cannot run.',
            );
            return;
          }
          final offsets = <String, int>{};
          for (final timezone in probeTimezones) {
            final answer = await readPayloadIn(timezone);
            offsets[timezone] = answer['deviceOffsetMinutes'] as int;
          }
          expect(
            offsets['UTC'],
            0,
            reason: 'The probe has to run with the requested device zone.',
          );
          expect(
            offsets['America/Sao_Paulo'],
            -180,
            reason: 'The probe has to run with the requested device zone.',
          );
          expect(
            offsets['Pacific/Kiritimati'],
            840,
            reason: 'The probe has to run with the requested device zone.',
          );
          expect(
            offsets['Asia/Kolkata'],
            330,
            reason: 'The probe has to run with the requested device zone.',
          );
        },
      );
    },
  );

  group('FombokLocalDateTime keeps the components it was given', () {
    test('reads the components of a UTC DateTime without converting zones', () {
      final fromUtc = FombokLocalDateTime.fromComponentsOf(
        DateTime.utc(2026, 12, 25, 22, 30),
      );
      expect(fromUtc.hour, 22);
      expect(fromUtc.minute, 30);
      expect(fromUtc.toIso8601String(), '2026-12-25T22:30:00');

      final fromLocal = FombokLocalDateTime.fromComponentsOf(
        DateTime(2026, 12, 25, 22, 30),
      );
      expect(fromLocal.toIso8601String(), fromUtc.toIso8601String());
    });

    test('accepts a missing seconds part and a space separator', () {
      expect(FombokLocalDateTime.parse('2026-12-29T14:30').second, 0);
      expect(
        FombokLocalDateTime.parse('2026-12-29 14:30:15').toIso8601String(),
        '2026-12-29T14:30:15',
      );
    });

    test(
      'keeps microseconds and truncates longer fractions without rounding',
      () {
        final value = FombokLocalDateTime.parse(
          '2026-12-29T14:30:15.123456789',
        );
        expect(value.microsecond, 123456);
        expect(value.toIso8601String(), '2026-12-29T14:30:15.123456');
      },
    );

    test('rejects a time component outside the clock range', () {
      expect(
        () => FombokLocalDateTime.parse('2026-12-29T24:00:00'),
        throwsFormatException,
      );
      expect(
        () => FombokLocalDateTime.parse('2026-12-29T14:60:00'),
        throwsFormatException,
      );
      expect(
        () => FombokLocalDateTime.parse('2026-12-29T14:30:60'),
        throwsFormatException,
      );
    });

    test('rejects a date component outside the calendar', () {
      expect(
        () => FombokLocalDateTime.parse('2026-02-29T10:00:00'),
        throwsFormatException,
      );
      expect(
        () => FombokLocalDateTime.parse('2026-13-01T10:00:00'),
        throwsFormatException,
      );
      expect(
        () => FombokLocalDateTime.parse('2026-00-01T10:00:00'),
        throwsFormatException,
      );
    });

    test('accepts the leap day only in a leap year', () {
      expect(FombokLocalDateTime.parse('2024-02-29T10:00:00').day, 29);
      expect(
        () => FombokLocalDateTime.parse('2026-02-29T10:00:00'),
        throwsFormatException,
      );
    });

    test('the date part is the same civil date', () {
      final value = FombokLocalDateTime.parse('2026-12-29T23:59:59');
      expect(value.date, FombokLocalDate.parse('2026-12-29'));
    });
  });

  group('FombokLocalDate stays date only', () {
    test('rejects an offset and a time part', () {
      for (final wire in <String>[
        '2026-12-29T00:00:00',
        '2026-12-29T00:00:00Z',
        '2026-12-29-03:00',
        '29/12/2026',
        '2026-1-1',
        '2026-12-32',
      ]) {
        expect(
          () => FombokLocalDate.parse(wire),
          throwsFormatException,
          reason: '"$wire" is not a yyyy-MM-dd date.',
        );
      }
    });

    test('accepts surrounding spaces and the leap day', () {
      expect(
        FombokLocalDate.parse('  2024-02-29  ').toIso8601String(),
        '2024-02-29',
      );
    });

    test('orders by the calendar, not by an instant', () {
      final first = FombokLocalDate.parse('2026-12-29');
      final second = FombokLocalDate.parse('2026-12-30');
      expect(first.compareTo(second), lessThan(0));
      expect(first == FombokLocalDate.parse('2026-12-29'), isTrue);
      expect(first.hashCode, FombokLocalDate.parse('2026-12-29').hashCode);
    });
  });

  group('FombokOffsetDateTime keeps the offset of the payload', () {
    test('keeps a positive, a negative and a half hour offset', () {
      expect(
        FombokOffsetDateTime.parse('2026-12-29T14:30:15+05:30').offset,
        const Duration(hours: 5, minutes: 30),
      );
      expect(
        FombokOffsetDateTime.parse('2026-12-29T14:30:15-03:00').offset,
        const Duration(hours: -3),
      );
      expect(
        FombokOffsetDateTime.parse('2026-12-29T14:30:15+00:00').offset,
        Duration.zero,
      );
    });

    test('keeps the instant whatever the offset is written as', () {
      const utcText = '2026-12-29T17:30:15.000Z';
      for (final wire in <String>[
        '2026-12-29T14:30:15-03:00',
        '2026-12-29T17:30:15Z',
        '2026-12-29T23:00:15+05:30',
      ]) {
        expect(
          FombokOffsetDateTime.parse(wire).toUtcDateTime().toIso8601String(),
          utcText,
          reason: '"$wire" is the same instant written with another offset.',
        );
      }
    });

    test('a zero offset keeps the instant and the zero offset value', () {
      // The offset value and the instant are preserved. The ISO text of a zero
      // offset is written as Z by the current implementation, whatever the
      // payload spelled (+00:00, -00:00 or Z); that spelling difference is
      // reported separately and is not asserted here.
      for (final wire in <String>[
        '2026-12-29T14:30:15+00:00',
        '2026-12-29T14:30:15-00:00',
        '2026-12-29T14:30:15Z',
      ]) {
        final value = FombokOffsetDateTime.parse(wire);
        expect(value.offset, Duration.zero);
        expect(
          value.toUtcDateTime().toIso8601String(),
          '2026-12-29T14:30:15.000Z',
        );
      }
    });

    test('rejects a value that carries no offset', () {
      expect(
        () => FombokOffsetDateTime.parse('2026-12-29T14:30:15'),
        throwsFormatException,
      );
      expect(
        () => FombokOffsetDateTime.parse('2026-12-29'),
        throwsFormatException,
      );
    });

    test('keeps the wall clock and the fraction next to the offset', () {
      final value = FombokOffsetDateTime.parse('2026-12-29T14:30:15.250-03:00');
      expect(value.local.hour, 14);
      expect(value.local.microsecond, 250000);
      expect(value.toIso8601String(), '2026-12-29T14:30:15.25-03:00');
    });
  });

  group('the date mappers refuse a payload of the wrong type', () {
    test('the local date time mapper rejects a number', () {
      const mapper = FombokLocalDateTimeMapper();
      expect(() => mapper.decode(20261229), throwsFormatException);
      expect(
        () => mapper.decode(DateTime(2026, 12, 29)),
        throwsFormatException,
      );
    });

    test('the local date mapper rejects a full timestamp', () {
      const mapper = FombokLocalDateMapper();
      expect(() => mapper.decode('2026-12-29T10:00:00'), throwsFormatException);
      expect(() => mapper.decode(20261229), throwsFormatException);
    });

    test('the offset mapper rejects a naive value', () {
      const mapper = FombokOffsetDateTimeMapper();
      expect(() => mapper.decode('2026-12-29T14:30:15'), throwsFormatException);
    });
  });
}
