/// Chinese lunisolar conversion tests (decisions 0085 and 0086).
///
/// The module is internal and pure Dart. The tests anchor the conversion on
/// well known Chinese New Year dates and leap months, then prove the round
/// trip and the boundaries of the 1900..2100 range.
library;

import 'package:fombok/src/date/fombok_chinese_lunar.dart';
import 'package:flutter_test/flutter_test.dart';

FombokLunarDate _lunar(int year, int month, int day, [bool leap = false]) =>
    FombokLunarDate(year: year, month: month, day: day, isLeapMonth: leap);

void main() {
  group('FombokChineseLunar.fromGregorian', () {
    final chineseNewYear = <(int, int, int), FombokLunarDate>{
      (1900, 1, 31): _lunar(1900, 1, 1),
      (2000, 2, 5): _lunar(2000, 1, 1),
      (2001, 1, 24): _lunar(2001, 1, 1),
      (2012, 1, 23): _lunar(2012, 1, 1),
      (2017, 1, 28): _lunar(2017, 1, 1),
      (2020, 1, 25): _lunar(2020, 1, 1),
      (2023, 1, 22): _lunar(2023, 1, 1),
      (2024, 2, 10): _lunar(2024, 1, 1),
      (2027, 2, 6): _lunar(2027, 1, 1),
    };

    chineseNewYear.forEach((gregorian, expected) {
      test(
        'Chinese New Year ${gregorian.$1}-${gregorian.$2}-${gregorian.$3}',
        () {
          final lunar = FombokChineseLunar.fromGregorian(
            gregorian.$1,
            gregorian.$2,
            gregorian.$3,
          );
          expect(lunar, expected);
        },
      );
    });

    test('returns null before the base date 1900-01-31', () {
      expect(FombokChineseLunar.fromGregorian(1899, 12, 31), isNull);
      expect(FombokChineseLunar.fromGregorian(1900, 1, 30), isNull);
    });

    test('returns null for a non-real Gregorian date', () {
      expect(FombokChineseLunar.fromGregorian(2020, 2, 30), isNull);
      expect(FombokChineseLunar.fromGregorian(2020, 13, 1), isNull);
    });

    test('handles the 2100 boundary', () {
      final lastDayOfLastMonth = FombokChineseLunar.daysInMonth(2100, 12);
      final lastLunar = _lunar(2100, 12, lastDayOfLastMonth);
      final lastGregorian = FombokChineseLunar.toGregorian(lastLunar)!;
      expect(
        FombokChineseLunar.fromGregorian(
          lastGregorian.year,
          lastGregorian.month,
          lastGregorian.day,
        ),
        lastLunar,
      );

      final onePast = lastGregorian.add(const Duration(days: 1));
      expect(
        FombokChineseLunar.fromGregorian(
          onePast.year,
          onePast.month,
          onePast.day,
        ),
        isNull,
      );
      expect(FombokChineseLunar.fromGregorian(2101, 12, 31), isNull);
    });
  });

  group('FombokChineseLunar.leapMonthOf', () {
    final leapMonths = <int, int>{
      1900: 8,
      2006: 7,
      2009: 5,
      2012: 4,
      2014: 9,
      2017: 6,
      2020: 4,
      2023: 2,
      2025: 6,
      2028: 5,
    };
    leapMonths.forEach((year, leapMonth) {
      test('$year has leap month $leapMonth', () {
        expect(FombokChineseLunar.leapMonthOf(year), leapMonth);
      });
    });

    test('years without a leap month return 0', () {
      expect(FombokChineseLunar.leapMonthOf(2021), 0);
      expect(FombokChineseLunar.leapMonthOf(2100), 0);
    });
  });

  group('FombokChineseLunar.toGregorian', () {
    test('rejects a leap flag on a non-leap month', () {
      expect(FombokChineseLunar.toGregorian(_lunar(2021, 1, 1, true)), isNull);
      expect(FombokChineseLunar.toGregorian(_lunar(2023, 3, 1, true)), isNull);
    });

    test('rejects an out of range lunar date', () {
      expect(FombokChineseLunar.toGregorian(_lunar(1899, 1, 1)), isNull);
      expect(FombokChineseLunar.toGregorian(_lunar(2101, 1, 1)), isNull);
      expect(FombokChineseLunar.toGregorian(_lunar(2021, 1, 31)), isNull);
    });

    test('round trips the leap month of 2023', () {
      // 2023 leap month 2: regular month 2 first, then the leap month.
      final leapDay = _lunar(2023, 2, 1, true);
      final gregorian = FombokChineseLunar.toGregorian(leapDay)!;
      expect(
        FombokChineseLunar.fromGregorian(
          gregorian.year,
          gregorian.month,
          gregorian.day,
        ),
        leapDay,
      );
    });

    test('round trips every day of a scattered set of months', () {
      final pairs = <(int, int)>[
        (1900, 1),
        (1900, 8),
        (1900, 12),
        (2000, 6),
        (2023, 2),
        (2023, 3),
        (2100, 11),
        (2100, 12),
      ];
      for (final (year, month) in pairs) {
        final leap = FombokChineseLunar.leapMonthOf(year);
        final count = FombokChineseLunar.daysInMonth(year, month);
        for (var day = 1; day <= count; day++) {
          final regular = _lunar(year, month, day);
          final regularGregorian = FombokChineseLunar.toGregorian(regular)!;
          expect(
            FombokChineseLunar.fromGregorian(
              regularGregorian.year,
              regularGregorian.month,
              regularGregorian.day,
            ),
            regular,
            reason: 'round trip of $regular',
          );
        }

        if (month == leap) {
          final leapCount = FombokChineseLunar.daysInMonth(
            year,
            month,
            leap: true,
          );
          for (var day = 1; day <= leapCount; day++) {
            final leapDate = _lunar(year, month, day, true);
            final leapGregorian = FombokChineseLunar.toGregorian(leapDate)!;
            expect(
              FombokChineseLunar.fromGregorian(
                leapGregorian.year,
                leapGregorian.month,
                leapGregorian.day,
              ),
              leapDate,
              reason: 'round trip of $leapDate',
            );
          }
        }
      }
    });

    test('daysInYear and daysInMonth stay in the lunar bounds', () {
      for (
        var year = FombokChineseLunar.minYear;
        year <= FombokChineseLunar.maxYear;
        year++
      ) {
        final total = FombokChineseLunar.daysInYear(year);
        final isValidYearLength =
            (total >= 353 && total <= 355) || (total >= 383 && total <= 385);
        expect(isValidYearLength, isTrue, reason: 'days in $year = $total');
        for (var month = 1; month <= 12; month++) {
          final days = FombokChineseLunar.daysInMonth(year, month);
          expect(days == 29 || days == 30, isTrue);
        }
      }
    });
  });

  group('FombokChineseLunar names', () {
    test('yearName follows the sexagenary cycle', () {
      expect(FombokChineseLunar.yearName(1984), '甲子');
      expect(FombokChineseLunar.yearName(2020), '庚子');
      expect(FombokChineseLunar.yearName(2027), '丁未');
    });

    test('zodiac follows the branches', () {
      expect(FombokChineseLunar.zodiac(2020), '鼠');
      expect(FombokChineseLunar.zodiac(2023), '兔');
      expect(FombokChineseLunar.zodiac(2027), '羊');
    });

    test('month and day names are the traditional forms', () {
      expect(FombokChineseLunar.monthName(1), '正月');
      expect(FombokChineseLunar.monthName(11), '冬月');
      expect(FombokChineseLunar.monthName(12), '腊月');
      expect(FombokChineseLunar.monthName(2, leap: true), '闰二月');

      expect(FombokChineseLunar.dayName(1), '初一');
      expect(FombokChineseLunar.dayName(10), '初十');
      expect(FombokChineseLunar.dayName(15), '十五');
      expect(FombokChineseLunar.dayName(20), '二十');
      expect(FombokChineseLunar.dayName(21), '廿一');
      expect(FombokChineseLunar.dayName(30), '三十');
    });
  });
}
