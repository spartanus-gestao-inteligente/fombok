import '../date/fombok_dates.dart';
import 'fombok_locale.dart';
import 'locale_defaults.dart';

/// A calendar date with no time and no timezone (decision 0042).
///
/// It never converts through device local time: the three components are the
/// value. Parsing and formatting follow the locale default pattern of
/// decision 0030, and [mask] formats the digits while the user types.
class FombokDateOnly {
  /// Creates a date from its calendar components.
  ///
  /// [year] must be between 1 and 9999, [month] between 1 and 12 and [day]
  /// must be a real day of that month; the bounds are checked with asserts.
  const FombokDateOnly(this.year, this.month, this.day)
    : assert(year >= 1 && year <= 9999, 'The year is out of range.'),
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

  /// Builds a date-only value from a [FombokLocalDate] (interop of the two
  /// date types of the core).
  factory FombokDateOnly.fromLocalDate(FombokLocalDate value) =>
      FombokDateOnly(value.year, value.month, value.day);

  /// Calendar year, from 1 to 9999.
  final int year;

  /// Calendar month, from 1 to 12.
  final int month;

  /// Day of the month, from 1 to 31.
  final int day;

  /// Converts this value into the core [FombokLocalDate] type.
  FombokLocalDate toLocalDate() =>
      FombokLocalDate(year: year, month: month, day: day);

  /// Parses a date written in the locale default pattern, or in ISO-8601
  /// (`yyyy-MM-dd`), and returns null when the text is not a valid calendar
  /// date.
  ///
  /// [input] is the text to read and [locale] chooses the pattern of the
  /// locale; the year must have four digits and the month and day at most
  /// two.
  static FombokDateOnly? tryParse(String input, FombokLocale locale) {
    final text = input.trim();
    if (text.isEmpty) {
      return null;
    }
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      final parts = text.split('-');
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final day = int.tryParse(parts[2]);
      if (year == null || month == null || day == null) {
        return null;
      }
      return _valid(year, month, day);
    }
    final pattern = locale.datePattern;
    final order = _orderOf(pattern);
    final separator = _separatorOf(pattern);
    final parts = text.split(separator);
    if (parts.length != 3) {
      return null;
    }
    if (!parts.every((part) => RegExp(r'^\d+$').hasMatch(part))) {
      return null;
    }
    final yearLength = _yearLengthOf(pattern);
    for (var i = 0; i < 3; i++) {
      final token = order[i];
      if (token == 'yyyy' && parts[i].length != 4) {
        return null;
      }
      if (token != 'yyyy' && parts[i].length > 2) {
        return null;
      }
      if (token == 'yyyy' && yearLength != 4) {
        return null;
      }
    }
    final numbers = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null) {
        return null;
      }
      numbers.add(value);
    }
    final year = numbers[order.indexOf('yyyy')];
    final month = numbers[order.indexOf('MM')];
    final day = numbers[order.indexOf('dd')];
    return _valid(year, month, day);
  }

  /// Formats the date with the default pattern of [locale].
  String format(FombokLocale locale) {
    final pattern = locale.datePattern;
    final separator = _separatorOf(pattern);
    final order = _orderOf(pattern);
    final parts = order
        .map((token) {
          switch (token) {
            case 'yyyy':
              return year.toString().padLeft(4, '0');
            case 'MM':
              return month.toString().padLeft(2, '0');
            case 'dd':
              return day.toString().padLeft(2, '0');
            default:
              return '';
          }
        })
        .toList(growable: false);
    return parts.join(separator);
  }

  /// Formats the digits typed so far with the locale date mask, one digit at
  /// a time, so a text field can apply it on every change.
  ///
  /// [input] is the raw text; non-digits are dropped and [locale] chooses the
  /// order and separator of the mask.
  static String mask(String input, FombokLocale locale) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    final pattern = locale.datePattern;
    final separator = _separatorOf(pattern);
    final order = _orderOf(pattern);
    final lengths = order
        .map((token) => token == 'yyyy' ? 4 : 2)
        .toList(growable: false);
    final total = lengths.fold<int>(0, (sum, value) => sum + value);
    final clipped = digits.length > total ? digits.substring(0, total) : digits;
    final buffer = StringBuffer();
    var cursor = 0;
    for (var i = 0; i < lengths.length; i++) {
      if (cursor >= clipped.length) {
        break;
      }
      if (i > 0) {
        buffer.write(separator);
      }
      final end = cursor + lengths[i] > clipped.length
          ? clipped.length
          : cursor + lengths[i];
      buffer.write(clipped.substring(cursor, end));
      cursor = end;
    }
    return buffer.toString();
  }

  /// Whether this is a real calendar date, leap years included.
  bool get isValid => _valid(year, month, day) != null;

  static FombokDateOnly? _valid(int year, int month, int day) {
    if (year < 1 || year > 9999) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1) {
      return null;
    }
    final days = _daysInMonth(year, month);
    if (day > days) {
      return null;
    }
    return FombokDateOnly(year, month, day);
  }

  static int _daysInMonth(int year, int month) {
    const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2) {
      final leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
      return leap ? 29 : 28;
    }
    return days[month - 1];
  }

  static List<String> _orderOf(String pattern) {
    final parts = pattern.split(RegExp(r'[/\-.]'));
    return parts;
  }

  static String _separatorOf(String pattern) {
    final match = RegExp(r'[/\-.]').firstMatch(pattern);
    return match?.group(0) ?? '/';
  }

  static int _yearLengthOf(String pattern) =>
      _orderOf(pattern).contains('yyyy') ? 4 : 2;

  /// Whether [other] is a [FombokDateOnly] with the same components.
  @override
  bool operator ==(Object other) =>
      other is FombokDateOnly &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  /// Hash of the calendar components.
  @override
  int get hashCode => Object.hash(year, month, day);

  /// ISO-8601 form `yyyy-MM-dd`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// Interop from the core local date to the locale date-only type.
extension FombokLocalDateToDateOnly on FombokLocalDate {
  /// Converts this core local date into a [FombokDateOnly] with the same
  /// components.
  FombokDateOnly toDateOnly() => FombokDateOnly(year, month, day);
}
