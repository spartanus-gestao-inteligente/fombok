/// The generated field descriptor consumed by an input widget (decision 0035).
///
/// Dart has no reflection, so the link between the annotated model field and
/// the input is generated: the generator emits one [FombokFieldDescriptor] per
/// annotated field holding the type, the input formatter (as the user types),
/// the parser (text to wire value), the output formatter (wire value to text)
/// and the validator. The input widget receives the field and reads the
/// descriptor; the developer writes one annotation on the model and the input
/// already knows the mask.
library;

import 'package:fombok/src/date/fombok_calendar_arrow_style.dart';
import 'package:fombok/src/date/fombok_database_type.dart';
import 'package:fombok/src/date/fombok_dates.dart';
import 'package:fombok/src/field/fombok_field_rules.dart';
import 'package:fombok/src/field/fombok_model_values.dart';
import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/locale_defaults.dart';
import 'package:fombok/src/field/fombok_pattern_limits.dart';
import 'package:fombok/src/field/fombok_placeholders.dart';

/// The type a field is bound to (decision 0035).
enum FombokFieldType {
  /// Plain text with no mask.
  text,

  /// Brazilian individual document (CPF), mask `000.000.000-00`.
  cpf,

  /// Brazilian company registry number (CNPJ), numeric or alphanumeric.
  cnpj,

  /// Phone number with the mask and validation of a locale.
  phone,

  /// Email address, format only, one global rule (decision 0032).
  email,

  /// Postal code with the mask and validation of a locale, CEP by default.
  postalCode,

  /// Monetary amount as a plain decimal string, never a `double`.
  money,

  /// Date or date time with the display mask of a pattern or locale.
  date,

  /// United States Social Security Number (SSN).
  ssn,

  /// United States Employer Identification Number (EIN).
  ein,

  /// Spanish National Identity Document (DNI).
  dni,

  /// Spanish Foreigner Identity Number (NIE).
  nie,

  /// French SIREN company identifier.
  siren,

  /// French SIRET establishment identifier.
  siret,

  /// Japanese corporate number (13 digits).
  jpCorporateNumber,

  /// Chinese unified social credit code (18 characters).
  cnUnifiedSocialCreditCode,
}

/// Formats the text as the user types, keeping the mask of the type.
///
/// [raw] is the text after the edit; the return value is the masked text shown
/// in the field.
typedef FombokInputFormatter = String Function(String raw);

/// Converts the typed text to the canonical wire value, or null when the text
/// is not complete enough to parse.
///
/// [raw] is the masked text of the field; the return value is the wire string
/// or null while the input is incomplete.
typedef FombokParser = String? Function(String raw);

/// Converts a wire value, or the typed object, to the display text.
///
/// [value] is the wire string or the typed object; the return value is the
/// text shown in the field.
typedef FombokOutputFormatter = String Function(Object? value);

/// Returns the violation codes of the type rule. Empty means valid.
///
/// [value] is the parsed wire value or the typed object.
typedef FombokValidator = List<String> Function(Object? value);

/// One constraint attached to the field, from the Bean Validation family of
/// decision 0033. It says what the value must satisfy; the type says what the
/// value is.
enum FombokConstraintKind {
  /// The value must not be null or blank.
  notNull,

  /// The length must be between the bounds.
  size,

  /// The text must have a valid email format.
  email,

  /// The text must match a regular expression.
  pattern,
}

/// A compiled constraint carried by the descriptor.
///
/// The named constructors build one constraint of each kind of
/// [FombokConstraintKind]; the generator emits them from the constraint
/// annotations of the model.
class FombokConstraint {
  /// Creates a not-null constraint.
  ///
  /// [message] is the local message key and [messageBack] hands the message
  /// to the back end instead (decision 0068; cannot be combined with
  /// [message]).
  const FombokConstraint.notNull({this.message, this.messageBack = false})
    : kind = FombokConstraintKind.notNull,
      min = 0,
      max = null,
      regexp = null;

  /// Creates a length constraint with [min] and optional [max].
  ///
  /// A null [max] means no upper bound. [message] is the local message key
  /// and [messageBack] hands the message to the back end instead (decision
  /// 0068; cannot be combined with [message]).
  const FombokConstraint.size({
    this.min = 0,
    this.max,
    this.message,
    this.messageBack = false,
  }) : kind = FombokConstraintKind.size,
       regexp = null;

  /// Creates an email format constraint.
  ///
  /// [message] is the local message key and [messageBack] hands the message
  /// to the back end instead (decision 0068; cannot be combined with
  /// [message]).
  const FombokConstraint.email({this.message, this.messageBack = false})
    : kind = FombokConstraintKind.email,
      min = 0,
      max = null,
      regexp = null;

  /// Creates a pattern constraint for [regexp].
  ///
  /// [message] is the local message key and [messageBack] hands the message
  /// to the back end instead (decision 0068; cannot be combined with
  /// [message]).
  const FombokConstraint.pattern(
    this.regexp, {
    this.message,
    this.messageBack = false,
  }) : kind = FombokConstraintKind.pattern,
       min = 0,
       max = null;

  /// Which Bean Validation constraint this value represents.
  final FombokConstraintKind kind;

  /// Smallest accepted length for a size constraint; zero otherwise.
  final int min;

  /// Largest accepted length for a size constraint; null means no bound.
  final int? max;

  /// Regular expression of a pattern constraint; null for other kinds.
  final String? regexp;

  /// Optional custom message key of the constraint.
  final String? message;

  /// Whether the message of this constraint comes from the back end instead
  /// of [message] (decision 0068).
  final bool messageBack;

  /// The violation codes this constraint reports for [value].
  ///
  /// Returns an empty list when [value] satisfies the constraint; otherwise
  /// one code of the kind (`notNull`, `size`, `email` or `pattern`).
  List<String> check(Object? value) {
    switch (kind) {
      case FombokConstraintKind.notNull:
        if (value == null || (value is String && value.trim().isEmpty)) {
          return const ['notNull'];
        }
        return const [];
      case FombokConstraintKind.size:
        // Bean Validation treats a null value as valid for Size; only the
        // not null constraint rejects absence.
        if (value == null) {
          return const [];
        }
        final int length;
        if (value is String) {
          length = value.length;
        } else if (value is Iterable) {
          length = value.length;
        } else {
          length = value.toString().length;
        }
        if (length < min || (max != null && length > max!)) {
          return const ['size'];
        }
        return const [];
      case FombokConstraintKind.email:
        if (value is String && !FombokEmailRule.isValid(value)) {
          return const ['email'];
        }
        return const [];
      case FombokConstraintKind.pattern:
        final text = value?.toString() ?? '';
        if (text.length > fombokMaxPatternTextLength) {
          return const ['pattern'];
        }
        final compiled = _FombokPatternCache.of(regexp);
        if (compiled == null || !compiled.hasMatch(text)) {
          return const ['pattern'];
        }
        return const [];
    }
  }

  String get _wireName => switch (kind) {
    FombokConstraintKind.notNull => 'notNull()',
    FombokConstraintKind.size =>
      'size(min: $min${max == null ? '' : ', max: $max'})',
    FombokConstraintKind.email => 'email()',
    FombokConstraintKind.pattern =>
      'pattern(${regexp == null ? '' : "'${regexp!}'"})',
  };

  @override
  String toString() => 'FombokConstraint.$_wireName';
}

/// Compiles each pattern once and keeps a bounded cache of the compiled
/// expressions, so checking a value never compiles a regular expression and an
/// invalid pattern never throws at runtime.
abstract final class _FombokPatternCache {
  static const int _maxEntries = 256;

  static final Map<String, RegExp?> _compiled = <String, RegExp?>{};

  static RegExp? of(String? pattern) {
    if (pattern == null ||
        pattern.length > fombokMaxPatternLength ||
        fombokPatternHasNestedQuantifier(pattern)) {
      return null;
    }
    if (_compiled.containsKey(pattern)) {
      return _compiled[pattern];
    }
    if (_compiled.length >= _maxEntries) {
      _compiled.clear();
    }
    RegExp? compiled;
    try {
      compiled = RegExp(pattern);
    } on FormatException {
      compiled = null;
    }
    _compiled[pattern] = compiled;
    return compiled;
  }
}

/// Descriptor of one annotated model field (decision 0035).
///
/// The generator emits one const descriptor per annotated field and registers
/// it in [FombokFieldDescriptorRegistry]; `FombokTextField` resolves it by the
/// model class and field names. A hand-built descriptor is also accepted, and
/// [resolvedPlaceholder] derives the type default when [placeholder] is null.
///
/// ```dart
/// const FombokFieldDescriptor(
///   className: 'UserRequest',
///   fieldName: 'phone',
///   type: FombokFieldType.phone,
///   optional: false,
///   inputFormatter: FombokPhoneRule.formatInput,
///   parser: FombokPhoneRule.parse,
///   outputFormatter: FombokPhoneRule.formatOutput,
///   validator: FombokPhoneRule.validate,
///   locale: 'pt-BR',
/// );
/// ```
class FombokFieldDescriptor {
  /// Creates a descriptor for one field.
  ///
  /// [className] and [fieldName] form the registry key, [type] selects the
  /// mask and rules, [optional] tells whether an empty value is acceptable
  /// and the formatter, parser and validator callbacks carry the rules.
  /// [constraints] holds the compiled Bean Validation constraints, [message]
  /// the binding message key and [messageBack] and [messageBackAll] the
  /// back-end message opt-in of decision 0068. [currency], [scale],
  /// [datePattern] and [locale] parameterize the rules, and [placeholder] is
  /// the generated hint of decision 0070.
  const FombokFieldDescriptor({
    required this.className,
    required this.fieldName,
    required this.type,
    required this.optional,
    required this.inputFormatter,
    required this.parser,
    required this.outputFormatter,
    required this.validator,
    this.constraints = const [],
    this.message,
    this.currency,
    this.scale,
    this.datePattern,
    this.locale,
    this.graphicCalendar = false,
    this.calendarLocale,
    this.calendarBackgroundColor,
    this.calendarArrowColor,
    this.calendarFontColor,
    this.calendarFontFamily,
    this.calendarArrowStyle,
    this.databaseType,
    this.messageBack = false,
    this.messageBackAll = false,
    this.placeholder,
    this.localeField,
    this.currencyField,
    this.phoneDdi = false,
    this.phoneDdd = true,
    this.phoneType,
  });

  /// Name of the model class that declares the field.
  final String className;

  /// Name of the field in the model class.
  final String fieldName;

  /// The type the field is bound to, which decides the mask.
  final FombokFieldType type;

  /// Whether an absent value is acceptable.
  final bool optional;

  /// Mask applied as the user types.
  final FombokInputFormatter inputFormatter;

  /// Text to canonical wire value, null when not parseable yet.
  final FombokParser parser;

  /// Wire value to display text.
  final FombokOutputFormatter outputFormatter;

  /// Type rule validator, returning violation codes.
  final FombokValidator validator;

  /// Constraints declared with the Bean Validation annotations (0033).
  final List<FombokConstraint> constraints;

  /// Custom message key given on the annotation, when any.
  final String? message;

  /// Currency code of a money field.
  final String? currency;

  /// Scale of a money field.
  final int? scale;

  /// Display pattern of a date field.
  final String? datePattern;

  /// Locale of a phone or postal code field.
  final String? locale;

  /// Whether the date field opens the internal calendar dialog (decision
  /// 0085). False keeps the existing masked typing.
  final bool graphicCalendar;

  /// Explicit calendar display locale of a date field (decision 0085).
  final String? calendarLocale;

  /// Calendar background color as `0xAARRGGBB`, or null for the default
  /// palette.
  final int? calendarBackgroundColor;

  /// Calendar navigation arrow color as `0xAARRGGBB`, or null for the default
  /// palette.
  final int? calendarArrowColor;

  /// Calendar text color as `0xAARRGGBB`, or null for the default palette.
  final int? calendarFontColor;

  /// Font family name of every calendar text, or null for the default theme
  /// font (decision 0087).
  final String? calendarFontFamily;

  /// Calendar navigation arrow style (`double`, `chevronBold`, `triangle` or
  /// `circled`), or null for the default `double` (decision 0088).
  final String? calendarArrowStyle;

  /// Database type whose date range the calendar follows, or null for the
  /// Dart default.
  final String? databaseType;

  /// Whether a type or constraint annotation of this field declares
  /// `messageBack: true` (decision 0068).
  final bool messageBack;

  /// Whether the field carries `@MessageBack`, which captures every back-end
  /// validation message of the attribute (decision 0068).
  final bool messageBackAll;

  /// Placeholder of the field, when the generated code carries one (decision
  /// 0070). Null lets [resolvedPlaceholder] derive the default from the type.
  final String? placeholder;

  /// Name of another field of the same model that supplies the locale at
  /// runtime for phone, postal code and date fields (decision 0072).
  final String? localeField;

  /// Name of another field of the same model that supplies the ISO 4217
  /// currency code at runtime for a money field (decision 0072).
  final String? currencyField;

  /// Whether a phone field includes the country calling code (decision 0078).
  final bool phoneDdi;

  /// Whether a phone field includes the area code (decision 0078). True by
  /// default, preserving the parameterless behavior.
  final bool phoneDdd;

  /// Mobile or landline restriction of a phone field, or null for both
  /// (decision 0078).
  final FombokPhoneType? phoneType;

  /// Locale tag resolved from [localeField] when present, otherwise [locale]
  /// or `pt-BR`.
  String get resolvedLocaleTag {
    if (localeField != null) {
      final value = FombokModelValues.value(className, localeField!);
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return locale ?? 'pt-BR';
  }

  /// Calendar locale resolved from [calendarLocale] when present, otherwise
  /// from [resolvedLocaleTag] (decision 0085).
  String get resolvedCalendarLocale {
    final explicit = calendarLocale?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    return resolvedLocaleTag;
  }

  /// Arrow style resolved from [calendarArrowStyle], defaulting to
  /// [FombokCalendarArrowStyle.double] when absent (decision 0088).
  FombokCalendarArrowStyle get resolvedArrowStyle =>
      FombokCalendarArrowStyle.tryParse(calendarArrowStyle) ??
      FombokCalendarArrowStyle.defaultStyle;

  /// Date range of [databaseType], falling back to the Dart default when the
  /// type is absent (decision 0085).
  FombokDateRange get resolvedDateRange => fombokDateRangeFor(databaseType);

  /// Date display pattern resolved from [localeField] when present, otherwise
  /// [datePattern] or `dd/MM/yyyy`.
  String get resolvedDatePattern {
    if (localeField != null) {
      final locale = FombokLocale.tryParse(resolvedLocaleTag);
      if (locale != null) {
        return locale.datePattern;
      }
    }
    return datePattern ?? 'dd/MM/yyyy';
  }

  /// ISO 4217 currency code resolved from [currencyField] when present,
  /// otherwise [currency] or `BRL`.
  String get resolvedCurrency {
    if (currencyField != null) {
      final value = FombokModelValues.value(className, currencyField!);
      if (value != null && value.trim().isNotEmpty) {
        return value.trim().toUpperCase();
      }
    }
    return currency ?? 'BRL';
  }

  /// Money scale resolved from the currency metadata when [currencyField] is
  /// present, otherwise [scale] or 2.
  int get resolvedScale {
    if (currencyField != null) {
      return fombokCurrencyInfoFor(resolvedCurrency).minorUnits;
    }
    return scale ?? 2;
  }

  bool get _dynamicLocale => localeField != null;

  bool get _dynamicCurrency => currencyField != null;

  bool get _staticPhoneOptions =>
      type == FombokFieldType.phone &&
      (phoneDdi || !phoneDdd || phoneType != null);

  /// Whether the field shows back-end validation messages when they arrive.
  bool get capturesServerMessages => messageBack || messageBackAll;

  /// The placeholder to show in an empty field: [placeholder] when informed,
  /// otherwise the type and locale default of decision 0070.
  String? get resolvedPlaceholder =>
      placeholder ??
      fombokDefaultPlaceholder(
        type: type.name,
        locale: _dynamicLocale ? resolvedLocaleTag : locale,
        datePattern: _dynamicLocale ? resolvedDatePattern : datePattern,
        currency: _dynamicCurrency ? resolvedCurrency : currency,
        scale: _dynamicCurrency ? resolvedScale : scale,
        phoneDdi: phoneDdi,
        phoneDdd: phoneDdd,
        phoneType: phoneType,
      );

  /// Human readable English message for a violation code when the annotation
  /// has no local message, so a `messageBack` field never shows the raw code
  /// (decision 0072). The application can translate it.
  String defaultMessageFor(String violation) {
    if (violation == 'required' || violation == 'notNull') {
      return 'Required field';
    }
    if (violation == 'size') return 'Invalid length';
    if (violation == 'pattern') return 'Invalid format';
    if (violation.startsWith('email')) return 'Invalid email address';
    if (violation.startsWith('cpf')) return 'Invalid CPF';
    if (violation.startsWith('cnpj')) return 'Invalid CNPJ';
    if (violation.startsWith('phone')) return 'Invalid phone number';
    if (violation.startsWith('postalCode')) return 'Invalid postal code';
    if (violation.startsWith('money')) return 'Invalid amount';
    if (violation.startsWith('date')) return 'Invalid date';
    if (violation.startsWith('ssn')) return 'Invalid SSN';
    if (violation.startsWith('ein')) return 'Invalid EIN';
    if (violation.startsWith('dni')) return 'Invalid DNI';
    if (violation.startsWith('nie')) return 'Invalid NIE';
    if (violation.startsWith('siren')) return 'Invalid SIREN';
    if (violation.startsWith('siret')) return 'Invalid SIRET';
    if (violation.startsWith('jpCorporateNumber')) {
      return 'Invalid corporate number';
    }
    if (violation.startsWith('cnUnifiedSocialCreditCode')) {
      return 'Invalid unified social credit code';
    }
    return 'Invalid value';
  }

  /// Key of this field in the generated descriptor map: `ClassName.fieldName`.
  String get key => '$className.$fieldName';

  /// Runs the type rule and the constraints on [value].
  ///
  /// Empty list means the value is acceptable. A null or blank value on a
  /// non-optional field reports `required` unless a `notNull` constraint
  /// already reported it. The type rule codes come first and duplicates are
  /// dropped.
  List<String> validate(Object? value) {
    final missing = value == null || (value is String && value.trim().isEmpty);
    final violations = <String>[];
    if (missing) {
      // Only the not null constraint speaks about absence; Size and
      // Pattern accept a missing value, as Bean Validation does.
      for (final constraint in constraints) {
        if (constraint.kind == FombokConstraintKind.notNull) {
          violations.addAll(constraint.check(value));
        }
      }
      if (!optional && !violations.contains('notNull')) {
        violations.add('required');
      }
      return violations;
    }
    for (final constraint in constraints) {
      violations.addAll(constraint.check(value));
    }
    final typed = _dynamicLocale || _dynamicCurrency || _staticPhoneOptions
        ? _dynamicValidate(value)
        : validator(value);
    for (final code in typed) {
      if (!violations.contains(code)) {
        violations.add(code);
      }
    }
    if (type == FombokFieldType.date) {
      final date = _dateOfValue(value);
      if (date != null) {
        final range = resolvedDateRange;
        if (date.year < range.selectableMinYear ||
            date.year > range.selectableMaxYear) {
          if (!violations.contains('date.range')) {
            violations.add('date.range');
          }
        }
      }
    }
    return violations;
  }

  FombokLocalDate? _dateOfValue(Object? value) {
    if (value is FombokLocalDate) {
      return value;
    }
    if (value is FombokLocalDateTime) {
      return value.date;
    }
    final parsed = parse(value.toString());
    if (parsed == null) {
      return null;
    }
    try {
      return FombokLocalDate.parse(parsed);
    } on FormatException {
      return null;
    }
  }

  /// Whether [value] passes the type rule and the constraints.
  bool isValid(Object? value) => validate(value).isEmpty;

  List<String> _dynamicValidate(Object? value) => switch (type) {
    FombokFieldType.phone => FombokPhoneRule.validate(
      value,
      locale: resolvedLocaleTag,
      ddi: phoneDdi,
      ddd: phoneDdd,
      type: phoneType,
    ),
    FombokFieldType.postalCode => FombokPostalCodeRule.validate(
      value,
      locale: resolvedLocaleTag,
    ),
    FombokFieldType.date => FombokDateRule.validate(
      value,
      pattern: resolvedDatePattern,
    ),
    FombokFieldType.money => FombokMoneyRule.validate(
      value,
      currency: resolvedCurrency,
      scale: resolvedScale,
    ),
    _ => validator(value),
  };

  /// Formats [value] for display with the output formatter of the type.
  String format(Object? value) {
    if (_dynamicLocale || _dynamicCurrency || _staticPhoneOptions) {
      return switch (type) {
        FombokFieldType.phone => FombokPhoneRule.formatOutput(
          value,
          locale: resolvedLocaleTag,
          ddi: phoneDdi,
          ddd: phoneDdd,
          type: phoneType,
        ),
        FombokFieldType.postalCode => FombokPostalCodeRule.formatOutput(
          value,
          locale: resolvedLocaleTag,
        ),
        FombokFieldType.date => FombokDateRule.formatOutput(
          value,
          pattern: resolvedDatePattern,
        ),
        FombokFieldType.money => FombokMoneyRule.formatOutput(
          value,
          currency: resolvedCurrency,
          scale: resolvedScale,
        ),
        _ => outputFormatter(value),
      };
    }
    return outputFormatter(value);
  }

  /// Formats [raw] as the user types with the input formatter of the type.
  String formatInput(String raw) {
    if (_dynamicLocale || _dynamicCurrency || _staticPhoneOptions) {
      return switch (type) {
        FombokFieldType.phone => FombokPhoneRule.formatInput(
          raw,
          locale: resolvedLocaleTag,
          ddi: phoneDdi,
          ddd: phoneDdd,
          type: phoneType,
        ),
        FombokFieldType.postalCode => FombokPostalCodeRule.formatInput(
          raw,
          locale: resolvedLocaleTag,
        ),
        FombokFieldType.date => FombokDateRule.formatInput(
          raw,
          pattern: resolvedDatePattern,
        ),
        FombokFieldType.money => FombokMoneyRule.formatInput(
          raw,
          currency: resolvedCurrency,
          scale: resolvedScale,
        ),
        _ => inputFormatter(raw),
      };
    }
    return inputFormatter(raw);
  }

  /// Parses [raw] to the canonical wire value, or null when incomplete.
  String? parse(String raw) {
    if (_dynamicLocale || _dynamicCurrency || _staticPhoneOptions) {
      return switch (type) {
        FombokFieldType.phone => FombokPhoneRule.parse(
          raw,
          locale: resolvedLocaleTag,
          ddi: phoneDdi,
          ddd: phoneDdd,
          type: phoneType,
        ),
        FombokFieldType.postalCode => FombokPostalCodeRule.parse(
          raw,
          locale: resolvedLocaleTag,
        ),
        FombokFieldType.date => FombokDateRule.parse(
          raw,
          pattern: resolvedDatePattern,
        ),
        FombokFieldType.money => FombokMoneyRule.parse(
          raw,
          currency: resolvedCurrency,
          scale: resolvedScale,
        ),
        _ => parser(raw),
      };
    }
    return parser(raw);
  }

  /// Short readable form naming the registry key and the field type.
  @override
  String toString() => 'FombokFieldDescriptor($key, ${type.name})';
}
