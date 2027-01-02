import 'fombok_locale.dart';

/// Currency metadata of a locale: the default currency and how its amount is
/// written in that locale (decisions 0030 and 0042).
///
/// The amount itself is never a [double]: the caller keeps it as minor units
/// (`1.234,56` is `123456` with two minor units) and this class only formats
/// or parses the text. The `Money` type of the data layer carries the same
/// scaled integer value.
class FombokCurrencyInfo {
  /// Creates the currency metadata of one locale.
  ///
  /// [code] is the ISO 4217 code, [symbol] the display symbol, [minorUnits]
  /// the number of decimal places, [decimalSeparator] and [groupSeparator]
  /// the text separators and [symbolBefore] tells whether the symbol goes
  /// before the amount.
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

  /// Separator between the whole part and the fraction, for example `,`.
  final String decimalSeparator;

  /// Separator between groups of three digits, for example `.`.
  final String groupSeparator;

  /// Whether the symbol goes before the amount, as in `R$ 1.234,56`.
  final bool symbolBefore;

  /// Formats an amount written in minor units.
  ///
  /// [minorUnits] is a [BigInt] so no precision is lost, exactly as the money
  /// contract of decision 0042 requires. [withSymbol] includes the currency
  /// symbol and [withSign] keeps the minus sign of a negative amount.
  String format(
    BigInt minorUnits, {
    bool withSymbol = true,
    bool withSign = true,
  }) {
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
    final number = fraction.isEmpty
        ? grouped
        : '$grouped$decimalSeparator$fraction';
    final sign = negative && withSign ? '-' : '';
    if (!withSymbol) {
      return '$sign$number';
    }
    return symbolBefore ? '$sign$symbol $number' : '$sign$number $symbol';
  }

  /// Longest text accepted by [parse], so a hostile input never feeds an
  /// unbounded integer.
  static const int maxParseLength = 64;

  /// Formats digits as the user types with the mask of this currency. The
  /// digits fill the minor units from the right, capped at 18 digits, and the
  /// symbol is not included.
  String mask(String input) {
    final rawDigits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawDigits.isEmpty) {
      return '';
    }
    final clipped = rawDigits.length > 18
        ? rawDigits.substring(0, 18)
        : rawDigits;
    var start = 0;
    while (start < clipped.length - 1 && clipped.codeUnitAt(start) == 0x30) {
      start++;
    }
    final digits = start == 0 ? clipped : clipped.substring(start);
    if (minorUnits == 0) {
      return _group(digits);
    }
    final padded = digits.length <= minorUnits
        ? digits.padLeft(minorUnits + 1, '0')
        : digits;
    final whole = padded.substring(0, padded.length - minorUnits);
    final fraction = padded.substring(padded.length - minorUnits);
    return '${_group(whole)}$decimalSeparator$fraction';
  }

  /// Parses a formatted amount back into minor units, or null when the text
  /// is not a valid amount for this locale.
  ///
  /// The currency symbol is ignored when present. More fraction digits than
  /// [minorUnits], a wrong group shape and input longer than [maxParseLength]
  /// return null.
  BigInt? parse(String input) {
    if (input.length > maxParseLength) {
      return null;
    }
    var text = input.trim();
    if (text.isEmpty) {
      return null;
    }
    // The symbol is decoration for the parse, not an error.
    text = text.replaceAll(symbol, '').trim();
    if (text.isEmpty) {
      return null;
    }
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1).trim();
    }
    if (text.isEmpty) {
      return null;
    }
    final parts = text.split(decimalSeparator);
    if (parts.length > 2) {
      return null;
    }
    final whole = parts[0];
    final fraction = parts.length == 2 ? parts[1] : '';
    if (whole.isNotEmpty && !_validGrouped(whole)) {
      return null;
    }
    if (fraction.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fraction)) {
      return null;
    }
    if (whole.isEmpty && fraction.isEmpty) {
      return null;
    }
    if (minorUnits == 0 && fraction.isNotEmpty) {
      return null;
    }
    if (fraction.length > minorUnits) {
      return null;
    }
    final paddedFraction = fraction.padRight(minorUnits, '0');
    final plainWhole = groupSeparator.isEmpty || !whole.contains(groupSeparator)
        ? whole
        : whole.replaceAll(groupSeparator, '');
    if (plainWhole.isNotEmpty && !RegExp(r'^\d+$').hasMatch(plainWhole)) {
      return null;
    }
    final combined = '${plainWhole.isEmpty ? '0' : plainWhole}$paddedFraction';
    if (combined.length > maxParseLength) {
      return null;
    }
    final value = BigInt.tryParse(combined);
    if (value == null) {
      return null;
    }
    return negative ? -value : value;
  }

  /// Whether [text] is a plain digit run or a correctly grouped number with
  /// the group separator of this locale (groups of three from the right).
  bool _validGrouped(String text) {
    if (groupSeparator.isEmpty || !text.contains(groupSeparator)) {
      return RegExp(r'^\d+$').hasMatch(text);
    }
    final escaped = RegExp.escape(groupSeparator);
    return RegExp(r'^\d{1,3}(?:' + escaped + r'\d{3})+$').hasMatch(text);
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
