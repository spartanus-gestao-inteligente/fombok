import 'fombok_locale.dart';

/// Currency metadata of a locale: the default currency and how its amount is
/// written in that locale (decisions 0030 and 0042).
///
/// The amount itself is never a [double]: the caller keeps it as minor units
/// (`1.234,56` is `123456` with two minor units) and this class only formats
/// or parses the text. The `Money` type of the data layer carries the same
/// scaled integer value.
class FombokCurrencyInfo {
  const FombokCurrencyInfo({
    required this.code,
    required this.symbol,
    required this.minorUnits,
    required this.decimalSeparator,
    required this.groupSeparator,
    required this.symbolBefore,
  });

  /// ISO 4217 code, for example `BRL`.
  final String code;

  /// Display symbol, for example `R$`.
  final String symbol;

  /// Number of decimal places: 2 for most currencies, 0 for the yen.
  final int minorUnits;

  final String decimalSeparator;
  final String groupSeparator;

  /// Whether the symbol goes before the amount, as in `R$ 1.234,56`.
  final bool symbolBefore;

  /// Formats an amount written in minor units.
  ///
  /// [minorUnits] is a [BigInt] so no precision is lost, exactly as the money
  /// contract of decision 0042 requires.
  String format(BigInt minorUnits, {bool withSymbol = true, bool withSign = true}) {
    final negative = minorUnits.isNegative;
    var digits = minorUnits.abs().toString();
    String fraction = '';
    if (this.minorUnits > 0) {
      final padded = digits.length <= this.minorUnits
          ? digits.padLeft(this.minorUnits + 1, '0')
          : digits;
      fraction = padded.substring(padded.length - this.minorUnits);
      digits = padded.substring(0, padded.length - this.minorUnits);
    }
    final grouped = _group(digits);
    final number = fraction.isEmpty ? grouped : '$grouped$decimalSeparator$fraction';
    final sign = negative && withSign ? '-' : '';
    if (!withSymbol) {
      return '$sign$number';
    }
    return symbolBefore ? '$sign$symbol $number' : '$sign$number $symbol';
  }

  /// Parses a formatted amount back into minor units, or null when the text
  /// is not a valid amount for this locale.
  BigInt? parse(String input) {
    var text = input.trim();
    if (text.isEmpty) {
      return null;
    }
    // The symbol is decoration for the parse, not an error.
    text = text.replaceAll(symbol, '').replaceAll(' ', '').trim();
    if (text.isEmpty) {
      return null;
    }
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    }
    // Group separators are removed, the decimal separator is the last dot.
    text = text.replaceAll(groupSeparator, '');
    final parts = text.split(decimalSeparator);
    if (parts.length > 2) {
      return null;
    }
    final whole = parts[0];
    final fraction = parts.length == 2 ? parts[1] : '';
    if (whole.isNotEmpty && !RegExp(r'^\d+$').hasMatch(whole)) {
      return null;
    }
    if (fraction.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fraction)) {
      return null;
    }
    if (minorUnits == 0 && fraction.isNotEmpty) {
      return null;
    }
    if (fraction.length > minorUnits) {
      return null;
    }
    final paddedFraction = fraction.padRight(minorUnits, '0');
    final combined = '${whole.isEmpty ? '0' : whole}$paddedFraction';
    final value = BigInt.tryParse(combined);
    if (value == null) {
      return null;
    }
    return negative ? -value : value;
  }

  String _group(String digits) {
    if (groupSeparator.isEmpty || digits.length <= 3) {
      return digits;
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(groupSeparator);
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

/// Locale defaults of currency and date (decision 0030).
extension FombokLocaleDefaults on FombokLocale {
  /// The default currency of the locale.
  FombokCurrencyInfo get currency {
    switch (this) {
      case FombokLocale.ptBr:
        return const FombokCurrencyInfo(
          code: 'BRL',
          symbol: 'R\$',
          minorUnits: 2,
          decimalSeparator: ',',
          groupSeparator: '.',
          symbolBefore: true,
        );
      case FombokLocale.en:
        return const FombokCurrencyInfo(
          code: 'USD',
          symbol: '\$',
          minorUnits: 2,
          decimalSeparator: '.',
          groupSeparator: ',',
          symbolBefore: true,
        );
      case FombokLocale.es:
        return const FombokCurrencyInfo(
          code: 'EUR',
          symbol: '€',
          minorUnits: 2,
          decimalSeparator: ',',
          groupSeparator: '.',
          symbolBefore: false,
        );
      case FombokLocale.fr:
        return const FombokCurrencyInfo(
          code: 'EUR',
          symbol: '€',
          minorUnits: 2,
          decimalSeparator: ',',
          groupSeparator: ' ',
          symbolBefore: false,
        );
      case FombokLocale.ja:
        return const FombokCurrencyInfo(
          code: 'JPY',
          symbol: '¥',
          minorUnits: 0,
          decimalSeparator: '.',
          groupSeparator: ',',
          symbolBefore: true,
        );
      case FombokLocale.zh:
        return const FombokCurrencyInfo(
          code: 'CNY',
          symbol: '¥',
          minorUnits: 2,
          decimalSeparator: '.',
          groupSeparator: ',',
          symbolBefore: true,
        );
    }
  }

  /// Default date pattern of the locale, day/month/year, month/day/year or
  /// year/month/day, with the separator used locally.
  String get datePattern {
    switch (this) {
      case FombokLocale.ptBr:
        return 'dd/MM/yyyy';
      case FombokLocale.en:
        return 'MM/dd/yyyy';
      case FombokLocale.es:
        return 'dd/MM/yyyy';
      case FombokLocale.fr:
        return 'dd/MM/yyyy';
      case FombokLocale.ja:
        return 'yyyy/MM/dd';
      case FombokLocale.zh:
        return 'yyyy-MM-dd';
    }
  }
}
