/// The FombokMoney value object (decision 0042, details 0009 and 0022).
///
/// Jackson sends a `BigDecimal` as a JSON string in plain decimal notation,
/// for example `"1234.56"`. FombokMoney holds the amount as a scaled integer count
/// of minor units in a [BigInt] plus the currency code, so no `double`
/// participates anywhere in the path and two decimals round trip with zero
/// precision loss.
library;

import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

/// An exact decimal amount plus its currency code.
///
/// The amount is a scaled integer count of minor units in a [BigInt] plus the
/// scale and the currency code (decision 0042). No `double` participates
/// anywhere in the path: `"1234.56"` is 123456 at scale 2, and two decimals
/// round trip with zero precision loss.
class FombokMoney implements Comparable<FombokMoney> {
  /// Builds an amount from its scaled integer units: 123456 at scale 2 is
  /// 1234.56. Never goes through a floating point value.
  const FombokMoney({
    required this.minorUnits,
    required this.scale,
    required this.currency,
  }) : assert(scale >= 0, 'FombokMoney scale must not be negative.');

  /// Builds an amount from its minor units with the default scale of two.
  const FombokMoney.fromUnits(
    this.minorUnits, {
    this.currency = defaultCurrency,
    this.scale = defaultScale,
  }) : assert(scale >= 0, 'FombokMoney scale must not be negative.');

  /// The default currency code of the pt-BR locale (decision 0030).
  static const String defaultCurrency = 'BRL';

  /// The default number of decimal digits of the default currency.
  static const int defaultScale = 2;

  /// Longest wire decimal accepted by [FombokMoney.parse]. Longer input is rejected
  /// with a readable error instead of feeding an unbounded integer.
  static const int maxWireLength = 64;

  /// Largest number of decimal places accepted and combined by arithmetic.
  /// Keeps the rescaling power of ten bounded.
  static const int maxScale = 18;

  /// The amount in minor units: 1234.56 at scale 2 is the BigInt 123456.
  final BigInt minorUnits;

  /// Number of decimal digits in [minorUnits]. Never negative.
  final int scale;

  /// ISO 4217 currency code, for example `BRL`.
  final String currency;

  static final RegExp _plainDecimal = RegExp(r'^([+-])?(\d+)(?:\.(\d+))?$');

  /// Reads a plain decimal string such as `"1234.56"` or `"-0.5"`.
  ///
  /// Plain notation only: an exponent such as `1E+2`, which Jackson can emit
  /// for a BigDecimal, is rejected with a readable error instead of being
  /// guessed. Any number of fraction digits is accepted and kept as the scale,
  /// so nothing is rounded and nothing is lost.
  factory FombokMoney.parse(String wire, {String currency = defaultCurrency}) {
    final text = wire.trim();
    if (text.length > maxWireLength) {
      throw FormatException(
        'FombokMoney expects a plain decimal string such as "1234.56" or "-0.50" '
        'of at most $maxWireLength characters, received a text of '
        '${text.length} characters.',
      );
    }
    final match = _plainDecimal.firstMatch(text);
    if (match == null) {
      throw FormatException(
        'FombokMoney expects a plain decimal string such as "1234.56" or "-0.50", '
        'received "$wire".',
      );
    }
    final negative = match.group(1) == '-';
    final whole = match.group(2)!;
    final fraction = match.group(3) ?? '';
    if (fraction.length > maxScale) {
      throw FormatException(
        'FombokMoney accepts at most $maxScale decimal places, received '
        '${fraction.length}.',
      );
    }
    final digits = BigInt.parse('$whole$fraction');
    return FombokMoney(
      minorUnits: negative ? -digits : digits,
      scale: fraction.length,
      currency: currency,
    );
  }

  /// Zero in [currency] with the default scale and [scale].
  ///
  /// Throws an [ArgumentError] when [scale] is negative.
  factory FombokMoney.zero({
    String currency = defaultCurrency,
    int scale = defaultScale,
  }) {
    if (scale < 0) {
      throw ArgumentError.value(
        scale,
        'scale',
        'FombokMoney scale must not be negative.',
      );
    }
    return FombokMoney(
      minorUnits: BigInt.zero,
      scale: scale,
      currency: currency,
    );
  }

  /// Writes the amount in plain decimal notation, without an exponent.
  ///
  /// For example 123456 at scale 2 becomes `"1234.56"`; the exact scale is
  /// kept, so 0.50 stays `"0.50"`.
  String toWireString() {
    final negative = minorUnits.isNegative;
    var digits = minorUnits.abs().toString();
    final sign = negative ? '-' : '';
    if (scale == 0) {
      return '$sign$digits';
    }
    if (digits.length <= scale) {
      digits = digits.padLeft(scale + 1, '0');
    }
    final split = digits.length - scale;
    return '$sign${digits.substring(0, split)}.${digits.substring(split)}';
  }

  /// Whether the amount is zero, whatever its scale.
  bool get isZero => minorUnits == BigInt.zero;

  /// Whether the amount is negative.
  bool get isNegative => minorUnits.isNegative;

  /// Adds two amounts of the same currency, aligning their scales.
  FombokMoney operator +(FombokMoney other) {
    final target = _alignedScale(other);
    return FombokMoney(
      minorUnits: _rescaled(target) + other._rescaled(target),
      scale: target,
      currency: currency,
    );
  }

  /// Subtracts two amounts of the same currency, aligning their scales.
  FombokMoney operator -(FombokMoney other) {
    final target = _alignedScale(other);
    return FombokMoney(
      minorUnits: _rescaled(target) - other._rescaled(target),
      scale: target,
      currency: currency,
    );
  }

  /// Negates the amount, keeping scale and currency.
  FombokMoney operator -() =>
      FombokMoney(minorUnits: -minorUnits, scale: scale, currency: currency);

  int _alignedScale(FombokMoney other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Cannot combine $currency with ${other.currency}. Convert the '
        'currencies first.',
      );
    }
    if (scale > maxScale || other.scale > maxScale) {
      throw ArgumentError(
        'FombokMoney scale is limited to $maxScale decimal places.',
      );
    }
    return scale >= other.scale ? scale : other.scale;
  }

  BigInt _rescaled(int target) {
    if (scale == target) {
      return minorUnits;
    }
    return minorUnits * BigInt.from(10).pow(target - scale);
  }

  /// Orders two amounts by value after aligning their scales.
  ///
  /// Throws an [ArgumentError] when the currencies differ or a scale exceeds
  /// [maxScale].
  @override
  int compareTo(FombokMoney other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot compare $currency with ${other.currency}.');
    }
    final target = _alignedScale(other);
    return _rescaled(target).compareTo(other._rescaled(target));
  }

  /// Whether [other] is the same amount in the same currency, whatever its
  /// scale.
  @override
  bool operator ==(Object other) =>
      other is FombokMoney &&
      other.currency == currency &&
      other.compareTo(this) == 0;

  /// Hash of the numeric value (trailing zeros stripped) and the currency.
  @override
  int get hashCode {
    // Strip trailing zeros of the fractional part so 12.50 and 12.5 hash equal.
    var units = minorUnits;
    var digits = scale;
    final ten = BigInt.from(10);
    while (digits > 0 && units % ten == BigInt.zero) {
      units = units ~/ ten;
      digits--;
    }
    return Object.hash(units, digits, currency);
  }

  /// Plain decimal amount followed by the currency code.
  @override
  String toString() => '${toWireString()} $currency';
}

/// Maps a [FombokMoney] to its plain decimal string and back (decision 0042).
class FombokMoneyMapper extends SimpleMapper<FombokMoney> {
  /// Creates the mapper with the [currency] used for payloads that carry
  /// only the amount.
  const FombokMoneyMapper({this.currency = FombokMoney.defaultCurrency});

  /// Currency applied when the payload carries only the amount.
  final String currency;

  /// Reads [value] from a plain decimal string or an integer count of minor
  /// units.
  ///
  /// A `double` is refused with a [FormatException]: a float loses cents.
  @override
  FombokMoney decode(Object value) {
    if (value is FombokMoney) {
      return value;
    }
    if (value is String) {
      return FombokMoney.parse(value, currency: currency);
    }
    if (value is int) {
      return FombokMoney(
        minorUnits: BigInt.from(value),
        scale: 0,
        currency: currency,
      );
    }
    throw FormatException(
      'FombokMoney over the wire must be a decimal string such as "1234.56", '
      'received ${value.runtimeType}. A double is never accepted because it '
      'loses cents.',
    );
  }

  /// Writes [self] in plain decimal notation.
  @override
  Object? encode(FombokMoney self) => self.toWireString();
}

/// Field hook that decodes and encodes a [FombokMoney] with the currency declared by
/// `@Money(currency: ...)` instead of the global default (decision 0042).
class FombokMoneyHook extends MappingHook {
  /// Creates the hook with the [currency] declared by `@Money(currency: ...)`.
  const FombokMoneyHook({required this.currency});

  /// Currency applied when the payload carries only the amount.
  final String currency;

  /// Reads [value] into a [FombokMoney] in [currency] before the mapper runs.
  ///
  /// A null, a [FombokMoney], a plain decimal string and an integer count of
  /// minor units are accepted; a `double` throws a [FormatException].
  @override
  Object? beforeDecode(Object? value) {
    if (value == null || value is FombokMoney) {
      return value;
    }
    if (value is String) {
      return FombokMoney.parse(value, currency: currency);
    }
    if (value is int) {
      return FombokMoney(
        minorUnits: BigInt.from(value),
        scale: 0,
        currency: currency,
      );
    }
    throw FormatException(
      'FombokMoney over the wire must be a decimal string such as "1234.56", '
      'received ${value.runtimeType}. A double is never accepted because it '
      'loses cents.',
    );
  }
}
