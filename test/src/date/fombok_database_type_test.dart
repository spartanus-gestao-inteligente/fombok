import 'package:fombok/fombok.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokDatabaseType and FombokDateRange (0085)', () {
    test('carries the researched ranges and ISO selection limits', () {
      expect(
        FombokDatabaseType.dart.dateRange,
        const FombokDateRange(
          minYear: -271821,
          maxYear: 275760,
          selectableMinYear: 1,
          selectableMaxYear: 9999,
        ),
      );
      expect(
        FombokDatabaseType.postgres.dateRange,
        const FombokDateRange(
          minYear: -4712,
          maxYear: 5874897,
          selectableMinYear: 1,
          selectableMaxYear: 9999,
        ),
      );
      expect(
        FombokDatabaseType.mysql.dateRange,
        const FombokDateRange(
          minYear: 1000,
          maxYear: 9999,
          selectableMinYear: 1000,
          selectableMaxYear: 9999,
        ),
      );
      expect(
        FombokDatabaseType.mariadb.dateRange,
        const FombokDateRange(
          minYear: 1000,
          maxYear: 9999,
          selectableMinYear: 1000,
          selectableMaxYear: 9999,
        ),
      );
      expect(
        FombokDatabaseType.sqlserver.dateRange,
        const FombokDateRange(
          minYear: 1,
          maxYear: 9999,
          selectableMinYear: 1,
          selectableMaxYear: 9999,
        ),
      );
      expect(
        FombokDatabaseType.oracle.dateRange,
        const FombokDateRange(
          minYear: -4712,
          maxYear: 9999,
          selectableMinYear: 1,
          selectableMaxYear: 9999,
        ),
      );
    });

    test('parses names case-insensitively and trims blanks', () {
      expect(FombokDatabaseType.tryParse(' MySQL '), FombokDatabaseType.mysql);
      expect(
        FombokDatabaseType.tryParse('POSTGRES'),
        FombokDatabaseType.postgres,
      );
      expect(FombokDatabaseType.tryParse(''), FombokDatabaseType.dart);
      expect(FombokDatabaseType.tryParse(null), FombokDatabaseType.dart);
      expect(FombokDatabaseType.tryParse('oracle'), FombokDatabaseType.oracle);
      expect(FombokDatabaseType.tryParse('unknown'), isNull);
    });

    test('fombokDateRangeFor falls back to Dart for unknown input', () {
      expect(
        fombokDateRangeFor('mariadb'),
        FombokDatabaseType.mariadb.dateRange,
      );
      expect(fombokDateRangeFor(null), FombokDatabaseType.dart.dateRange);
      expect(fombokDateRangeFor('nope'), FombokDatabaseType.dart.dateRange);
    });

    test('selectable date checks respect the range and real calendar', () {
      final mysql = FombokDatabaseType.mysql.dateRange;
      expect(mysql.canSelectYear(999), isFalse);
      expect(mysql.canSelectYear(1000), isTrue);
      expect(mysql.canSelectDate(1000, 1, 1), isTrue);
      expect(mysql.canSelectDate(999, 12, 31), isFalse);
      expect(mysql.canSelectDate(1000, 2, 29), isFalse);
      expect(mysql.canSelectDate(1000, 13, 1), isFalse);
      final dart = FombokDatabaseType.dart.dateRange;
      expect(dart.canSelectDate(1, 1, 1), isTrue);
      expect(dart.canSelectDate(9999, 12, 31), isTrue);
      expect(dart.canSelectDate(0, 12, 31), isFalse);
      expect(dart.canSelectDate(10000, 1, 1), isFalse);
    });
  });
}
