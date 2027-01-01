/// Type and mask binding annotations on the model (decisions 0033, 0035 and
/// 0066).
///
/// One short annotation per type binds the attribute to a type, and the type
/// brings the mask, the formatting, the parsing and the check. The short names
/// live inside a class marked `@FombokModel` (decision 0066): the class
/// annotation declares the model managed by Fombok, so the field annotations
/// do not need a prefix. The common case has no parameter at all, because the
/// rule comes from the type itself; parameters exist only as an escape hatch
/// (custom message, optional field). The generator emits, per annotated
/// field, a field descriptor that the input widget consumes. The binding
/// never authorises generation: that stays with fombok.yaml (decision 0018).
///
/// Every binding annotation shares three optional parameters: `message` (the
/// local message key shown on violation), `optional` (the field accepts an
/// empty value) and `messageBack` (the violation shows the back-end message
/// instead of the local one, decision 0068; cannot be combined with
/// `message`).
///
/// ```dart
/// @FombokModel()
/// class CustomerForm {
///   @Cpf(message: 'CPF invalido')
///   final String cpf;
///
///   @Phone(locale: 'pt-BR')
///   final String phone;
///
///   @PostalCode(optional: true)
///   final String? postalCode;
///
///   @Money(currency: 'BRL', scale: 2)
///   final FombokMoney amount;
/// }
/// ```
library;

import 'package:fombok/src/locale/phone/fombok_phone_type.dart';

/// Binds the field to a CPF, the Brazilian individual document.
///
/// The Dart field type must be `String` or `String?`. The mask is
/// `000.000.000-00`, the wire value is the 11 digits with the modulo 11 check
/// digits validated.
class Cpf {
  /// Creates the CPF binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Cpf({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a CNPJ, the Brazilian company registry number (it
/// accepts both the numeric and the alphanumeric format of 2026).
///
/// The Dart field type must be `String` or `String?`. The mask is
/// `AA.AAA.AAA/AAAA-00`, the last two positions are numeric check digits.
class Cnpj {
  /// Creates the CNPJ binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Cnpj({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a phone number with the format and the mask of a locale.
///
/// The Dart field type must be `String` or `String?`. Validation and the as
/// you type mask come from the libphonenumber metadata vendored for the six
/// locales of decision 0030 (decision 0032).
class Phone {
  /// Creates the phone binding annotation.
  ///
  /// [locale] selects the numbering plan (`pt-BR` by default). [ddi] includes
  /// the country calling code prefix (`+55`, `+1` and so on; false by
  /// default). [ddd] includes the area code (the DDD in Brazil; true by
  /// default; false starts at the subscriber number). [type] restricts to
  /// mobile or landline (null accepts both, the current behavior). [message]
  /// is the local message key shown on violation, [optional] marks an empty
  /// value as acceptable and [messageBack] hands the message to the back end
  /// instead (decision 0068; cannot be combined with [message]). The DDI,
  /// DDD and type parameters follow decision 0078.
  const Phone({
    this.locale = 'pt-BR',
    this.localeField,
    this.ddi = false,
    this.ddd = true,
    this.type,
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// Locale of the phone rule, `pt-BR` by default.
  final String locale;

  /// Optional name of another field of the same model that holds the locale
  /// tag at runtime (for example `'locale'`, decision 0072). When informed it
  /// wins over [locale].
  final String? localeField;

  /// Whether the field includes the country calling code prefix (`+55`,
  /// `+1`), false by default (decision 0078).
  final bool ddi;

  /// Whether the field includes the area code (DDD in Brazil), true by
  /// default; false starts at the subscriber number (decision 0078).
  final bool ddd;

  /// Mobile or landline restriction; null accepts both types (decision 0078).
  final FombokPhoneType? type;

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a monetary amount, read and written as a plain decimal
/// string without ever passing through a `double` (decision 0042).
///
/// The Dart field type must be `FombokMoney` or `FombokMoney?`. The wire
/// value is plain decimal notation such as `"1234.56"`; a `double` is never
/// accepted.
class Money {
  /// Creates the money binding annotation.
  ///
  /// [currency] is the ISO 4217 code (`BRL` by default), [scale] is the
  /// number of decimal digits (2 by default), [message] is the local message
  /// key shown on violation, [optional] marks an empty value as acceptable
  /// and [messageBack] hands the message to the back end instead (decision
  /// 0068; cannot be combined with [message]).
  const Money({
    this.currency = 'BRL',
    this.currencyField,
    this.scale = 2,
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// ISO 4217 currency code, the locale default of decision 0030.
  final String currency;

  /// Optional name of another field of the same model that holds the ISO 4217
  /// currency code at runtime (for example `'currency'`, decision 0072). When
  /// informed it wins over [currency] and the scale follows the currency
  /// metadata (JPY 0, the others 2).
  final String? currencyField;

  /// Number of decimal digits of the currency.
  final int scale;

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a date or date time without timezone drift (decisions
/// 0042, 0063 and 0085).
///
/// The Dart field type must be `FombokLocalDate`, `FombokLocalDateTime` or
/// `String`. The wire value stays ISO-8601
/// (`yyyy-MM-dd`) regardless of the locale; the pattern is only the screen
/// mask and format.
///
/// When [graphicCalendar] is true the field opens an internal calendar
/// dialog instead of accepting typed digits. The calendar uses
/// [calendarLocale] (or the field locale when omitted), the optional
/// [calendarBackgroundColor], [calendarArrowColor] and [calendarFontColor]
/// (ARGB ints, 0xAARRGGBB), the optional [calendarFontFamily] (font family
/// only; sizes stay as they are), the optional [calendarMarkStyle] and the
/// date limits of [databaseType]. Selecting a day writes the ISO
/// `yyyy-MM-dd` wire value; an optional field can be cleared.
class Date {
  /// Creates the date binding annotation.
  ///
  /// [pattern] overrides the display mask of [locale], which is `pt-BR` by
  /// default. [message] is the local message key shown on violation,
  /// [optional] marks an empty value as acceptable and [messageBack] hands
  /// the message to the back end instead (decision 0068; cannot be combined
  /// with [message]). [graphicCalendar] switches the field to the calendar
  /// dialog; [calendarLocale] selects the calendar display locale
  /// (`pt-BR`, `en`, `es`, `fr`, `ja`, `zh`, `zh-chinese` or its alias
  /// `zh-lunar`). [calendarFontFamily] is the font family name applied to
  /// every calendar text (header, weekday names, days, months, years, lunar
  /// label and Clear); null keeps the default theme font, and missing glyphs
  /// use the platform font fallback. [calendarMarkStyle] selects the visual
  /// language of the navigation arrows and of the selected day, month and
  /// year: `ring` (the default when omitted), `double`, `bold` or `sharp`.
  /// The three color parameters are `int`
  /// ARGB values (`0xAARRGGBB`), keeping this annotation in the pure Dart
  /// core. [databaseType] selects the database whose date limits the
  /// calendar follows: `dart`, `postgres`, `mysql`, `mariadb`, `sqlserver` or
  /// `oracle` (decision 0085).
  const Date({
    this.pattern,
    this.locale = 'pt-BR',
    this.localeField,
    this.graphicCalendar = false,
    this.calendarLocale,
    this.calendarBackgroundColor,
    this.calendarArrowColor,
    this.calendarFontColor,
    this.calendarFontFamily,
    this.calendarMarkStyle,
    this.databaseType,
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// Explicit display pattern. When null, the pattern of [locale] is used:
  /// pt-BR `dd/MM/yyyy`, en `MM/dd/yyyy`, es and fr `dd/MM/yyyy`,
  /// ja `yyyy/MM/dd`, zh `yyyy-MM-dd`.
  final String? pattern;

  /// Locale of the display mask when [pattern] is not informed.
  final String locale;

  /// Optional name of another field of the same model that holds the locale
  /// tag at runtime (for example `'locale'`, decision 0072). When informed it
  /// wins over [locale] and the display pattern follows the resolved locale;
  /// it cannot be combined with an explicit [pattern].
  final String? localeField;

  /// Whether the field shows an internal calendar dialog instead of the
  /// masked typing (decision 0085). The calendar dialog belongs to the field
  /// behavior; no new public widget is exposed.
  final bool graphicCalendar;

  /// Calendar display locale (`pt-BR`, `en`, `es`, `fr`, `ja`, `zh`,
  /// `zh-chinese` or `zh-lunar`). When null the calendar follows [locale] or
  /// [localeField].
  final String? calendarLocale;

  /// Calendar background color as `0xAARRGGBB`, or null for the Fombok
  /// default palette.
  final int? calendarBackgroundColor;

  /// Calendar navigation arrow color as `0xAARRGGBB`, or null for the Fombok
  /// default palette.
  final int? calendarArrowColor;

  /// Calendar text color as `0xAARRGGBB`, or null for the Fombok default
  /// palette.
  final int? calendarFontColor;

  /// Optional font family name of every calendar text (the typeface only;
  /// sizes are unchanged). Null keeps the default theme font, and glyphs the
  /// family does not cover fall back to the platform fonts (decision 0087).
  final String? calendarFontFamily;

  /// Visual language of the calendar navigation arrows and selected marks:
  /// `ring` (the default when omitted), `double`, `bold` or `sharp`. Each
  /// value matches the arrow drawing and the outline of the selected day,
  /// month and year; color, tooltip, focus and actions stay the same
  /// (decision 0089, replacing decision 0088).
  final String? calendarMarkStyle;

  /// Database whose date limits the calendar follows: `dart`, `postgres`,
  /// `mysql`, `mariadb`, `sqlserver` or `oracle`. Null means the Dart
  /// default.
  final String? databaseType;

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a text that must hold a valid email format (decision
/// 0032: format only, one global rule for every locale).
///
/// The Dart field type must be `String` or `String?`. The rule is
/// `FombokEmailValidator`: format only, with no existence check and no paid
/// verification.
class Email {
  /// Creates the email binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Email({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a postal code of a locale, CEP in Brazil by default.
///
/// The Dart field type must be `String` or `String?`. The rule is
/// `FombokPostalCodeValue` for the locale of decision 0030.
class PostalCode {
  /// Creates the postal code binding annotation.
  ///
  /// [locale] selects the postal rule (`pt-BR` by default), [message] is the
  /// local message key shown on violation, [optional] marks an empty value as
  /// acceptable and [messageBack] hands the message to the back end instead
  /// (decision 0068; cannot be combined with [message]).
  const PostalCode({
    this.locale = 'pt-BR',
    this.localeField,
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// Locale of the postal code rule, `pt-BR` by default.
  final String locale;

  /// Optional name of another field of the same model that holds the locale
  /// tag at runtime (for example `'locale'`, decision 0072). When informed it
  /// wins over [locale].
  final String? localeField;

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a United States Social Security Number (SSN).
///
/// The Dart field type must be `String` or `String?`. The check is structural
/// only, as the number has no check digit (`FombokSsn`).
class Ssn {
  /// Creates the SSN binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Ssn({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a United States Employer Identification Number (EIN).
///
/// The Dart field type must be `String` or `String?`. The format is
/// `00-0000000` and the prefix is checked against the IRS list ([FombokEin]).
class Ein {
  /// Creates the EIN binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Ein({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a Spanish National Identity Document (DNI).
///
/// The Dart field type must be `String` or `String?`. The format is
/// `00000000-L` and the control letter is checked (`FombokDni`).
class Dni {
  /// Creates the DNI binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Dni({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a Spanish Foreigner Identity Number (NIE).
///
/// The Dart field type must be `String` or `String?`. The format is
/// `X0000000-L` and the control letter is checked (`FombokNie`).
class Nie {
  /// Creates the NIE binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Nie({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a French SIREN company identifier.
///
/// The Dart field type must be `String` or `String?`. The format is
/// `000 000 000` with the Luhn check digit (`FombokSiren`).
class Siren {
  /// Creates the SIREN binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Siren({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a French SIRET establishment identifier.
///
/// The Dart field type must be `String` or `String?`. The format is
/// `000 000 000 00000` with the Luhn check digit (`FombokSiret`).
class Siret {
  /// Creates the SIRET binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const Siret({this.message, this.optional = false, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a Japanese corporate number (13 digits).
///
/// The Dart field type must be `String` or `String?`. The check digit is
/// validated by `FombokJpCorporateNumber`.
class JpCorporateNumber {
  /// Creates the Japanese corporate number binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const JpCorporateNumber({
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}

/// Binds the field to a Chinese unified social credit code (18 characters).
///
/// The Dart field type must be `String` or `String?`. The check character is
/// validated by `FombokCnUnifiedSocialCreditCode`.
class CnUnifiedSocialCreditCode {
  /// Creates the Chinese unified social credit code binding annotation.
  ///
  /// [message] is the local message key shown on violation, [optional] marks
  /// an empty value as acceptable and [messageBack] hands the message to the
  /// back end instead (decision 0068; cannot be combined with [message]).
  const CnUnifiedSocialCreditCode({
    this.message,
    this.optional = false,
    this.messageBack = false,
  });

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the field shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;

  /// Whether an empty value is accepted for this field.
  final bool optional;
}
