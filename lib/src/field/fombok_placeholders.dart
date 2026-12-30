/// Default placeholders (hints) of the Fombok field types, derived from the
/// type mask and the locale (decision 0070).
///
/// The placeholder is the example text shown inside an empty field. It is
/// generated into the field descriptor and can be overridden in the
/// `FombokTextField` call. `FombokTextField` passes it as
/// `InputDecoration.hintText`; the widget has no label of its own (decision
/// 0070).
library;

import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/locale_defaults.dart';

/// Default placeholder of a field type for an optional locale and rule
/// parameters (decision 0070).
///
/// [type] is the name of a `FombokFieldType` member (`cpf`, `phone`,
/// `postalCode`, `date`, `money`, and so on). [locale] selects the regional
/// mask where the type depends on it, [datePattern] overrides the date mask
/// of the locale, and [currency] with [scale] shapes the money hint. Plain
/// `text` has no default placeholder and returns null.
String? fombokDefaultPlaceholder({
  required String type,
  String? locale,
  String? datePattern,
  String? currency,
  int? scale,
}) {
  switch (type) {
    case 'cpf':
      return '000.000.000-00';
    case 'cnpj':
      return '00.000.000/0000-00';
    case 'phone':
      return _phonePlaceholder(locale);
    case 'email':
      return 'voce@exemplo.com';
    case 'postalCode':
      return _postalCodePlaceholder(locale);
    case 'money':
      return _moneyPlaceholder(currency, scale);
    case 'date':
      return _datePlaceholder(locale, datePattern);
    case 'ssn':
      return '000-00-0000';
    case 'ein':
      return '00-0000000';
    case 'dni':
      return '00000000-A';
    case 'nie':
      return 'X0000000-A';
    case 'siren':
      return '000 000 000';
    case 'siret':
      return '000 000 000 00000';
    case 'jpCorporateNumber':
      return '0000000000000';
    case 'cnUnifiedSocialCreditCode':
      return '000000000000000000';
    case 'text':
    default:
      return null;
  }
}

FombokLocale _localeOf(String? tag) =>
    FombokLocale.tryParse(tag ?? 'pt-BR') ?? FombokLocale.ptBr;

String _phonePlaceholder(String? locale) => switch (_localeOf(locale)) {
  FombokLocale.ptBr => '(00) 00000-0000',
  FombokLocale.en => '(000) 000-0000',
  FombokLocale.es => '000 00 00 00',
  FombokLocale.fr => '00 00 00 00 00',
  FombokLocale.ja => '000-0000-0000',
  FombokLocale.zh => '000 0000 0000',
};

String _postalCodePlaceholder(String? locale) => switch (_localeOf(locale)) {
  FombokLocale.ptBr => '00000-000',
  FombokLocale.en => '00000-0000',
  FombokLocale.es => '00000',
  FombokLocale.fr => '00000',
  FombokLocale.ja => '000-0000',
  FombokLocale.zh => '000000',
};

String _datePlaceholder(String? locale, String? datePattern) {
  final pattern = datePattern ?? _localeOf(locale).datePattern;
  return pattern
      .replaceAll('yyyy', '0000')
      .replaceAll('MM', '00')
      .replaceAll('dd', '00');
}

String _moneyPlaceholder(String? currency, int? scale) {
  final code = (currency ?? 'BRL').trim().toUpperCase();
  FombokCurrencyInfo? info;
  for (final locale in FombokLocale.values) {
    if (locale.currency.code == code) {
      info = locale.currency;
      break;
    }
  }
  info ??= FombokLocale.ptBr.currency;
  final digits = scale ?? 2;
  if (digits <= 0) {
    return '0';
  }
  return '0${info.decimalSeparator}${'0' * digits}';
}
