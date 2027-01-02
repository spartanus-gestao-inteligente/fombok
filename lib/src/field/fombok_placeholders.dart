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
import 'package:fombok/src/locale/phone/fombok_phone_profile.dart';
import 'package:fombok/src/locale/phone/fombok_phone_type.dart';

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
  bool phoneDdi = false,
  bool phoneDdd = true,
  FombokPhoneType? phoneType,
}) {
  switch (type) {
    case 'cpf':
      return '000.000.000-00';
    case 'cnpj':
      return 'AA.AAA.AAA/AAAA-00';
    case 'phone':
      return _phonePlaceholder(locale, phoneDdi, phoneDdd, phoneType);
    case 'email':
      return 'fombok@email.com';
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

String _phonePlaceholder(
  String? locale,
  bool ddi,
  bool ddd,
  FombokPhoneType? type,
) =>
    fombokPhoneProfileFor(_localeOf(locale))
        .placeholder(ddi: ddi, ddd: ddd, type: type);

String _postalCodePlaceholder(String? locale) => switch (_localeOf(locale)) {
  FombokLocale.ptBr => '00000-000',
  FombokLocale.en => '00000',
  FombokLocale.es => '00000',
  FombokLocale.fr => '00000',
  FombokLocale.ja => '000-0000',
  FombokLocale.zh => '000000',
};

String _datePlaceholder(String? locale, String? datePattern) {
  return datePattern ?? _localeOf(locale).datePattern;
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
