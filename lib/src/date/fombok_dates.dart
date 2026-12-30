/// Date and time contracts without device timezone drift (decision 0042).
///
/// A Spring `LocalDateTime` has no timezone: it is a civil date and time, the
/// same wall clock everywhere. Dart's [DateTime] always carries a zone
/// (local or UTC) and shifts values on display or on `toUtc`. Fombok therefore
/// reads a naive value into [FombokLocalDateTime], a plain component holder
/// that never consults the device zone, and keeps [FombokLocalDate] date only.
/// An `OffsetDateTime` preserves its offset in ISO-8601 through
/// [FombokOffsetDateTime]. Turning a naive value into a device [DateTime] is an
/// explicit call ([FombokLocalDateTime.toDeviceDateTime]), never implicit.
library;

import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final RegExp _timePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?(?:\.(\d{1,9}))?$',
);
final RegExp _offsetPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?(?:\.(\d{1,9}))?(Z|[+-]\d{2}:\d{2})$',
);

/// Throws a [FormatException] unless the calendar components are real.
void _checkDate(int year, int month, int day, String source) {
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    throw FormatException('The date is not valid: "$source".');
  }
  final probe = DateTime.utc(year, month, day);
  if (probe.month != month || probe.day != day) {
    throw FormatException('The date is not valid: "$source".');
  }
}

int _microsecondsFrom(String? fraction) {
  if (fraction == null || fraction.isEmpty) {
    return 0;
  }
  final padded = fraction.padRight(6, '0').substring(0, 6);
  return int.parse(padded);
}

String _two(int value) => value.toString().padLeft(2, '0');

String _fractionText(int microsecond) {
  if (microsecond == 0) {
    return '';
  }
  var text = microsecond.toString().padLeft(6, '0');
  while (text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  return '.$text';
}

/// A date without timezone, for the Spring `LocalDate` contract.
class FombokLocalDate implements Comparable<FombokLocalDate> {
  const FombokLocalDate({
    required this.year,
    required this.month,
    required this.day,
  }) : assert(year >= 1 && year <= 9999, 'The year is out of range.'),
       assert(month >= 1 && month <= 12, 'The month is out of range.'),
       assert(
         day >= 1 &&
             day <=
                 (month == 2
                     ? (((year % 4 == 0 && year % 100 != 0) || year % 400 == 0)
                           ? 29
                           : 28)
                     : (month == 4 || month == 6 || month == 9 || month == 11
                           ? 30
                           : 31)),
         'The date is not a real calendar date.',
       );

  /// Reads `yyyy-MM-dd`. Any offset or time part is rejected: a date only
  /// value stays date only.
  factory FombokLocalDate.parse(String iso) {
    final text = iso.trim();
    final match = _datePattern.firstMatch(text);
    if (match == null) {
      throw FormatException(
        'A local date must be yyyy-MM-dd, received "$iso".',
      );
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    _checkDate(year, month, day, iso);
    return FombokLocalDate(year: year, month: month, day: day);
  }

  final int year;
  final int month;
  final int day;

  /// `yyyy-MM-dd`, the Spring wire form.
  String toIso8601String() => '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  /// Explicit opt-in conversion to a device zone [DateTime] at midnight.
  /// Never used implicitly by the codec.
  DateTime toDeviceDateTime() => DateTime(year, month, day);

  @override
  int compareTo(FombokLocalDate other) {
    final byYear = year.compareTo(other.year);
    if (byYear != 0) return byYear;
    final byMonth = month.compareTo(other.month);
    if (byMonth != 0) return byMonth;
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is FombokLocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso8601String();
}

/// A date and time without timezone, for the Spring `LocalDateTime` contract.
///
/// Holds the calendar components as they arrived. No method consults the
/// device timezone unless its name says so.
class FombokLocalDateTime implements Comparable<FombokLocalDateTime> {
  const FombokLocalDateTime({
    required this.year,
    required this.month,
    required this.day,
    this.hour = 0,
    this.minute = 0,
    this.second = 0,
    this.microsecond = 0,
  }) : assert(year >= 1 && year <= 9999, 'The year is out of range.'),
       assert(month >= 1 && month <= 12, 'The month is out of range.'),
       assert(
         day >= 1 &&
             day <=
                 (month == 2
                     ? (((year % 4 == 0 && year % 100 != 0) || year % 400 == 0)
                           ? 29
                           : 28)
                     : (month == 4 || month == 6 || month == 9 || month == 11
                           ? 30
                           : 31)),
         'The date is not a real calendar date.',
       ),
       assert(hour >= 0 && hour <= 23, 'The hour is out of range.'),
       assert(minute >= 0 && minute <= 59, 'The minute is out of range.'),
       assert(second >= 0 && second <= 59, 'The second is out of range.'),
       assert(
         microsecond >= 0 && microsecond <= 999999,
         'The microsecond is out of range.',
       );

  /// Reads `yyyy-MM-ddTHH:mm[:ss[.ffffff]]`, also accepting a space between
  /// date and time. A trailing `Z` or offset is rejected with a message that
  /// points at [FombokOffsetDateTime], because a naive value has no zone.
  factory FombokLocalDateTime.parse(String iso) {
    final text = iso.trim();
    if (_offsetPattern.hasMatch(text)) {
      throw FormatException(
        'The value "$iso" carries an offset. Read it as FombokOffsetDateTime '
        'instead of FombokLocalDateTime.',
      );
    }
    final match = _timePattern.firstMatch(text);
    if (match == null) {
      throw FormatException(
        'A local date time must be yyyy-MM-ddTHH:mm[:ss], received "$iso".',
      );
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    _checkDate(year, month, day, iso);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = match.group(6) == null ? 0 : int.parse(match.group(6)!);
    if (hour > 23 || minute > 59 || second > 59) {
      throw FormatException('The time is not valid: "$iso".');
    }
    return FombokLocalDateTime(
      year: year,
      month: month,
      day: day,
      hour: hour,
      minute: minute,
      second: second,
      microsecond: _microsecondsFrom(match.group(7)),
    );
  }

  /// Reads the components of [value] exactly as [value] reports them, with no
  /// conversion between UTC and local. A `DateTime.utc(2026, 12, 29, 14, 30)`
  /// gives 14:30, and a local one gives its own 14:30.
  factory FombokLocalDateTime.fromComponentsOf(DateTime value) =>
      FombokLocalDateTime(
        year: value.year,
        month: value.month,
        day: value.day,
        hour: value.hour,
        minute: value.minute,
        second: value.second,
        microsecond: value.microsecond,
      );

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;
  final int microsecond;

  /// The date part.
  FombokLocalDate get date => FombokLocalDate(year: year, month: month, day: day);

  /// `yyyy-MM-ddTHH:mm:ss[.ffffff]`, with no zone and no shift.
  String toIso8601String() {
    final buffer = StringBuffer()
      ..write(date.toIso8601String())
      ..write('T')
      ..write(_two(hour))
      ..write(':')
      ..write(_two(minute))
      ..write(':')
      ..write(_two(second))
      ..write(_fractionText(microsecond));
    return buffer.toString();
  }

  /// Explicit opt-in conversion into the device timezone. The result is a
  /// local [DateTime] with the same wall clock components; its instant
  /// depends on where the device stands. Never invoked by the codec.
  DateTime toDeviceDateTime() =>
      DateTime(year, month, day, hour, minute, second, 0, microsecond);

  @override
  int compareTo(FombokLocalDateTime other) {
    final byDate = date.compareTo(other.date);
    if (byDate != 0) return byDate;
    final byHour = hour.compareTo(other.hour);
    if (byHour != 0) return byHour;
    final byMinute = minute.compareTo(other.minute);
    if (byMinute != 0) return byMinute;
    final bySecond = second.compareTo(other.second);
    if (bySecond != 0) return bySecond;
    return microsecond.compareTo(other.microsecond);
  }

  @override
  bool operator ==(Object other) =>
      other is FombokLocalDateTime &&
      other.year == year &&
      other.month == month &&
      other.day == day &&
      other.hour == hour &&
      other.minute == minute &&
      other.second == second &&
      other.microsecond == microsecond;

  @override
  int get hashCode =>
      Object.hash(year, month, day, hour, minute, second, microsecond);

  @override
  String toString() => toIso8601String();
}

/// A date and time with an explicit offset, for the Spring `OffsetDateTime`
/// contract. The offset is preserved in ISO-8601, `Z` staying `Z`.
class FombokOffsetDateTime implements Comparable<FombokOffsetDateTime> {
  const FombokOffsetDateTime({
    required this.local,
    required this.offset,
    String? offsetText,
  }) : _offsetSpelling = offsetText;

  /// Reads an ISO-8601 value that carries `Z` or `+HH:mm` / `-HH:mm`.
  factory FombokOffsetDateTime.parse(String iso) {
    final text = iso.trim();
    final match = _offsetPattern.firstMatch(text);
    if (match == null) {
      throw FormatException(
        'An offset date time must carry Z or an offset such as -03:00, '
        'received "$iso".',
      );
    }
    final local = FombokLocalDateTime.parse(text.substring(0, match.end - match.group(8)!.length));
    final offsetText = match.group(8)!;
    return FombokOffsetDateTime(
      local: local,
      offset: _parseOffset(offsetText),
      offsetText: offsetText,
    );
  }

  /// The wall clock as written, without the offset.
  final FombokLocalDateTime local;

  /// The offset from UTC, positive east of Greenwich.
  final Duration offset;

  /// The offset exactly as the payload spelled it, for example `+00:00`,
  /// `-00:00` or `Z` (decision 0042: the offset is preserved).
  final String? _offsetSpelling;

  /// The offset in ISO-8601 as the payload spelled it, derived from [offset]
  /// when the value was built without parsing a payload. A zero offset built
  /// directly is written `Z`.
  String get offsetText => _offsetSpelling ?? _derivedOffsetText();

  static Duration _parseOffset(String text) {
    if (text == 'Z') {
      return Duration.zero;
    }
    final sign = text.startsWith('-') ? -1 : 1;
    final hours = int.parse(text.substring(1, 3));
    final minutes = int.parse(text.substring(4, 6));
    if (hours > 18 || minutes > 59 || (hours == 18 && minutes > 0)) {
      throw FormatException('The offset "$text" is not a valid ISO-8601 offset.');
    }
    return Duration(hours: sign * hours, minutes: sign * minutes);
  }

  String _derivedOffsetText() {
    if (offset == Duration.zero) {
      return 'Z';
    }
    final total = offset.inMinutes;
    final sign = total < 0 ? '-' : '+';
    final absolute = total.abs();
    final hours = (absolute ~/ 60).toString().padLeft(2, '0');
    final minutes = (absolute % 60).toString().padLeft(2, '0');
    return '$sign$hours:$minutes';
  }

  /// `yyyy-MM-ddTHH:mm:ss[.ffffff]` followed by the original offset.
  String toIso8601String() => '${local.toIso8601String()}$offsetText';

  /// Explicit conversion to UTC, subtracting the offset. The wall clock is
  /// read as UTC components and the offset is applied, so the device zone
  /// never enters the arithmetic.
  DateTime toUtcDateTime() => DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
    0,
    local.microsecond,
  ).subtract(offset);

  @override
  int compareTo(FombokOffsetDateTime other) =>
      toUtcDateTime().compareTo(other.toUtcDateTime());

  @override
  bool operator ==(Object other) =>
      other is FombokOffsetDateTime &&
      other.local == local &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(local, offset);

  @override
  String toString() => toIso8601String();
}

/// Maps a [FombokLocalDateTime] to its ISO-8601 form without zone.
class FombokLocalDateTimeMapper
    extends SimpleMapper<FombokLocalDateTime> {
  const FombokLocalDateTimeMapper();

  @override
  FombokLocalDateTime decode(Object value) {
    if (value is FombokLocalDateTime) {
      return value;
    }
    if (value is String) {
      return FombokLocalDateTime.parse(value);
    }
    throw FormatException(
      'A local date time arrives as an ISO-8601 string without zone, '
      'received ${value.runtimeType}.',
    );
  }

  @override
  Object? encode(FombokLocalDateTime self) => self.toIso8601String();
}

/// Maps a [FombokLocalDate] to `yyyy-MM-dd`.
class FombokLocalDateMapper extends SimpleMapper<FombokLocalDate> {
  const FombokLocalDateMapper();

  @override
  FombokLocalDate decode(Object value) {
    if (value is FombokLocalDate) {
      return value;
    }
    if (value is String) {
      return FombokLocalDate.parse(value);
    }
    throw FormatException(
      'A local date arrives as a yyyy-MM-dd string, received '
      '${value.runtimeType}.',
    );
  }

  @override
  Object? encode(FombokLocalDate self) => self.toIso8601String();
}

/// Maps a [FombokOffsetDateTime] to its ISO-8601 form with the offset kept.
class FombokOffsetDateTimeMapper extends SimpleMapper<FombokOffsetDateTime> {
  const FombokOffsetDateTimeMapper();

  @override
  FombokOffsetDateTime decode(Object value) {
    if (value is FombokOffsetDateTime) {
      return value;
    }
    if (value is String) {
      return FombokOffsetDateTime.parse(value);
    }
    throw FormatException(
      'An offset date time arrives as an ISO-8601 string with Z or an '
      'offset, received ${value.runtimeType}.',
    );
  }

  @override
  Object? encode(FombokOffsetDateTime self) => self.toIso8601String();
}
