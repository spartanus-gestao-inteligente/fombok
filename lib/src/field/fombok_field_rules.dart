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

FombokCurrencyInfo _currencyInfoFor(String code) {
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

/// CPF rule built on [Cpf]: mask `000.000.000-00`, parse to 11 digits.
abstract final class FombokCpfRule {
  static String formatInput(String raw) => Cpf.mask(raw);

  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    return digits.length == 11 ? digits : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final digits = _digitsOnly(value.toString(), limit: 11);
    return digits.length == 11 ? Cpf.format(digits) : value.toString();
  }

  static bool isValid(String raw) => Cpf.isValid(raw);

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    if (digits.length != 11) {
      return const ['cpf.format'];
    }
    return Cpf.isValid(digits) ? const [] : const ['cpf.invalid'];
  }
}

/// CNPJ rule built on [Cnpj], numeric and 2026 alphanumeric.
abstract final class FombokCnpjRule {
  static String formatInput(String raw) => Cnpj.mask(raw);

  static String? parse(String raw) {
    final text = _alnumUpper(raw);
    return text.length == 14 ? text : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final text = _alnumUpper(value.toString());
    return text.length == 14 ? Cnpj.format(text) : value.toString();
  }

  static bool isValid(String raw) => Cnpj.isValid(raw);

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final text = _alnumUpper(value.toString());
    if (text.length != 14) {
      return const ['cnpj.format'];
    }
    return Cnpj.isValid(text) ? const [] : const ['cnpj.invalid'];
  }
}

/// Phone rule built on [FombokPhoneNumber]: libphonenumber validation and the
/// AsYouType formatter, parameterized by the locale of `@FombokPhone`.
abstract final class FombokPhoneRule {
  static String formatInput(String raw, {String locale = 'pt-BR'}) =>
      FombokPhoneNumber.formatAsYouType(raw, locale: _localeOf(locale));

  static String? parse(String raw, {String locale = 'pt-BR'}) {
    final loc = _localeOf(locale);
    if (!FombokPhoneNumber.isValid(raw, locale: loc)) {
      return null;
    }
    return _digitsOnly(raw);
  }

  static String formatOutput(Object? value, {String locale = 'pt-BR'}) {
    if (value == null) return '';
    final raw = value.toString();
    final parsed = FombokPhoneNumber.tryParse(raw, locale: _localeOf(locale));
    return parsed?.national ?? raw;
  }

  static bool isValid(String raw, {String locale = 'pt-BR'}) =>
      FombokPhoneNumber.isValid(raw, locale: _localeOf(locale));

  static List<String> validate(Object? value, {String locale = 'pt-BR'}) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final loc = _localeOf(locale);
    if (FombokPhoneNumber.isValid(value.toString(), locale: loc)) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    return digits.length < 10 ? const ['phone.format'] : const ['phone.invalid'];
  }
}

/// Email rule built on [FombokEmailValidator], one global rule (0032).
abstract final class FombokEmailRule {
  static bool isValid(String raw) => FombokEmailValidator.isValid(raw);

  static String formatInput(String raw) => raw;

  static String? parse(String raw) => isValid(raw) ? raw.trim() : null;

  static String formatOutput(Object? value) => value?.toString() ?? '';

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    return isValid(value.toString()) ? const [] : const ['email.invalid'];
  }
}

/// Postal code rule built on [FombokPostalCodeValue], parameterized by the
/// locale of `@FombokPostalCode`.
abstract final class FombokPostalCodeRule {
  static String formatInput(String raw, {String locale = 'pt-BR'}) =>
      FombokPostalCodeValue.mask(raw, _localeOf(locale));

  static String? parse(String raw, {String locale = 'pt-BR'}) {
    final loc = _localeOf(locale);
    if (!FombokPostalCodeValue.isValid(raw, loc)) {
      return null;
    }
    return _postalWire(raw, loc);
  }

  static String formatOutput(Object? value, {String locale = 'pt-BR'}) {
    if (value == null) return '';
    final loc = _localeOf(locale);
    final raw = value.toString();
    return FombokPostalCodeValue.isValid(raw, loc)
        ? FombokPostalCodeValue.format(raw, loc)
        : raw;
  }

  static bool isValid(String raw, {String locale = 'pt-BR'}) =>
      FombokPostalCodeValue.isValid(raw, _localeOf(locale));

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

/// Money rule built on [Money] and [FombokCurrencyInfo], parameterized by the
/// currency and the scale of `@FombokMoney`.
abstract final class FombokMoneyRule {
  static String formatInput(
    String raw, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (scale < 0) {
      throw ArgumentError.value(scale, 'scale', 'Scale must not be negative.');
    }
    final digits = _digitsOnly(raw, limit: 18);
    if (digits.isEmpty) return '';
    final info = _currencyInfoFor(currency);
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
  static String? parse(
    String raw, {
    String currency = 'BRL',
    int scale = 2,
  }) {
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

  static String formatOutput(
    Object? value, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (value == null) return '';
    final wire = value is Money ? value.toWireString() : value.toString();
    final Money parsed;
    try {
      parsed = Money.parse(wire, currency: currency);
    } on FormatException {
      return wire;
    }
    final info = _currencyInfoFor(currency);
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

  static List<String> validate(
    Object? value, {
    String currency = 'BRL',
    int scale = 2,
  }) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    if (value is Money) {
      return const [];
    }
    if (value is double) {
      return const ['money.double'];
    }
    try {
      Money.parse(value.toString(), currency: currency);
      return const [];
    } on FormatException {
      return const ['money.invalid'];
    }
  }
}

/// Date rule built on the core date types, parameterized by the pattern of
/// `@FombokDate`.
abstract final class FombokDateRule {
  static List<String> _tokens(String pattern) =>
      pattern.split(RegExp(r'[/\-.]'));

  static String _separator(String pattern) =>
      RegExp(r'[/\-.]').firstMatch(pattern)?.group(0) ?? '/';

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
      if (token != 'yyyy' && (part.length != 2 || !RegExp(r'^\d+$').hasMatch(part))) {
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
    final parts = tokens.map((token) {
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
    }).toList(growable: false);
    return parts.join(separator);
  }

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
  static String formatInput(String raw) => raw;

  static String? parse(String raw) => raw.trim().isEmpty ? null : raw;

  static String formatOutput(Object? value) => value?.toString() ?? '';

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
    return cleaned.length == expectedLength ? format(cleaned) : value.toString();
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
  mask: Ssn.mask,
  format: Ssn.format,
  isValid: Ssn.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// SSN rule built on [Ssn] (United States, structural only).
abstract final class FombokSsnRule {
  static String formatInput(String raw) => _ssnRule.formatInput(raw);
  static String? parse(String raw) => _ssnRule.parse(raw);
  static String formatOutput(Object? value) => _ssnRule.formatOutput(value);
  static bool isValid(String raw) => Ssn.isValid(raw);
  static List<String> validate(Object? value) => _ssnRule.validate(value);
}

final _FombokDocumentRule _einRule = _FombokDocumentRule(
  code: 'ein',
  mask: Ein.mask,
  format: Ein.format,
  isValid: Ein.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// EIN rule built on [Ein] (United States).
abstract final class FombokEinRule {
  static String formatInput(String raw) => _einRule.formatInput(raw);
  static String? parse(String raw) => _einRule.parse(raw);
  static String formatOutput(Object? value) => _einRule.formatOutput(value);
  static bool isValid(String raw) => Ein.isValid(raw);
  static List<String> validate(Object? value) => _einRule.validate(value);
}

final _FombokDocumentRule _dniRule = _FombokDocumentRule(
  code: 'dni',
  mask: Dni.mask,
  format: Dni.format,
  isValid: Dni.isValid,
  clean: _alnumUpper,
  expectedLength: 9,
);

/// DNI rule built on [Dni] (Spain).
abstract final class FombokDniRule {
  static String formatInput(String raw) => _dniRule.formatInput(raw);
  static String? parse(String raw) => _dniRule.parse(raw);
  static String formatOutput(Object? value) => _dniRule.formatOutput(value);
  static bool isValid(String raw) => Dni.isValid(raw);
  static List<String> validate(Object? value) => _dniRule.validate(value);
}

final _FombokDocumentRule _nieRule = _FombokDocumentRule(
  code: 'nie',
  mask: Nie.mask,
  format: Nie.format,
  isValid: Nie.isValid,
  clean: _alnumUpper,
  expectedLength: 9,
);

/// NIE rule built on [Nie] (Spain).
abstract final class FombokNieRule {
  static String formatInput(String raw) => _nieRule.formatInput(raw);
  static String? parse(String raw) => _nieRule.parse(raw);
  static String formatOutput(Object? value) => _nieRule.formatOutput(value);
  static bool isValid(String raw) => Nie.isValid(raw);
  static List<String> validate(Object? value) => _nieRule.validate(value);
}

final _FombokDocumentRule _sirenRule = _FombokDocumentRule(
  code: 'siren',
  mask: Siren.mask,
  format: Siren.format,
  isValid: Siren.isValid,
  clean: _digitsOnly,
  expectedLength: 9,
);

/// SIREN rule built on [Siren] (France).
abstract final class FombokSirenRule {
  static String formatInput(String raw) => _sirenRule.formatInput(raw);
  static String? parse(String raw) => _sirenRule.parse(raw);
  static String formatOutput(Object? value) => _sirenRule.formatOutput(value);
  static bool isValid(String raw) => Siren.isValid(raw);
  static List<String> validate(Object? value) => _sirenRule.validate(value);
}

final _FombokDocumentRule _siretRule = _FombokDocumentRule(
  code: 'siret',
  mask: Siret.mask,
  format: Siret.format,
  isValid: Siret.isValid,
  clean: _digitsOnly,
  expectedLength: 14,
);

/// SIRET rule built on [Siret] (France).
abstract final class FombokSiretRule {
  static String formatInput(String raw) => _siretRule.formatInput(raw);
  static String? parse(String raw) => _siretRule.parse(raw);
  static String formatOutput(Object? value) => _siretRule.formatOutput(value);
  static bool isValid(String raw) => Siret.isValid(raw);
  static List<String> validate(Object? value) => _siretRule.validate(value);
}

final _FombokDocumentRule _jpRule = _FombokDocumentRule(
  code: 'jpCorporateNumber',
  mask: JpCorporateNumber.mask,
  format: JpCorporateNumber.format,
  isValid: JpCorporateNumber.isValid,
  clean: _digitsOnly,
  expectedLength: 13,
);

/// Japanese corporate number rule built on [JpCorporateNumber].
abstract final class FombokJpCorporateNumberRule {
  static String formatInput(String raw) => _jpRule.formatInput(raw);
  static String? parse(String raw) => _jpRule.parse(raw);
  static String formatOutput(Object? value) => _jpRule.formatOutput(value);
  static bool isValid(String raw) => JpCorporateNumber.isValid(raw);
  static List<String> validate(Object? value) => _jpRule.validate(value);
}

final _FombokDocumentRule _cnRule = _FombokDocumentRule(
  code: 'cnUnifiedSocialCreditCode',
  mask: CnUnifiedSocialCreditCode.mask,
  format: CnUnifiedSocialCreditCode.format,
  isValid: CnUnifiedSocialCreditCode.isValid,
  clean: _alnumUpper,
  expectedLength: 18,
);

/// Chinese unified social credit code rule built on
/// [CnUnifiedSocialCreditCode].
abstract final class FombokCnUnifiedSocialCreditCodeRule {
  static String formatInput(String raw) => _cnRule.formatInput(raw);
  static String? parse(String raw) => _cnRule.parse(raw);
  static String formatOutput(Object? value) => _cnRule.formatOutput(value);
  static bool isValid(String raw) => CnUnifiedSocialCreditCode.isValid(raw);
  static List<String> validate(Object? value) => _cnRule.validate(value);
}
