/// Mask, parse, format and validate rules behind the field descriptors of
/// decision 0035, built on the locale value objects of decisions 0030 and
/// 0032 so the two sides never diverge.
///
/// Each rule is pure Dart: the formatter masks the text as the user types,
/// the parser returns the canonical wire value, the output formatter turns a
/// typed value into display text and the validator returns violation codes.
/// The back end and the database remain the source of truth for validation.
library;

import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/locale/documents/documents.dart';
import 'package:fombok/src/locale/email.dart';
import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/locale_defaults.dart';
import 'package:fombok/src/locale/phone/fombok_phone_number.dart';
import 'package:fombok/src/locale/phone/fombok_phone_profile.dart';
import 'package:fombok/src/locale/phone/fombok_phone_type.dart';

export '../locale/phone/fombok_phone_type.dart';
import 'package:fombok/src/locale/postal_code.dart';
import 'package:fombok/src/money/money.dart';

String _digitsOnly(String raw, {int? limit}) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (limit != null && digits.length > limit) {
    return digits.substring(0, limit);
  }
  return digits;
}

String _alnumUpper(String raw) =>
    raw.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');

String _significantDigitsOnly(String raw, {int? limit}) {
  final digits = _digitsOnly(raw, limit: limit);
  var start = 0;
  while (start < digits.length - 1 && digits.codeUnitAt(start) == 0x30) {
    start++;
  }
  return start == 0 ? digits : digits.substring(start);
}

String _groupThousands(String whole, String separator) {
  if (separator.isEmpty || whole.length <= 3) {
    return whole;
  }
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) {
      buffer.write(separator);
    }
    buffer.write(whole[i]);
  }
  return buffer.toString();
}

/// Currency metadata for [code], falling back to the BRL metadata when the
/// code is unknown.
FombokCurrencyInfo fombokCurrencyInfoFor(String code) {
  for (final locale in FombokLocale.values) {
    final info = locale.currency;
    if (info.code == code) {
      return info;
    }
  }
  const fallback = FombokCurrencyInfo(
    code: 'BRL',
    symbol: r'R$',
    minorUnits: 2,
    decimalSeparator: ',',
    groupSeparator: '.',
    symbolBefore: true,
  );
  return code == fallback.code ? fallback : _withCode(fallback, code);
}

FombokCurrencyInfo _withCode(FombokCurrencyInfo info, String code) =>
    FombokCurrencyInfo(
      code: code,
      symbol: code,
      minorUnits: info.minorUnits,
      decimalSeparator: info.decimalSeparator,
      groupSeparator: info.groupSeparator,
      symbolBefore: info.symbolBefore,
    );

FombokLocale _localeOf(String tag) =>
    FombokLocale.tryParse(tag) ?? FombokLocale.ptBr;

/// CPF rule built on [FombokCpf]: mask `000.000.000-00`, parse to 11 digits.
abstract final class FombokCpfRule {
  /// Applies the CPF mask to [raw] while the user types.
  static String formatInput(String raw) => FombokCpf.mask(raw);

  /// Parses [raw] to the 11 digit wire value, or null when incomplete.
  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    return digits.length == 11 ? digits : null;
  }

  /// Formats a wire value or typed object [value] as `000.000.000-00`.
  static String formatOutput(Object? value) {
    if (value == null) return '';
    final digits = _digitsOnly(value.toString(), limit: 11);
    return digits.length == 11 ? FombokCpf.format(digits) : value.toString();
  }

  /// Whether [raw] is a valid CPF.
  static bool isValid(String raw) => FombokCpf.isValid(raw);

  /// Validates [value], returning `cpf.format`, `cpf.invalid` or an empty list.
  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    if (digits.length != 11) {
      return const ['cpf.format'];
    }
    return FombokCpf.isValid(digits) ? const [] : const ['cpf.invalid'];
  }
}

/// CNPJ rule built on [FombokCnpj], numeric and 2026 alphanumeric.
abstract final class FombokCnpjRule {
  /// Applies the CNPJ mask to [raw] while the user types.
  static String formatInput(String raw) => FombokCnpj.mask(raw);

  /// Parses [raw] to the 14 character wire value, or null when incomplete.
  static String? parse(String raw) {
    final text = _alnumUpper(raw);
    return text.length == 14 ? text : null;
  }

  /// Formats a wire value or typed object [value] as `AA.AAA.AAA/AAAA-00`.
  static String formatOutput(Object? value) {
    if (value == null) return '';
    final text = _alnumUpper(value.toString());
    return text.length == 14 ? FombokCnpj.format(text) : value.toString();
  }

  /// Whether [raw] is a valid CNPJ, numeric or alphanumeric.
  static bool isValid(String raw) => FombokCnpj.isValid(raw);

  /// Validates [value], returning `cnpj.format`, `cnpj.invalid` or an empty
  /// list.
  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final text = _alnumUpper(value.toString());
    if (text.length != 14) {
      return const ['cnpj.format'];
    }
    return FombokCnpj.isValid(text) ? const [] : const ['cnpj.invalid'];
  }
}

/// Phone rule built on [FombokPhoneNumber]: libphonenumber validation and the
/// AsYouType formatter, parameterized by the locale of `@Phone` and by the
/// DDI, DDD and type options of decision 0078.
abstract final class FombokPhoneRule {
  /// Formats [raw] as the user types for [locale], default `pt-BR`.
  static String formatInput(
    String raw, {
    String locale = 'pt-BR',
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) => FombokPhoneNumber.formatAsYouType(
    raw,
    locale: _localeOf(locale),
    ddi: ddi,
    ddd: ddd,
    type: type,
  );

  /// Parses [raw] to its digits when it is a valid phone number for [locale]
  /// and the options, or null otherwise.
  static String? parse(
    String raw, {
    String locale = 'pt-BR',
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) {
    final loc = _localeOf(locale);
    for (final candidate in _phoneCandidates(
      raw,
      loc,
      ddi: ddi,
      ddd: ddd,
      type: type,
    )) {
      if (FombokPhoneNumber.tryParse(candidate, locale: loc, type: type) !=
          null) {
        return _digitsOnly(raw);
      }
    }
    return null;
  }

  /// Formats [value] in the display format of [locale], or returns the raw
  /// text when it does not parse.
  static String formatOutput(
    Object? value, {
    String locale = 'pt-BR',
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) {
    if (value == null) return '';
    final raw = value.toString();
    final loc = _localeOf(locale);
    if (!ddi && ddd && type == null) {
      final parsed = FombokPhoneNumber.tryParse(raw, locale: loc);
      return parsed?.national ?? raw;
    }
    var candidates = _phoneCandidates(
      raw,
      loc,
      ddi: ddi,
      ddd: ddd,
      type: type,
    );
    if (candidates.isEmpty && ddi) {
      // A stored value is the national digits; format it with the DDI
      // prefix for the initial value of the field.
      final profile = fombokPhoneProfileFor(loc);
      var digits = _digitsOnly(raw);
      if (digits.length > _maxPlaceholderDigits(profile) &&
          digits.startsWith(profile.countryCode)) {
        digits = digits.substring(profile.countryCode.length);
      }
      if (digits.isNotEmpty) {
        candidates = [digits];
      }
    }
    for (final candidate in candidates) {
      if (FombokPhoneNumber.tryParse(candidate, locale: loc, type: type) !=
          null) {
        if (ddd) {
          return formatInput(
            candidate,
            locale: locale,
            ddi: ddi,
            ddd: true,
            type: type,
          );
        }
        return formatInput(
          _subscriberDigitsOf(candidate, loc, type),
          locale: locale,
          ddi: ddi,
          ddd: false,
          type: type,
        );
      }
    }
    return raw;
  }

  /// Whether [raw] is a valid phone number for [locale] and the options.
  static bool isValid(
    String raw, {
    String locale = 'pt-BR',
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) => validate(
    raw,
    locale: locale,
    ddi: ddi,
    ddd: ddd,
    type: type,
  ).isEmpty;

  /// Validates [value] for [locale] and the options, returning
  /// `phone.format`, `phone.invalid`, `phone.mobile` or `phone.landline`, or
  /// an empty list.
  static List<String> validate(
    Object? value, {
    String locale = 'pt-BR',
    bool ddi = false,
    bool ddd = true,
    FombokPhoneType? type,
  }) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final raw = value.toString();
    final loc = _localeOf(locale);
    final candidates = _phoneCandidates(
      raw,
      loc,
      ddi: ddi,
      ddd: ddd,
      type: type,
    );
    for (final candidate in candidates) {
      if (FombokPhoneNumber.tryParse(candidate, locale: loc, type: type) !=
          null) {
        return const [];
      }
    }
    if (type != null) {
      for (final candidate in candidates) {
        if (FombokPhoneNumber.tryParse(candidate, locale: loc) != null) {
          return ['phone.${type.name}'];
        }
      }
    }
    final profile = fombokPhoneProfileFor(loc);
    final digits = _nationalDigitsForLength(raw, profile, ddi: ddi);
    return digits.length < profile.minNationalDigits
        ? const ['phone.format']
        : const ['phone.invalid'];
  }

  static List<String> _phoneCandidates(
    String raw,
    FombokLocale locale, {
    required bool ddi,
    required bool ddd,
    FombokPhoneType? type,
  }) {
    var digits = _digitsOnly(raw);
    if (digits.isEmpty) {
      return const [];
    }
    final profile = fombokPhoneProfileFor(locale);
    if (ddi) {
      final trimmed = raw.trimLeft();
      if (trimmed.startsWith('+')) {
        if (!digits.startsWith(profile.countryCode)) {
          return const [];
        }
        digits = digits.substring(profile.countryCode.length);
        if (digits.isEmpty) {
          return const [];
        }
      } else if (digits.length > _maxPlaceholderDigits(profile) &&
          digits.startsWith(profile.countryCode)) {
        digits = digits.substring(profile.countryCode.length);
      } else {
        return const [];
      }
    }
    if (ddd) {
      return [digits];
    }
    final result = <String>[];
    final types = type == null
        ? const [FombokPhoneType.mobile, FombokPhoneType.landline]
        : [type];
    for (final candidateType in types) {
      final template = profile.subscriberTemplateFor(candidateType);
      if (digits.length == FombokPhoneProfile.templateDigits(template)) {
        final combined = '${profile.subscriberPrefix(candidateType)}$digits';
        if (!result.contains(combined)) {
          result.add(combined);
        }
      }
    }
    return result;
  }

  static int _maxPlaceholderDigits(FombokPhoneProfile profile) {
    final mobile = profile.mobilePlaceholder
        .replaceAll(RegExp(r'[^0]'), '')
        .length;
    final landline = profile.landlinePlaceholder
        .replaceAll(RegExp(r'[^0]'), '')
        .length;
    return mobile > landline ? mobile : landline;
  }

  static String _nationalDigitsForLength(
    String raw,
    FombokPhoneProfile profile, {
    required bool ddi,
  }) {
    var digits = _digitsOnly(raw);
    if (ddi) {
      if (raw.trimLeft().startsWith('+')) {
        if (digits.startsWith(profile.countryCode)) {
          digits = digits.substring(profile.countryCode.length);
        }
      } else if (digits.length > _maxPlaceholderDigits(profile) &&
          digits.startsWith(profile.countryCode)) {
        digits = digits.substring(profile.countryCode.length);
      }
    }
    return digits;
  }

  static String _subscriberDigitsOf(
    String candidate,
    FombokLocale locale,
    FombokPhoneType? type,
  ) {
    final profile = fombokPhoneProfileFor(locale);
    final prefixes = <String>[
      if (type == null || type == FombokPhoneType.mobile)
        profile.subscriberPrefix(FombokPhoneType.mobile),
      if (type == null || type == FombokPhoneType.landline)
        profile.subscriberPrefix(FombokPhoneType.landline),
    ];
    for (final prefix in prefixes) {
      if (candidate.startsWith(prefix)) {
        return candidate.substring(prefix.length);
      }
    }
    return candidate;
  }
}

/// Email rule built on [FombokEmailValidator], one global rule (0032).
abstract final class FombokEmailRule {
  /// Whether [raw] has a valid email format.
  static bool isValid(String raw) => FombokEmailValidator.isValid(raw);

  /// Leaves [raw] unchanged: an email has no typing mask.
  static String formatInput(String raw) => raw;

  /// Parses [raw] to the trimmed address when valid, or null otherwise.
  static String? parse(String raw) => isValid(raw) ? raw.trim() : null;

  /// Formats [value] as its string form, or an empty string when null.
  static String formatOutput(Object? value) => value?.toString() ?? '';

  /// Validates [value], returning `email.invalid` or an empty list.
  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    return isValid(value.toString()) ? const [] : const ['email.invalid'];
  }
}

/// Postal code rule built on [FombokPostalCodeValue], parameterized by the
/// locale of `@PostalCode`.
abstract final class FombokPostalCodeRule {
  /// Formats [raw] as the user types for [locale], default `pt-BR`.
  static String formatInput(String raw, {String locale = 'pt-BR'}) =>
      FombokPostalCodeValue.mask(raw, _localeOf(locale));

  /// Parses [raw] to its canonical wire value when valid for [locale], or
  /// null when incomplete or invalid.
  static String? parse(String raw, {String locale = 'pt-BR'}) {
    final loc = _localeOf(locale);
    if (!FombokPostalCodeValue.isValid(raw, loc)) {
      return null;
    }
    return _postalWire(raw, loc);
  }

  /// Formats [value] in the display form of [locale], or returns the raw text
  /// when it does not validate.
  static String formatOutput(Object? value, {String locale = 'pt-BR'}) {
    if (value == null) return '';
    final loc = _localeOf(locale);
    final raw = value.toString();
    return FombokPostalCodeValue.isValid(raw, loc)
        ? FombokPostalCodeValue.format(raw, loc)
        : raw;
  }

  /// Whether [raw] is a valid postal code for [locale].
  static bool isValid(String raw, {String locale = 'pt-BR'}) =>
      FombokPostalCodeValue.isValid(raw, _localeOf(locale));

  /// Validates [value] for [locale], returning `postalCode.format`,
  /// `postalCode.invalid` or an empty list.
  static List<String> validate(Object? value, {String locale = 'pt-BR'}) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final loc = _localeOf(locale);
    final raw = value.toString();
    if (FombokPostalCodeValue.isValid(raw, loc)) {
      return const [];
    }
    final compact = raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final minDigits = switch (loc) {
      FombokLocale.ptBr => 8,
      FombokLocale.en => 5,
      FombokLocale.es || FombokLocale.fr => 5,
      FombokLocale.ja => 7,
      FombokLocale.zh => 6,
    };
    return compact.length < minDigits
        ? const ['postalCode.format']
        : const ['postalCode.invalid'];
  }

  static String _postalWire(String raw, FombokLocale locale) {
    if (locale == FombokLocale.en) {
      return raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    }
    return _digitsOnly(raw);
  }
}

/// FombokMoney rule built on [FombokMoney] and [FombokCurrencyInfo], parameterized by the
/// currency and the scale of `@Money`.
abstract final class FombokMoneyRule {
  /// Formats [raw] as the user types for [currency] and [scale], filling the
  /// digits from the right into the decimal places.
  ///
  /// Throws an [ArgumentError] when [scale] is negative.
  static String formatInput(
    String raw, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must not be negative.');
    }
    final digits = _significantDigitsOnly(raw, limit: 18);
    if (digits.isEmpty) return '';
    final info = fombokCurrencyInfoFor(currency);
    if (scale == 0) {
      return _groupThousands(digits, info.groupSeparator);
    }
    final text = digits.length <= scale
        ? digits.padLeft(scale + 1, '0')
        : digits;
    final whole = text.substring(0, text.length - scale);
    final fraction = text.substring(text.length - scale);
    return '${_groupThousands(whole, info.groupSeparator)}'
        '${info.decimalSeparator}$fraction';
  }

  /// The typed text becomes a plain decimal string, e.g. `1234.56`.
  ///
  /// Returns null when [raw] has no digits. Throws an [ArgumentError] when
  /// [scale] is negative.
  static String? parse(String raw, {String currency = 'BRL', int scale = 2}) {
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must not be negative.');
    }
    final digits = _digitsOnly(raw, limit: 18);
    if (digits.isEmpty) return null;
    if (scale == 0) return digits;
    final text = digits.length <= scale
        ? digits.padLeft(scale + 1, '0')
        : digits;
    final whole = text.substring(0, text.length - scale);
    final fraction = text.substring(text.length - scale);
    return '$whole.$fraction';
  }

  /// Formats [value] with the group and decimal separators of [currency],
  /// rounded to [scale] digits when the value carries more decimals.
  static String formatOutput(
    Object? value, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (value == null) return '';
    final wire = value is FombokMoney ? value.toWireString() : value.toString();
    final FombokMoney parsed;
    try {
      parsed = FombokMoney.parse(wire, currency: currency);
    } on FormatException {
      return wire;
    }
    final info = fombokCurrencyInfoFor(currency);
    final plain = parsed.toWireString();
    final negative = plain.startsWith('-');
    final unsigned = negative ? plain.substring(1) : plain;
    final dot = unsigned.indexOf('.');
    final whole = dot < 0 ? unsigned : unsigned.substring(0, dot);
    final fraction = dot < 0 ? '' : unsigned.substring(dot + 1);
    final sign = negative ? '-' : '';
    final grouped = _groupThousands(whole, info.groupSeparator);
    if (scale == 0) {
      return '$sign$grouped';
    }
    final padded = fraction.length >= scale
        ? fraction.substring(0, scale)
        : fraction.padRight(scale, '0');
    return '$sign$grouped${info.decimalSeparator}$padded';
  }

  /// Validates [value] as an amount of [currency] and [scale], returning
  /// `money.double`, `money.invalid` or an empty list.
  static List<String> validate(
    Object? value, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    if (value is FombokMoney) {
      return const [];
    }
    if (value is double) {
      return const ['money.double'];
    }
    try {
      FombokMoney.parse(value.toString(), currency: currency);
      return const [];
    } on FormatException {
      return const ['money.invalid'];
    }
  }
}

/// Date rule built on the core date types, parameterized by the pattern of
/// `@Date`.
abstract final class FombokDateRule {
  static List<String> _tokens(String pattern) =>
      pattern.split(RegExp(r'[/\-.]'));

  static String _separator(String pattern) =>
      RegExp(r'[/\-.]').firstMatch(pattern)?.group(0) ?? '/';

  /// Formats [raw] as the user types following [pattern], default
  /// `dd/MM/yyyy`.
  static String formatInput(String raw, {String pattern = 'dd/MM/yyyy'}) {
    final digits = _digitsOnly(raw);
    final tokens = _tokens(pattern);
    final lengths = tokens.map((token) => token == 'yyyy' ? 4 : 2).toList();
    final total = lengths.fold<int>(0, (sum, value) => sum + value);
    final clipped = digits.length > total ? digits.substring(0, total) : digits;
    final separator = _separator(pattern);
    final buffer = StringBuffer();
    var cursor = 0;
    for (var i = 0; i < lengths.length; i++) {
      if (cursor >= clipped.length) break;
      if (i > 0) buffer.write(separator);
      final end = cursor + lengths[i] > clipped.length
          ? clipped.length
          : cursor + lengths[i];
      buffer.write(clipped.substring(cursor, end));
      cursor = end;
    }
    return buffer.toString();
  }

  /// Parses [raw] in [pattern] or ISO-8601 to the ISO wire value
  /// `yyyy-MM-dd`, or null when it is not a real date.
  static String? parse(String raw, {String pattern = 'dd/MM/yyyy'}) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      try {
        return FombokLocalDate.parse(text).toIso8601String();
      } on FormatException {
        return null;
      }
    }
    final separator = _separator(pattern);
    final tokens = _tokens(pattern);
    final parts = text.split(separator);
    if (parts.length != 3) return null;
    final values = <String, String>{};
    for (var i = 0; i < 3; i++) {
      final token = tokens[i];
      final part = parts[i];
      if (token == 'yyyy' && part.length != 4) return null;
      if (token != 'yyyy' &&
          (part.length != 2 || !RegExp(r'^\d+$').hasMatch(part))) {
        return null;
      }
      if (token == 'yyyy' && !RegExp(r'^\d{4}$').hasMatch(part)) return null;
      values[token] = part;
    }
    final iso = '${values['yyyy']}-${values['MM']}-${values['dd']}';
    try {
      return FombokLocalDate.parse(iso).toIso8601String();
    } on FormatException {
      return null;
    }
  }

  /// Formats [value] with [pattern], accepting a core date, a date time or
  /// an ISO or patterned string.
  static String formatOutput(Object? value, {String pattern = 'dd/MM/yyyy'}) {
    if (value == null) return '';
    final FombokLocalDate? date;
    if (value is FombokLocalDateTime) {
      date = value.date;
    } else if (value is FombokLocalDate) {
      date = value;
    } else {
      final iso = parse(value.toString(), pattern: pattern);
      date = iso == null ? null : FombokLocalDate.parse(iso);
    }
    final resolved = date;
    if (resolved == null) return value.toString();
    final separator = _separator(pattern);
    final tokens = _tokens(pattern);
    final parts = tokens
        .map((token) {
          switch (token) {
            case 'yyyy':
              return resolved.year.toString().padLeft(4, '0');
            case 'MM':
              return resolved.month.toString().padLeft(2, '0');
            case 'dd':
              return resolved.day.toString().padLeft(2, '0');
            default:
              return '';
          }
        })
        .toList(growable: false);
    return parts.join(separator);
  }

  /// Validates [value] as a date in [pattern], returning `date.invalid` or an
  /// empty list.
  static List<String> validate(Object? value, {String pattern = 'dd/MM/yyyy'}) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    if (value is FombokLocalDate || value is FombokLocalDateTime) {
      return const [];
    }
    return parse(value.toString(), pattern: pattern) == null
        ? const ['date.invalid']
        : const [];
  }
}

/// Plain text rule: no mask, everything accepted.
abstract final class FombokTextRule {
  /// Leaves [raw] unchanged: plain text has no mask.
  static String formatInput(String raw) => raw;

  /// Parses [raw] to itself when it has content, or null when blank.
  static String? parse(String raw) => raw.trim().isEmpty ? null : raw;

  /// Formats [value] as its string form, or an empty string when null.
  static String formatOutput(Object? value) => value?.toString() ?? '';

  /// Always returns an empty list: plain text has no type rule.
  static List<String> validate(Object? value) => const [];
}

String _docMask(String raw, String Function(String) mask) => mask(raw);

/// Shared shape of a document rule built on one locale document class.
class _FombokDocumentRule {
  const _FombokDocumentRule({
    required this.code,
    required this.mask,
    required this.format,
    required this.isValid,
    required this.clean,
    required this.expectedLength,
  });

  final String code;
  final String Function(String) mask;
  final String Function(String) format;
  final bool Function(String) isValid;
  final String Function(String) clean;
  final int expectedLength;

  String formatInput(String raw) => _docMask(raw, mask);

  String? parse(String raw) {
    final cleaned = clean(raw);
    return cleaned.length == expectedLength ? cleaned : null;
  }

  String formatOutput(Object? value) {
    if (value == null) return '';
    final cleaned = clean(value.toString());
    return cleaned.length == expectedLength
        ? format(cleaned)
        : value.toString();
  }

  List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final cleaned = clean(value.toString());
    if (cleaned.length != expectedLength) {
      return ['$code.format'];
    }
    return isValid(cleaned) ? const [] : ['$code.invalid'];
  }
}

final _FombokDocumentRule _ssnRule = _FombokDocumentRule(
  code: 'ssn',
  mask: FombokSsn.mask,
  format: FombokSsn.format,
  isValid: FombokSsn.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// SSN rule built on [FombokSsn] (United States, structural only).
abstract final class FombokSsnRule {
  /// Applies the SSN mask to [raw] while the user types.
  static String formatInput(String raw) => _ssnRule.formatInput(raw);

  /// Parses [raw] to the 9 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _ssnRule.parse(raw);

  /// Formats a wire value or typed object [value] with the SSN mask.
  static String formatOutput(Object? value) => _ssnRule.formatOutput(value);

  /// Whether [raw] is a valid SSN (United States).
  static bool isValid(String raw) => FombokSsn.isValid(raw);

  /// Validates [value], returning `ssn.format`, `ssn.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _ssnRule.validate(value);
}

final _FombokDocumentRule _einRule = _FombokDocumentRule(
  code: 'ein',
  mask: FombokEin.mask,
  format: FombokEin.format,
  isValid: FombokEin.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// EIN rule built on [FombokEin] (United States).
abstract final class FombokEinRule {
  /// Applies the EIN mask to [raw] while the user types.
  static String formatInput(String raw) => _einRule.formatInput(raw);

  /// Parses [raw] to the 9 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _einRule.parse(raw);

  /// Formats a wire value or typed object [value] with the EIN mask.
  static String formatOutput(Object? value) => _einRule.formatOutput(value);

  /// Whether [raw] is a valid EIN (United States).
  static bool isValid(String raw) => FombokEin.isValid(raw);

  /// Validates [value], returning `ein.format`, `ein.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _einRule.validate(value);
}

final _FombokDocumentRule _dniRule = _FombokDocumentRule(
  code: 'dni',
  mask: FombokDni.mask,
  format: FombokDni.format,
  isValid: FombokDni.isValid,
  clean: _alnumUpper,
  expectedLength: 9,
);

/// DNI rule built on [FombokDni] (Spain).
abstract final class FombokDniRule {
  /// Applies the DNI mask to [raw] while the user types.
  static String formatInput(String raw) => _dniRule.formatInput(raw);

  /// Parses [raw] to the 9 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _dniRule.parse(raw);

  /// Formats a wire value or typed object [value] with the DNI mask.
  static String formatOutput(Object? value) => _dniRule.formatOutput(value);

  /// Whether [raw] is a valid DNI (Spain).
  static bool isValid(String raw) => FombokDni.isValid(raw);

  /// Validates [value], returning `dni.format`, `dni.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _dniRule.validate(value);
}

final _FombokDocumentRule _nieRule = _FombokDocumentRule(
  code: 'nie',
  mask: FombokNie.mask,
  format: FombokNie.format,
  isValid: FombokNie.isValid,
  clean: _alnumUpper,
  expectedLength: 9,
);

/// NIE rule built on [FombokNie] (Spain).
abstract final class FombokNieRule {
  /// Applies the NIE mask to [raw] while the user types.
  static String formatInput(String raw) => _nieRule.formatInput(raw);

  /// Parses [raw] to the 9 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _nieRule.parse(raw);

  /// Formats a wire value or typed object [value] with the NIE mask.
  static String formatOutput(Object? value) => _nieRule.formatOutput(value);

  /// Whether [raw] is a valid NIE (Spain).
  static bool isValid(String raw) => FombokNie.isValid(raw);

  /// Validates [value], returning `nie.format`, `nie.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _nieRule.validate(value);
}

final _FombokDocumentRule _sirenRule = _FombokDocumentRule(
  code: 'siren',
  mask: FombokSiren.mask,
  format: FombokSiren.format,
  isValid: FombokSiren.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// SIREN rule built on [FombokSiren] (France).
abstract final class FombokSirenRule {
  /// Applies the SIREN mask to [raw] while the user types.
  static String formatInput(String raw) => _sirenRule.formatInput(raw);

  /// Parses [raw] to the 9 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _sirenRule.parse(raw);

  /// Formats a wire value or typed object [value] with the SIREN mask.
  static String formatOutput(Object? value) => _sirenRule.formatOutput(value);

  /// Whether [raw] is a valid SIREN (France).
  static bool isValid(String raw) => FombokSiren.isValid(raw);

  /// Validates [value], returning `siren.format`, `siren.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _sirenRule.validate(value);
}

final _FombokDocumentRule _siretRule = _FombokDocumentRule(
  code: 'siret',
  mask: FombokSiret.mask,
  format: FombokSiret.format,
  isValid: FombokSiret.isValid,
  clean: _digitsOnly,
  expectedLength: 14,
);

/// SIRET rule built on [FombokSiret] (France).
abstract final class FombokSiretRule {
  /// Applies the SIRET mask to [raw] while the user types.
  static String formatInput(String raw) => _siretRule.formatInput(raw);

  /// Parses [raw] to the 14 character wire value, or null when
  /// incomplete.
  static String? parse(String raw) => _siretRule.parse(raw);

  /// Formats a wire value or typed object [value] with the SIRET mask.
  static String formatOutput(Object? value) => _siretRule.formatOutput(value);

  /// Whether [raw] is a valid SIRET (France).
  static bool isValid(String raw) => FombokSiret.isValid(raw);

  /// Validates [value], returning `siret.format`, `siret.invalid` or an
  /// empty list.
  static List<String> validate(Object? value) => _siretRule.validate(value);
}

final _FombokDocumentRule _jpRule = _FombokDocumentRule(
  code: 'jpCorporateNumber',
  mask: FombokJpCorporateNumber.mask,
  format: FombokJpCorporateNumber.format,
  isValid: FombokJpCorporateNumber.isValid,
  clean: _digitsOnly,
  expectedLength: 13,
);

/// Japanese corporate number rule built on [FombokJpCorporateNumber].
abstract final class FombokJpCorporateNumberRule {
  /// Applies the Japanese corporate number mask to [raw] while the user types.
  static String formatInput(String raw) => _jpRule.formatInput(raw);

  /// Parses [raw] to the 13 digit wire value, or null when incomplete.
  static String? parse(String raw) => _jpRule.parse(raw);

  /// Formats a wire value or typed object [value] as 13 digits.
  static String formatOutput(Object? value) => _jpRule.formatOutput(value);

  /// Whether [raw] is a valid Japanese corporate number.
  static bool isValid(String raw) => FombokJpCorporateNumber.isValid(raw);

  /// Validates [value], returning `jpCorporateNumber.format`,
  /// `jpCorporateNumber.invalid` or an empty list.
  static List<String> validate(Object? value) => _jpRule.validate(value);
}

final _FombokDocumentRule _cnRule = _FombokDocumentRule(
  code: 'cnUnifiedSocialCreditCode',
  mask: FombokCnUnifiedSocialCreditCode.mask,
  format: FombokCnUnifiedSocialCreditCode.format,
  isValid: FombokCnUnifiedSocialCreditCode.isValid,
  clean: _alnumUpper,
  expectedLength: 18,
);

/// Chinese unified social credit code rule built on
/// [FombokCnUnifiedSocialCreditCode].
abstract final class FombokCnUnifiedSocialCreditCodeRule {
  /// Formats [raw] as the user types: uppercase alphanumeric, capped at 18
  /// characters.
  static String formatInput(String raw) => _cnRule.formatInput(raw);

  /// Parses [raw] to the 18 character wire value, or null when incomplete.
  static String? parse(String raw) => _cnRule.parse(raw);

  /// Formats a wire value or typed object [value] as 18 uppercase characters.
  static String formatOutput(Object? value) => _cnRule.formatOutput(value);

  /// Whether [raw] is a valid Chinese unified social credit code.
  static bool isValid(String raw) =>
      FombokCnUnifiedSocialCreditCode.isValid(raw);

  /// Validates [value], returning `cnUnifiedSocialCreditCode.format`,
  /// `cnUnifiedSocialCreditCode.invalid` or an empty list.
  static List<String> validate(Object? value) => _cnRule.validate(value);
}
