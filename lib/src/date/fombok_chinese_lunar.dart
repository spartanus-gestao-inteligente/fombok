/// Chinese lunisolar calendar conversion (decisions 0085 and 0086).
///
/// Internal library of Fombok, not exported from any public entrypoint. The
/// module converts proleptic Gregorian dates to the Chinese lunar calendar and
/// back, over the supported range 1900..2100, and exposes the leap month and
/// the sexagenary year name (stems and branches) plus the zodiac.
///
/// The data behind the conversion is the well known public domain Chinese
/// lunisolar table `1900..2100`, one packed `int` per year encoding the twelve
/// month lengths, the leap month number and the leap month length (see NOTICE).
/// Outside `1900..2100` the module answers null and the calendar falls back to
/// the Gregorian labels of `zh` (decision 0086), with no lunar conversion.
///
/// The module is pure Dart: only `dart:core` types, no Flutter import, so the
/// calendar widget and the tests consume it directly.
library;

/// One Chinese lunar date.
class FombokLunarDate {
  /// Creates a lunar date from its components.
  const FombokLunarDate({
    required this.year,
    required this.month,
    required this.day,
    required this.isLeapMonth,
  });

  /// Lunar year, from [FombokChineseLunar.minYear] to
  /// [FombokChineseLunar.maxYear].
  final int year;

  /// Lunar month, from 1 to 12. For a leap month this is the number of the
  /// regular month it follows (a leap month 4 is the leap month after month 4).
  final int month;

  /// Day of the lunar month, from 1 to 29 or 30.
  final int day;

  /// Whether this date falls on the leap month of [year].
  final bool isLeapMonth;

  /// Whether [other] is a [FombokLunarDate] with the same components.
  @override
  bool operator ==(Object other) =>
      other is FombokLunarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.isLeapMonth == isLeapMonth;

  /// Hash of the components.
  @override
  int get hashCode => Object.hash(year, month, day, isLeapMonth);

  /// Readable form, for example `2023-2-29 (leap)`.
  @override
  String toString() => '$year-$month-$day${isLeapMonth ? ' (leap)' : ''}';
}

/// Pure conversion between the Gregorian and the Chinese lunar calendars.
abstract final class FombokChineseLunar {
  /// First lunar year covered by the conversion table.
  static const int minYear = 1900;

  /// Last lunar year covered by the conversion table.
  static const int maxYear = 2100;

  /// The Gregorian date of lunar `1900-01-01`, the anchor of the table.
  static final DateTime baseDate = DateTime.utc(1900, 1, 31);

  /// Heavenly stems, index 0 = 甲 (jia).
  static const String _stems = '甲乙丙丁戊己庚辛壬癸';

  /// Earthly branches, index 0 = 子 (zi).
  static const String _branches = '子丑寅卯辰巳午未申酉戌亥';

  /// Zodiac animals, aligned with [_branches], index 0 = 鼠 (rat).
  static const String _zodiac = '鼠牛虎兔龙蛇马羊猴鸡狗猪';

  /// Chinese numerals 1..10 for the lunar month and day names.
  static const List<String> _numerals = <String>[
    '',
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '七',
    '八',
    '九',
    '十',
  ];

  /// Converts a proleptic Gregorian date to its lunar date.
  ///
  /// Returns null when the date is not a real Gregorian date, or when it lies
  /// outside the supported range: before lunar `1900-01-01`
  /// (Gregorian `1900-01-31`) or after the last day of lunar [maxYear].
  static FombokLunarDate? fromGregorian(int year, int month, int day) {
    final dateTime = DateTime.utc(year, month, day);
    if (dateTime.year != year ||
        dateTime.month != month ||
        dateTime.day != day) {
      return null;
    }
    var offset = dateTime.difference(baseDate).inDays;
    if (offset < 0) {
      return null;
    }
    var lunarYear = minYear;
    while (lunarYear <= maxYear) {
      final yearDays = daysInYear(lunarYear);
      if (offset < yearDays) {
        return _lunarOf(lunarYear, offset);
      }
      offset -= yearDays;
      lunarYear += 1;
    }
    return null;
  }

  /// Converts a lunar date to its proleptic Gregorian date.
  ///
  /// Returns null when [lunar] has a year outside [minYear]..[maxYear], a month
  /// out of 1..12, a day out of the month, or a leap flag that does not match a
  /// leap year.
  static DateTime? toGregorian(FombokLunarDate lunar) {
    final components = toGregorianComponents(lunar);
    if (components == null) {
      return null;
    }
    return DateTime.utc(components.year, components.month, components.day);
  }

  /// Converts a lunar date to its Gregorian year, month and day components.
  ///
  /// Returns null on the same invalid cases of [toGregorian].
  static ({int year, int month, int day})? toGregorianComponents(
    FombokLunarDate lunar,
  ) {
    if (lunar.year < minYear || lunar.year > maxYear) {
      return null;
    }
    final leap = leapMonthOf(lunar.year);
    if (lunar.isLeapMonth && leap == 0) {
      return null;
    }
    if (lunar.isLeapMonth && lunar.month != leap) {
      return null;
    }
    if (lunar.month < 1 || lunar.month > 12) {
      return null;
    }
    final monthLength = daysInMonth(
      lunar.year,
      lunar.month,
      leap: lunar.isLeapMonth,
    );
    if (lunar.day < 1 || lunar.day > monthLength) {
      return null;
    }

    var offset = 0;
    for (var year = minYear; year < lunar.year; year++) {
      offset += daysInYear(year);
    }
    for (var month = 1; month < lunar.month; month++) {
      offset += daysInMonth(lunar.year, month);
      if (leap == month) {
        offset += daysInMonth(lunar.year, month, leap: true);
      }
    }
    if (lunar.isLeapMonth) {
      // The regular month of the same number precedes the leap month.
      offset += daysInMonth(lunar.year, lunar.month);
    }
    offset += lunar.day - 1;

    final dateTime = baseDate.add(Duration(days: offset));
    return (year: dateTime.year, month: dateTime.month, day: dateTime.day);
  }

  /// Number of the leap month of [lunarYear] (1..12), or 0 when there is none.
  static int leapMonthOf(int lunarYear) => _lunarInfoFor(lunarYear) & 0xF;

  /// Days of the lunar month [lunarMonth] of [lunarYear].
  ///
  /// [leap] selects the leap month instead of the regular month. A month is a
  /// big month (30 days) or a small month (29 days).
  static int daysInMonth(int lunarYear, int lunarMonth, {bool leap = false}) {
    final info = _lunarInfoFor(lunarYear);
    if (leap) {
      return (info & 0x10000) != 0 ? 30 : 29;
    }
    // Month 1 uses bit 15 (0x8000), month 12 uses bit 4 (0x10).
    return (info & (0x8000 >> (lunarMonth - 1))) != 0 ? 30 : 29;
  }

  /// Total days of the lunar year, 354 or 384 days.
  static int daysInYear(int lunarYear) {
    var total = 0;
    for (var month = 1; month <= 12; month++) {
      total += daysInMonth(lunarYear, month);
    }
    final leap = leapMonthOf(lunarYear);
    if (leap != 0) {
      total += daysInMonth(lunarYear, leap, leap: true);
    }
    return total;
  }

  /// Sexagenary year name (stem and branch) of the lunar year, for example
  /// `庚子` for 2020.
  static String yearName(int lunarYear) =>
      '${_stems[(lunarYear - 4) % 10]}${_branches[(lunarYear - 4) % 12]}';

  /// Zodiac animal of the lunar year, for example `鼠` for 2020.
  static String zodiac(int lunarYear) => _zodiac[(lunarYear - 4) % 12];

  /// Traditional name of the lunar month, for example `正月` (month 1),
  /// `冬月` (month 11), `腊月` (month 12) and, for a leap month, the `闰`
  /// prefix such as `闰二月`.
  static String monthName(int lunarMonth, {bool leap = false}) {
    final String name;
    switch (lunarMonth) {
      case 1:
        name = '正月';
      case 11:
        name = '冬月';
      case 12:
        name = '腊月';
      default:
        name = '${_numerals[lunarMonth]}月';
    }
    return leap ? '闰$name' : name;
  }

  /// Traditional name of the lunar day, from `初一` to `三十`.
  static String dayName(int lunarDay) {
    if (lunarDay < 1 || lunarDay > 30) {
      return '';
    }
    if (lunarDay <= 10) {
      return '初${_numerals[lunarDay]}';
    }
    if (lunarDay < 20) {
      return '十${_numerals[lunarDay - 10]}';
    }
    if (lunarDay == 20) {
      return '二十';
    }
    if (lunarDay < 30) {
      return '廿${_numerals[lunarDay - 20]}';
    }
    return '三十';
  }

  /// Builds a [FombokLunarDate] from [lunarYear] and the day [offset] within it.
  static FombokLunarDate _lunarOf(int lunarYear, int offset) {
    final leap = leapMonthOf(lunarYear);
    var remaining = offset;
    for (var month = 1; month <= 12; month++) {
      final monthDays = daysInMonth(lunarYear, month);
      if (remaining < monthDays) {
        return FombokLunarDate(
          year: lunarYear,
          month: month,
          day: remaining + 1,
          isLeapMonth: false,
        );
      }
      remaining -= monthDays;
      if (leap == month) {
        final leapDays = daysInMonth(lunarYear, month, leap: true);
        if (remaining < leapDays) {
          return FombokLunarDate(
            year: lunarYear,
            month: month,
            day: remaining + 1,
            isLeapMonth: true,
          );
        }
        remaining -= leapDays;
      }
    }
    // Unreachable for a valid offset, kept defensive: return the year end.
    return FombokLunarDate(
      year: lunarYear,
      month: 12,
      day: daysInMonth(lunarYear, 12),
      isLeapMonth: false,
    );
  }

  /// The packed table entry of [lunarYear], or 0 outside [minYear]..[maxYear].
  static int _lunarInfoFor(int lunarYear) {
    if (lunarYear < minYear || lunarYear > maxYear) {
      return 0;
    }
    return _lunarInfo[lunarYear - minYear];
  }
}

/// The public domain Chinese lunisolar table 1900..2100, one packed `int` per
/// year. Bits 0..3 are the leap month number (0 = none), bits 4..15 mark the
/// twelve months (1 = 30 days, 0 = 29 days) from month 1 (bit 15) to month 12
/// (bit 4), and bit 16 marks the leap month length (1 = 30 days, 0 = 29 days).
const List<int> _lunarInfo = <int>[
  0x04bd8,
  0x04ae0,
  0x0a570,
  0x054d5,
  0x0d260,
  0x0d950,
  0x16554,
  0x056a0,
  0x09ad0,
  0x055d2, // 1900
  0x04ae0,
  0x0a5b6,
  0x0a4d0,
  0x0d250,
  0x1d255,
  0x0b540,
  0x0d6a0,
  0x0ada2,
  0x095b0,
  0x14977, // 1910
  0x04970,
  0x0a4b0,
  0x0b4b5,
  0x06a50,
  0x06d40,
  0x1ab54,
  0x02b60,
  0x09570,
  0x052f2,
  0x04970, // 1920
  0x06566,
  0x0d4a0,
  0x0ea50,
  0x06e95,
  0x05ad0,
  0x02b60,
  0x186e3,
  0x092e0,
  0x1c8d7,
  0x0c950, // 1930
  0x0d4a0,
  0x1d8a6,
  0x0b550,
  0x056a0,
  0x1a5b4,
  0x025d0,
  0x092d0,
  0x0d2b2,
  0x0a950,
  0x0b557, // 1940
  0x06ca0,
  0x0b550,
  0x15355,
  0x04da0,
  0x0a5d0,
  0x14573,
  0x052d0,
  0x0a9a8,
  0x0e950,
  0x06aa0, // 1950
  0x0aea6,
  0x0ab50,
  0x04b60,
  0x0aae4,
  0x0a570,
  0x05260,
  0x0f263,
  0x0d950,
  0x05b57,
  0x056a0, // 1960
  0x096d0,
  0x04dd5,
  0x04ad0,
  0x0a4d0,
  0x0d4d4,
  0x0d250,
  0x0d558,
  0x0b540,
  0x0b5a0,
  0x195a6, // 1970
  0x095b0,
  0x049b0,
  0x0a974,
  0x0a4b0,
  0x0b27a,
  0x06a50,
  0x06d40,
  0x0af46,
  0x0ab60,
  0x09570, // 1980
  0x04af5,
  0x04970,
  0x064b0,
  0x074a3,
  0x0ea50,
  0x06b58,
  0x05ac0,
  0x0ab60,
  0x096d5,
  0x092e0, // 1990
  0x0c960,
  0x0d954,
  0x0d4a0,
  0x0da50,
  0x07552,
  0x056a0,
  0x0abb7,
  0x025d0,
  0x092d0,
  0x0cab5, // 2000
  0x0a950,
  0x0b4a0,
  0x0baa4,
  0x0ad50,
  0x055d9,
  0x04ba0,
  0x0a5b0,
  0x15176,
  0x052b0,
  0x0a930, // 2010
  0x07954,
  0x06aa0,
  0x0ad50,
  0x05b52,
  0x04b60,
  0x0a6e6,
  0x0a4e0,
  0x0d260,
  0x0ea65,
  0x0d530, // 2020
  0x05aa0,
  0x076a3,
  0x096d0,
  0x04bd7,
  0x04ad0,
  0x0a4d0,
  0x1d0b6,
  0x0d250,
  0x0d520,
  0x0dd45, // 2030
  0x0b5a0,
  0x056d0,
  0x055b2,
  0x049b0,
  0x0a577,
  0x0a4b0,
  0x0aa50,
  0x1b255,
  0x06d20,
  0x0ada0, // 2040
  0x14b63,
  0x09370,
  0x049f8,
  0x04970,
  0x064b0,
  0x168a6,
  0x0ea50,
  0x06b20,
  0x1a6c4,
  0x0aae0, // 2050
  0x0a2e0,
  0x0d2e3,
  0x0c960,
  0x0d557,
  0x0d4a0,
  0x0da50,
  0x05d55,
  0x056a0,
  0x0a6d0,
  0x055d4, // 2060
  0x052d0,
  0x0a9b8,
  0x0a950,
  0x0b4a0,
  0x0b6a6,
  0x0ad50,
  0x055a0,
  0x0aba4,
  0x0a5b0,
  0x052b0, // 2070
  0x0b273,
  0x06930,
  0x07337,
  0x06aa0,
  0x0ad50,
  0x14b55,
  0x04b60,
  0x0a570,
  0x054e4,
  0x0d160, // 2080
  0x0e968,
  0x0d520,
  0x0daa0,
  0x16aa6,
  0x056d0,
  0x04ae0,
  0x0a9d4,
  0x0a2d0,
  0x0d150,
  0x0f252, // 2090
  0x0d520, // 2100
];
