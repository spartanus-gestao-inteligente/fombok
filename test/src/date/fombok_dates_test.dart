import 'dart:convert';
import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokLocalDateTime', () {
    test('parses a naive datetime and writes it back unchanged', () {
      const wire = '2026-12-29T14:30:15';
      final value = FombokLocalDateTime.parse(wire);
      expect(value.year, 2026);
      expect(value.month, 12);
      expect(value.day, 29);
      expect(value.hour, 14);
      expect(value.minute, 30);
      expect(value.second, 15);
      expect(value.toIso8601String(), wire);
    });

    test('keeps fractional seconds without padding noise', () {
      expect(
        FombokLocalDateTime.parse('2026-12-29T14:30:15.500').toIso8601String(),
        '2026-12-29T14:30:15.5',
      );
    });

    test('reads the Spring fixture without any shift', () {
      final json = jsonDecode(
        File('test/fixtures/spring/date_event.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final created = FombokLocalDateTime.parse(json['createdAt'] as String);
      expect(created.toIso8601String(), '2026-12-29T14:30:15');

      final withFraction = FombokLocalDateTime.parse(
        json['createdAtWithFraction'] as String,
      );
      expect(withFraction.microsecond, 123456);
      expect(withFraction.toIso8601String(), '2026-12-29T14:30:15.123456');
    });

    test('rejects an offset so a naive value is never guessed', () {
      expect(
        () => FombokLocalDateTime.parse('2026-12-29T14:30:15-03:00'),
        throwsFormatException,
      );
      expect(
        () => FombokLocalDateTime.parse('2026-12-29T14:30:15Z'),
        throwsFormatException,
      );
    });

    test('reads components of a DateTime without converting zones', () {
      final fromUtc = FombokLocalDateTime.fromComponentsOf(
        DateTime.utc(2026, 12, 25, 22, 30),
      );
      expect(fromUtc.hour, 22);
      expect(fromUtc.minute, 30);
      expect(fromUtc.toIso8601String(), '2026-12-25T22:30:00');
    });

    test('explicit device conversion keeps the wall clock components', () {
      final value = FombokLocalDateTime.parse('2026-12-25T22:30:00');
      final device = value.toDeviceDateTime();
      expect(device.year, 2026);
      expect(device.month, 12);
      expect(device.day, 25);
      expect(device.hour, 22);
      expect(device.minute, 30);
    });

    test('rejects an impossible calendar date', () {
      expect(
        () => FombokLocalDateTime.parse('2026-02-30T10:00:00'),
        throwsFormatException,
      );
    });
  });

  group('FombokLocalDate', () {
    test('parses and writes yyyy-MM-dd', () {
      final date = FombokLocalDate.parse('2026-12-31');
      expect(date.year, 2026);
      expect(date.month, 12);
      expect(date.day, 31);
      expect(date.toIso8601String(), '2026-12-31');
    });

    test('rejects a time part on a date only value', () {
      expect(
        () => FombokLocalDate.parse('2026-12-31T00:00:00'),
        throwsFormatException,
      );
    });
  });

  group('FombokOffsetDateTime', () {
    test('preserves the negative offset in ISO-8601', () {
      final value = FombokOffsetDateTime.parse('2026-12-29T14:30:15-03:00');
      expect(value.local.hour, 14);
      expect(value.offset, const Duration(hours: -3));
      expect(value.toIso8601String(), '2026-12-29T14:30:15-03:00');
      expect(
        value.toUtcDateTime().toIso8601String(),
        '2026-12-29T17:30:15.000Z',
      );
    });

    test('keeps Z when the payload carried Z', () {
      final value = FombokOffsetDateTime.parse('2026-12-29T17:30:15Z');
      expect(value.offset, Duration.zero);
      expect(value.toIso8601String(), '2026-12-29T17:30:15Z');
    });

    test('rejects a value without an offset or with an impossible offset', () {
      expect(
        () => FombokOffsetDateTime.parse('2026-12-29T14:30:15'),
        throwsFormatException,
      );
      expect(
        () => FombokOffsetDateTime.parse('2026-12-29T14:30:15+99:99'),
        throwsFormatException,
      );
      expect(
        () => FombokOffsetDateTime.parse('2026-12-29T14:30:15+18:01'),
        throwsFormatException,
      );
    });
  });

  group('FombokDateOnly guards', () {
    test('an overlong numeric part returns null instead of throwing', () {
      final huge = '9' * 400;
      expect(
        FombokDateOnly.tryParse('$huge/12/2026', FombokLocale.ptBr),
        isNull,
      );
      expect(
        FombokDateOnly.tryParse('12/$huge/2026', FombokLocale.ptBr),
        isNull,
      );
      expect(FombokDateOnly.tryParse('12/12/$huge', FombokLocale.ptBr), isNull);
    });

    test('an overlong ISO text returns null', () {
      expect(
        FombokDateOnly.tryParse('${'9' * 400}-12-31', FombokLocale.ptBr),
        isNull,
      );
    });
  });

  group('date mappers', () {
    test('local datetime mapper round trips without device shift', () {
      const mapper = FombokLocalDateTimeMapper();
      final value = FombokLocalDateTime.parse('2026-12-29T14:30:15');
      expect(mapper.encode(value), '2026-12-29T14:30:15');
      expect(mapper.decode('2026-12-29T14:30:15'), value);
    });

    test('local date mapper round trips', () {
      const mapper = FombokLocalDateMapper();
      expect(mapper.encode(FombokLocalDate.parse('2026-12-31')), '2026-12-31');
      expect(mapper.decode('2026-12-31'), FombokLocalDate.parse('2026-12-31'));
    });

    test('offset mapper preserves the offset', () {
      const mapper = FombokOffsetDateTimeMapper();
      final value = FombokOffsetDateTime.parse('2026-12-29T14:30:15-03:00');
      expect(mapper.encode(value), '2026-12-29T14:30:15-03:00');
    });
  });
}
