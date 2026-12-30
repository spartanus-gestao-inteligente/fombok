/// Mask, parse, format and validate rules behind the field descriptors of
/// decision 0035, for the type rules the descriptor can be bound to.
///
/// Each rule is pure Dart: the formatter masks the text as the user types,
/// the parser returns the canonical wire value, the output formatter turns a
/// typed value into display text and the validator returns violation codes.
/// The pt-BR rules follow decisions 0030 and 0032; the back end and the
/// database remain the source of truth for validation.
library;

import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/money/money.dart';

String _digitsOnly(String raw, {int? limit}) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (limit != null && digits.length > limit) {
    return digits.substring(0, limit);
  }
  return digits;
}

String _groupThousands(String whole) {
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(whole[i]);
  }
  return buffer.toString();
}

/// CPF rule: mask `000.000.000-00`, parse to 11 digits, check digits.
abstract final class FombokCpfRule {
  static String formatInput(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    if (digits.length <= 3) return digits;
    if (digits.length <= 6) {
      return '${digits.substring(0, 3)}.${digits.substring(3)}';
    }
    if (digits.length <= 9) {
      return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.${digits.substring(6)}';
    }
    return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.'
        '${digits.substring(6, 9)}-${digits.substring(9)}';
  }

  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    return digits.length == 11 ? digits : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final digits = _digitsOnly(value.toString(), limit: 11);
    return digits.length == 11 ? formatInput(digits) : value.toString();
  }

  static bool isValid(String raw) {
    final digits = _digitsOnly(raw);
    if (digits.length != 11) return false;
    if (RegExp(r'^(\d)\1{10}$').hasMatch(digits)) return false;
    return _digitFor(digits.substring(0, 9)) == int.parse(digits[9]) &&
        _digitFor(digits.substring(0, 10)) == int.parse(digits[10]);
  }

  static int _digitFor(String base) {
    var sum = 0;
    for (var i = 0; i < base.length; i++) {
      sum += int.parse(base[i]) * ((base.length + 1) - i);
    }
    final remainder = (sum * 10) % 11;
    return remainder == 10 ? 0 : remainder;
  }

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    if (digits.length != 11) {
      return const ['cpf.format'];
    }
    return isValid(digits) ? const [] : const ['cpf.invalid'];
  }
}

/// CNPJ rule: mask `00.000.000/0000-00`, accepting the numeric and the
/// alphanumeric CNPJ (twelve alphanumeric positions plus two check digits).
abstract final class FombokCnpjRule {
  static String _clean(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return cleaned.length > 14 ? cleaned.substring(0, 14) : cleaned;
  }

  static String formatInput(String raw) {
    final text = _clean(raw);
    if (text.length <= 2) return text;
    if (text.length <= 5) return '${text.substring(0, 2)}.${text.substring(2)}';
    if (text.length <= 8) {
      return '${text.substring(0, 2)}.${text.substring(2, 5)}.${text.substring(5)}';
    }
    if (text.length <= 12) {
      return '${text.substring(0, 2)}.${text.substring(2, 5)}.'
          '${text.substring(5, 8)}/${text.substring(8)}';
    }
    return '${text.substring(0, 2)}.${text.substring(2, 5)}.'
        '${text.substring(5, 8)}/${text.substring(8, 12)}-${text.substring(12)}';
  }

  static String? parse(String raw) {
    final text = _clean(raw);
    return text.length == 14 ? text : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final text = _clean(value.toString());
    return text.length == 14 ? formatInput(text) : value.toString();
  }

  static bool isValid(String raw) {
    final text = _clean(raw).toUpperCase();
    if (text.length != 14) return false;
    if (RegExp(r'^(\d)\1{13}$').hasMatch(text)) return false;
    if (!RegExp(r'^[0-9]{2}$').hasMatch(text.substring(12))) return false;
    return _digitFor(text.substring(0, 12)) == int.parse(text[12]) &&
        _digitFor(text.substring(0, 13)) == int.parse(text[13]);
  }

  static int _digitFor(String base) {
    const weights = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    final start = weights.length - base.length;
    var sum = 0;
    for (var i = 0; i < base.length; i++) {
      sum += (base.codeUnitAt(i) - 48) * weights[start + i];
    }
    final remainder = sum % 11;
    return remainder < 2 ? 0 : 11 - remainder;
  }

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final text = _clean(value.toString());
    if (text.length != 14) {
      return const ['cnpj.format'];
    }
    return isValid(text) ? const [] : const ['cnpj.invalid'];
  }
}

/// Phone rule for pt-BR: `(00) 0000-0000` and `(00) 00000-0000`.
abstract final class FombokPhoneRule {
  static String formatInput(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    if (digits.isEmpty) return '';
    if (digits.length <= 2) return '($digits';
    final area = digits.substring(0, 2);
    final number = digits.substring(2);
    // A subscriber starting with 9 is a mobile and takes the 5 digit split;
    // otherwise the landline split stays at 4 digits.
    final mobile = number.startsWith('9');
    if (mobile) {
      if (number.length <= 5) return '($area) $number';
      return '($area) ${number.substring(0, 5)}-${number.substring(5)}';
    }
    if (number.length <= 4) return '($area) $number';
    return '($area) ${number.substring(0, 4)}-${number.substring(4)}';
  }

  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 11);
    return digits.length == 10 || digits.length == 11 ? digits : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final digits = _digitsOnly(value.toString(), limit: 11);
    return digits.length == 10 || digits.length == 11
        ? formatInput(digits)
        : value.toString();
  }

  static bool isValid(String raw) {
    final digits = _digitsOnly(raw);
    if (digits.length != 10 && digits.length != 11) return false;
    if (digits[0] == '0' || digits[1] == '0') return false;
    if (digits.length == 11) {
      return digits[2] == '9';
    }
    final subscriber = int.parse(digits[2]);
    return subscriber >= 2 && subscriber <= 5;
  }

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    if (digits.length != 10 && digits.length != 11) {
      return const ['phone.format'];
    }
    return isValid(digits) ? const [] : const ['phone.invalid'];
  }
}

/// Email rule: format only, one global rule (decision 0032).
abstract final class FombokEmailRule {
  // Single at sign, allowed local part, domain with at least one dot, no
  // consecutive dots, standard length limits. No existence check.
  static final RegExp _pattern = RegExp(
    r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~.-]+@[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?"
    r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+$',
  );

  static bool isValid(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text.length > 254) return false;
    if ('..'.allMatches(text).isNotEmpty) return false;
    final at = text.indexOf('@');
    if (at <= 0 || at != text.lastIndexOf('@')) return false;
    final local = text.substring(0, at);
    if (local.length > 64) return false;
    if (local.startsWith('.') || local.endsWith('.')) return false;
    return _pattern.hasMatch(text);
  }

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

/// Postal code rule for pt-BR: CEP `00000-000`.
abstract final class FombokPostalCodeRule {
  static String formatInput(String raw) {
    final digits = _digitsOnly(raw, limit: 8);
    if (digits.length <= 5) return digits;
    return '${digits.substring(0, 5)}-${digits.substring(5)}';
  }

  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 8);
    return digits.length == 8 ? digits : null;
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final digits = _digitsOnly(value.toString(), limit: 8);
    return digits.length == 8 ? formatInput(digits) : value.toString();
  }

  static bool isValid(String raw) {
    final digits = _digitsOnly(raw);
    return digits.length == 8 && digits != '00000000';
  }

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    final digits = _digitsOnly(value.toString());
    if (digits.length != 8) {
      return const ['postalCode.format'];
    }
    return isValid(digits) ? const [] : const ['postalCode.invalid'];
  }
}

/// Money rule: pt-BR mask with cents fill, plain decimal string on the wire,
/// never a double (decision 0042).
abstract final class FombokMoneyRule {
  static const int _scale = 2;

  static String formatInput(String raw) {
    final digits = _digitsOnly(raw, limit: 16);
    if (digits.isEmpty) return '';
    final text = digits.padLeft(_scale + 1, '0');
    final whole = text.substring(0, text.length - _scale);
    final fraction = text.substring(text.length - _scale);
    return '${_groupThousands(whole)},$fraction';
  }

  /// The typed text becomes a plain decimal string, e.g. `1234.56`.
  static String? parse(String raw) {
    final digits = _digitsOnly(raw, limit: 16);
    if (digits.isEmpty) return null;
    final text = digits.padLeft(_scale + 1, '0');
    final whole = text.substring(0, text.length - _scale);
    final fraction = text.substring(text.length - _scale);
    return '$whole.$fraction';
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    final wire = value is Money ? value.toWireString() : value.toString();
    final Money parsed;
    try {
      parsed = Money.parse(wire);
    } on FormatException {
      // Text that is not a plain decimal is shown as given, as every other
      // output rule does, instead of breaking the field that displays it.
      return wire;
    }
    final plain = parsed.toWireString();
    final dot = plain.indexOf('.');
    final whole = dot < 0 ? plain : plain.substring(0, dot);
    final fraction = dot < 0 ? '00' : plain.substring(dot + 1);
    final padded = fraction.length >= _scale
        ? fraction.substring(0, _scale)
        : fraction.padRight(_scale, '0');
    return '${_groupThousands(whole)},$padded';
  }

  static List<String> validate(Object? value) {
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
      Money.parse(value.toString());
      return const [];
    } on FormatException {
      return const ['money.invalid'];
    }
  }
}

/// Date rule for `dd/MM/yyyy` on screen and ISO-8601 on the wire.
abstract final class FombokDateRule {
  static String formatInput(String raw) {
    final digits = _digitsOnly(raw, limit: 8);
    if (digits.length <= 2) return digits;
    if (digits.length <= 4) return '${digits.substring(0, 2)}/${digits.substring(2)}';
    return '${digits.substring(0, 2)}/${digits.substring(2, 4)}/${digits.substring(4)}';
  }

  static String? parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      try {
        return FombokLocalDate.parse(text).toIso8601String();
      } on FormatException {
        return null;
      }
    }
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(text);
    if (match == null) return null;
    try {
      return FombokLocalDate.parse(
        '${match.group(3)}-${match.group(2)}-${match.group(1)}',
      ).toIso8601String();
    } on FormatException {
      return null;
    }
  }

  static String formatOutput(Object? value) {
    if (value == null) return '';
    if (value is FombokLocalDateTime) {
      return _display(value.date);
    }
    if (value is FombokLocalDate) {
      return _display(value);
    }
    final iso = parse(value.toString());
    if (iso == null) return value.toString();
    return _display(FombokLocalDate.parse(iso));
  }

  static String _display(FombokLocalDate date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  static List<String> validate(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return const [];
    }
    if (value is FombokLocalDate || value is FombokLocalDateTime) {
      return const [];
    }
    return parse(value.toString()) == null ? const ['date.invalid'] : const [];
  }
}

/// Plain text rule: no mask, everything accepted.
abstract final class FombokTextRule {
  static String formatInput(String raw) => raw;

  static String? parse(String raw) => raw.trim().isEmpty ? null : raw;

  static String formatOutput(Object? value) => value?.toString() ?? '';

  static List<String> validate(Object? value) => const [];
}
