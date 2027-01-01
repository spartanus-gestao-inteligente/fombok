/// Database date ranges for `FombokTextField(databaseType: ...)` (decisions 0085 and 0091).
///
/// The wire value stays the ISO-8601 `yyyy-MM-dd` string, so a selectable date
/// always has a four digit year from 0001 to 9999. The database type narrows
/// the calendar navigation range and the selectable range where the database
/// is stricter (MySQL and MariaDB start at year 1000). The official limits
/// were researched from the current documentation of each database and are
/// recorded in `decisions/0085`.
library;

/// A database type accepted by `FombokTextField(databaseType: ...)`.
enum FombokDatabaseType {
  /// Dart `DateTime` default (the same as omitting the parameter).
  dart('dart', -271821, 275760),

  /// PostgreSQL `date`, 4713 BC to 5874897 AD (astronomical year -4712).
  postgres('postgres', -4712, 5874897),

  /// MySQL `DATE`, 1000-01-01 to 9999-12-31.
  mysql('mysql', 1000, 9999),

  /// MariaDB `DATE`, 1000-01-01 to 9999-12-31.
  mariadb('mariadb', 1000, 9999),

  /// SQL Server `date`, 0001-01-01 to 9999-12-31.
  sqlserver('sqlserver', 1, 9999),

  /// Oracle Database `DATE`, 4712 BC to 9999-12-31.
  oracle('oracle', -4712, 9999);

  const FombokDatabaseType(this.wireName, this.minYear, this.maxYear);

  /// Lower case name accepted in the annotation and in `fombok.yaml`.
  final String wireName;

  /// First year of the real database range (may be negative).
  final int minYear;

  /// Last year of the real database range.
  final int maxYear;

  /// The navigation and selection range of this database type.
  FombokDateRange get dateRange => FombokDateRange(
    minYear: minYear,
    maxYear: maxYear,
    selectableMinYear: minYear < 1 ? 1 : minYear,
    selectableMaxYear: maxYear > 9999 ? 9999 : maxYear,
  );

  /// Parses a database type name case-insensitively; returns null when the
  /// name is outside the closed set.
  static FombokDatabaseType? tryParse(String? value) {
    final normalised = (value ?? '').trim().toLowerCase();
    if (normalised.isEmpty) {
      return FombokDatabaseType.dart;
    }
    for (final type in FombokDatabaseType.values) {
      if (type.wireName == normalised) {
        return type;
      }
    }
    return null;
  }
}

/// Navigation range and ISO selectable range of a database type.
class FombokDateRange {
  /// Creates a range. [minYear] and [maxYear] are the navigation bounds and
  /// [selectableMinYear] and [selectableMaxYear] are the years the ISO wire
  /// format accepts for selection.
  const FombokDateRange({
    required this.minYear,
    required this.maxYear,
    required this.selectableMinYear,
    required this.selectableMaxYear,
  });

  /// First navigable year (may be negative, as in the astronomical year of a
  /// BC date).
  final int minYear;

  /// Last navigable year.
  final int maxYear;

  /// First selectable year (four digit ISO wire).
  final int selectableMinYear;

  /// Last selectable year (four digit ISO wire).
  final int selectableMaxYear;

  /// Whether [year] is inside the selectable wire range.
  bool canSelectYear(int year) =>
      year >= selectableMinYear && year <= selectableMaxYear;

  /// Whether the full date is inside both the real range and the selectable
  /// range.
  bool canSelectDate(int year, int month, int day) {
    if (!canSelectYear(year) || year < minYear || year > maxYear) {
      return false;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return false;
    }
    return day <= _daysInMonth(year, month);
  }

  static int _daysInMonth(int year, int month) {
    if (month == 2) {
      final leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
      return leap ? 29 : 28;
    }
    if (month == 4 || month == 6 || month == 9 || month == 11) {
      return 30;
    }
    return 31;
  }

  @override
  bool operator ==(Object other) =>
      other is FombokDateRange &&
      other.minYear == minYear &&
      other.maxYear == maxYear &&
      other.selectableMinYear == selectableMinYear &&
      other.selectableMaxYear == selectableMaxYear;

  @override
  int get hashCode =>
      Object.hash(minYear, maxYear, selectableMinYear, selectableMaxYear);

  @override
  String toString() =>
      'FombokDateRange($minYear..$maxYear, selectable '
      '$selectableMinYear..$selectableMaxYear)';
}

/// Resolves [databaseType] case-insensitively. Null, empty or an unknown
/// name falls back to the Dart default; the generator rejects unknown names
/// before generation.
FombokDateRange fombokDateRangeFor(String? databaseType) =>
    (FombokDatabaseType.tryParse(databaseType) ?? FombokDatabaseType.dart)
        .dateRange;
