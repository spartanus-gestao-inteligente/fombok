/// Type and mask binding annotations on the model (decisions 0033 and 0035).
///
/// One short annotation per type binds the attribute to a type, and the type
/// brings the mask, the formatting, the parsing and the check. The common case
/// has no parameter at all, because the rule comes from the type itself;
/// parameters exist only as an escape hatch (custom message, optional field).
/// The generator emits, per annotated field, a field descriptor that the
/// input widget consumes. The binding never authorises generation: that
/// stays with fombok.yaml (decision 0018).
library;

/// Binds the field to a CPF, the Brazilian individual document.
///
/// The Dart field type must be `String` or `String?`.
class FombokCpf {
  const FombokCpf({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a CNPJ, the Brazilian company registry number (it
/// accepts both the numeric and the alphanumeric format of 2026).
///
/// The Dart field type must be `String` or `String?`.
class FombokCnpj {
  const FombokCnpj({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a phone number with the format and the mask of a locale.
///
/// The Dart field type must be `String` or `String?`.
class FombokPhone {
  const FombokPhone({
    this.locale = 'pt-BR',
    this.message,
    this.optional = false,
  });

  /// Locale of the phone rule, `pt-BR` by default.
  final String locale;
  final String? message;
  final bool optional;
}

/// Binds the field to a monetary amount, read and written as a plain decimal
/// string without ever passing through a `double` (decision 0042).
///
/// The Dart field type must be `Money` or `Money?`.
class FombokMoney {
  const FombokMoney({
    this.currency = 'BRL',
    this.scale = 2,
    this.message,
    this.optional = false,
  });

  /// ISO 4217 currency code, the locale default of decision 0030.
  final String currency;

  /// Number of decimal digits of the currency.
  final int scale;
  final String? message;
  final bool optional;
}

/// Binds the field to a date or date time without timezone drift (decisions
/// 0042 and 0063).
///
/// The Dart field type must be `FombokLocalDate`, `FombokLocalDateTime` or
/// `String`. The wire value stays ISO-8601 (`yyyy-MM-dd`) regardless of the
/// locale; the pattern is only the screen mask and format.
class FombokDate {
  const FombokDate({
    this.pattern,
    this.locale = 'pt-BR',
    this.message,
    this.optional = false,
  });

  /// Explicit display pattern. When null, the pattern of [locale] is used:
  /// pt-BR `dd/MM/yyyy`, en `MM/dd/yyyy`, es and fr `dd/MM/yyyy`,
  /// ja `yyyy/MM/dd`, zh `yyyy-MM-dd`.
  final String? pattern;

  /// Locale of the display mask when [pattern] is not informed.
  final String locale;
  final String? message;
  final bool optional;
}

/// Binds the field to a text that must hold a valid email format (decision
/// 0032: format only, one global rule for every locale).
///
/// The Dart field type must be `String` or `String?`.
class FombokEmail {
  const FombokEmail({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a postal code of a locale, CEP in Brazil by default.
///
/// The Dart field type must be `String` or `String?`.
class FombokPostalCode {
  const FombokPostalCode({
    this.locale = 'pt-BR',
    this.message,
    this.optional = false,
  });

  final String locale;
  final String? message;
  final bool optional;
}

/// Binds the field to a United States Social Security Number (SSN).
///
/// The Dart field type must be `String` or `String?`.
class FombokSsn {
  const FombokSsn({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a United States Employer Identification Number (EIN).
///
/// The Dart field type must be `String` or `String?`.
class FombokEin {
  const FombokEin({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a Spanish National Identity Document (DNI).
///
/// The Dart field type must be `String` or `String?`.
class FombokDni {
  const FombokDni({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a Spanish Foreigner Identity Number (NIE).
///
/// The Dart field type must be `String` or `String?`.
class FombokNie {
  const FombokNie({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a French SIREN company identifier.
///
/// The Dart field type must be `String` or `String?`.
class FombokSiren {
  const FombokSiren({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a French SIRET establishment identifier.
///
/// The Dart field type must be `String` or `String?`.
class FombokSiret {
  const FombokSiret({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a Japanese corporate number (13 digits).
///
/// The Dart field type must be `String` or `String?`.
class FombokJpCorporateNumber {
  const FombokJpCorporateNumber({this.message, this.optional = false});

  final String? message;
  final bool optional;
}

/// Binds the field to a Chinese unified social credit code (18 characters).
///
/// The Dart field type must be `String` or `String?`.
class FombokCnUnifiedSocialCreditCode {
  const FombokCnUnifiedSocialCreditCode({this.message, this.optional = false});

  final String? message;
  final bool optional;
}
