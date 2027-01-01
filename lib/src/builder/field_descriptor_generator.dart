/// Generates the field descriptors of decision 0035.
///
/// For every annotated field of a public class in a listed file the generator
/// emits a small [FombokFieldDescriptor] holding the type, the input
/// formatter, the parser, the output formatter and the validator, plus a map
/// keyed `ClassName.fieldName`. The input widget consumes the descriptor, so
/// the developer writes one annotation on the model and the mask follows.
///
/// A type incompatible with the annotation (an `int` with `@Cpf`, for
/// example) stops generation with a readable English message. An annotated
/// field must live in a class carrying `@FombokModel` (decision 0066);
/// otherwise the generation stops with a readable message.
library;

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:fombok/src/annotations/fombok_constraints.dart' as constraints;
import 'package:fombok/src/annotations/fombok_message_back.dart';
import 'package:fombok/src/annotations/fombok_field_types.dart' as field_types;
import 'package:fombok/src/annotations/fombok_model.dart';
import 'package:fombok/src/date/fombok_calendar_arrow_style.dart';
import 'package:fombok/src/date/fombok_database_type.dart';
import 'package:fombok/src/field/fombok_pattern_limits.dart';
import 'package:fombok/src/field/fombok_placeholders.dart';
import 'package:fombok/src/locale/fombok_locale.dart';
import 'package:fombok/src/locale/locale_defaults.dart';
import 'package:fombok/src/locale/phone/fombok_phone_type.dart';
import 'package:source_gen/source_gen.dart';

import 'fombok_generation_exception.dart';

/// Dart field types each annotation accepts. A nullability marker is ignored.
const Map<String, List<String>> fombokAnnotationFieldTypes = {
  'Cpf': ['String'],
  'Cnpj': ['String'],
  'Phone': ['String'],
  'Email': ['String'],
  'PostalCode': ['String'],
  'Money': ['FombokMoney'],
  'Date': ['FombokLocalDate', 'FombokLocalDateTime', 'String'],
  'Ssn': ['String'],
  'Ein': ['String'],
  'Dni': ['String'],
  'Nie': ['String'],
  'Siren': ['String'],
  'Siret': ['String'],
  'JpCorporateNumber': ['String'],
  'CnUnifiedSocialCreditCode': ['String'],
  'NotNull': ['dynamic'],
  'Size': ['String', 'Iterable'],
  'Pattern': ['String'],
};

/// Returns null when [fieldType] is compatible with [annotation], otherwise a
/// readable English message naming the file, the class and the field.
String? fombokFieldTypeMismatch({
  required String annotation,
  required String fieldType,
  required String sourcePath,
  required String className,
  required String fieldName,
}) {
  final allowed = fombokAnnotationFieldTypes[annotation];
  if (allowed == null) {
    return null;
  }
  final normalised = fieldType.replaceAll('?', '').trim();
  if (allowed.contains('dynamic')) {
    return null;
  }
  for (final candidate in allowed) {
    if (candidate == 'Iterable') {
      if (normalised == 'List' ||
          normalised.startsWith('List<') ||
          normalised == 'Set' ||
          normalised.startsWith('Set<') ||
          normalised == 'Iterable' ||
          normalised.startsWith('Iterable<')) {
        return null;
      }
      continue;
    }
    if (normalised == candidate) {
      return null;
    }
  }
  final expected = allowed.length == 1
      ? allowed.single
      : '${allowed.sublist(0, allowed.length - 1).join(', ')} or ${allowed.last}';
  return '$sourcePath: field "$className.$fieldName" carries @$annotation, '
      'which binds it to $expected, but its Dart type is $fieldType. Change '
      'the field type or remove the annotation (decision 0035).';
}

/// The generated descriptor code of the annotated fields of one library.
class FombokFieldDescriptorOutput {
  const FombokFieldDescriptorOutput({
    required this.code,
    required this.hasDescriptors,
  });

  /// Source text, empty when no field carries an annotation.
  final String code;

  /// Whether at least one descriptor was emitted.
  final bool hasDescriptors;
}

/// Emits the descriptors of [library].
class FombokFieldDescriptorGenerator {
  FombokFieldDescriptorGenerator();

  static const _bindings = <String, TypeChecker>{
    'Cpf': TypeChecker.typeNamed(field_types.Cpf),
    'Cnpj': TypeChecker.typeNamed(field_types.Cnpj),
    'Phone': TypeChecker.typeNamed(field_types.Phone),
    'Email': TypeChecker.typeNamed(field_types.Email),
    'PostalCode': TypeChecker.typeNamed(field_types.PostalCode),
    'Money': TypeChecker.typeNamed(field_types.Money),
    'Date': TypeChecker.typeNamed(field_types.Date),
    'Ssn': TypeChecker.typeNamed(field_types.Ssn),
    'Ein': TypeChecker.typeNamed(field_types.Ein),
    'Dni': TypeChecker.typeNamed(field_types.Dni),
    'Nie': TypeChecker.typeNamed(field_types.Nie),
    'Siren': TypeChecker.typeNamed(field_types.Siren),
    'Siret': TypeChecker.typeNamed(field_types.Siret),
    'JpCorporateNumber': TypeChecker.typeNamed(field_types.JpCorporateNumber),
    'CnUnifiedSocialCreditCode': TypeChecker.typeNamed(
      field_types.CnUnifiedSocialCreditCode,
    ),
  };

  static final TypeChecker _fombokModel = TypeChecker.typeNamed(FombokModel);
  static final TypeChecker _messageBackAnnotation = TypeChecker.typeNamed(
    MessageBack,
  );
  static final TypeChecker _notNull = TypeChecker.typeNamed(
    constraints.NotNull,
  );
  static final TypeChecker _size = TypeChecker.typeNamed(constraints.Size);
  static final TypeChecker _pattern = TypeChecker.typeNamed(
    constraints.Pattern,
  );

  final StringBuffer _topLevelHelpers = StringBuffer();

  FombokFieldDescriptorOutput generate(
    LibraryElement library, {
    required String sourcePath,
    required String lowerPrefix,
  }) {
    _topLevelHelpers.clear();
    final descriptors = <String>[];
    final mapEntries = <String>[];
    for (final element in library.classes) {
      final className = element.name ?? '';
      if (className.startsWith('_')) {
        continue;
      }
      final hasFombokModel = _fombokModel.hasAnnotationOf(element);
      for (final field in element.fields) {
        final fieldName = field.name ?? '';
        if (field.isPrivate || field.isStatic || fieldName.isEmpty) {
          continue;
        }
        final descriptor = _descriptorFor(
          field,
          className: className,
          fieldName: fieldName,
          sourcePath: sourcePath,
          lowerPrefix: lowerPrefix,
        );
        if (descriptor == null) {
          continue;
        }
        if (!hasFombokModel) {
          throw FombokGenerationException(
            '$sourcePath: class $className has the annotated field '
            '"$fieldName", but the class does not carry @FombokModel. Add '
            '@FombokModel to $className so the short field annotations belong '
            'to a Fombok managed model (decision 0066).',
          );
        }
        descriptors.add(descriptor);
        mapEntries.add(
          "  '${_dartString('$className.$fieldName')}': ${_descriptorName(lowerPrefix, className, fieldName)},",
        );
      }
    }
    final mapName = '${lowerPrefix}FombokFieldDescriptors';
    if (descriptors.isEmpty) {
      return FombokFieldDescriptorOutput(
        code:
            'const Map<String, FombokFieldDescriptor> $mapName =\n'
            '    <String, FombokFieldDescriptor>{};\n',
        hasDescriptors: false,
      );
    }
    final buffer = StringBuffer()
      ..write('/// Field descriptors of the annotated fields of this library\n')
      ..write('/// (decision 0035). The input widget reads them by field.\n');
    if (_topLevelHelpers.isNotEmpty) {
      buffer
        ..write(_topLevelHelpers.toString())
        ..write('\n');
    }
    for (final descriptor in descriptors) {
      buffer
        ..write(descriptor)
        ..write('\n');
    }
    buffer
      ..write('/// Descriptors by `ClassName.fieldName`.\n')
      ..write('const Map<String, FombokFieldDescriptor> $mapName =\n')
      ..write('    <String, FombokFieldDescriptor>{\n')
      ..write(mapEntries.join('\n'))
      ..write('\n};\n');
    return FombokFieldDescriptorOutput(
      code: buffer.toString(),
      hasDescriptors: true,
    );
  }

  String _descriptorName(
    String lowerPrefix,
    String className,
    String fieldName,
  ) => '$lowerPrefix$className${_upperFirst(fieldName)}Descriptor';

  String? _descriptorFor(
    FieldElement field, {
    required String className,
    required String fieldName,
    required String sourcePath,
    required String lowerPrefix,
  }) {
    final typeText = field.type.getDisplayString();
    String? bindingName;
    DartObject? binding;
    for (final entry in _bindings.entries) {
      final annotation = entry.value.firstAnnotationOf(field);
      if (annotation != null) {
        if (bindingName != null) {
          throw FombokGenerationException(
            '$sourcePath: field "$className.$fieldName" carries both @$bindingName '
            'and @${entry.key}. Keep one type binding per field (decision 0035).',
          );
        }
        bindingName = entry.key;
        binding = annotation;
      }
    }

    final hasMessageBackAnnotation = _messageBackAnnotation.hasAnnotationOf(
      field,
    );
    final constraintResult = _constraintsOf(
      field,
      className: className,
      fieldName: fieldName,
      sourcePath: sourcePath,
    );
    final constraintList = constraintResult.code;

    if (bindingName == null &&
        constraintList.isEmpty &&
        !hasMessageBackAnnotation) {
      return null;
    }

    final checked = bindingName == null ? <String>[] : <String>[bindingName];
    for (final name in checked) {
      final mismatch = fombokFieldTypeMismatch(
        annotation: name,
        fieldType: typeText,
        sourcePath: sourcePath,
        className: className,
        fieldName: fieldName,
      );
      if (mismatch != null) {
        throw FombokGenerationException(mismatch);
      }
    }
    for (final entry in <String, TypeChecker>{
      'NotNull': _notNull,
      'Size': _size,
      'Pattern': _pattern,
    }.entries) {
      if (entry.value.hasAnnotationOf(field)) {
        final mismatch = fombokFieldTypeMismatch(
          annotation: entry.key,
          fieldType: typeText,
          sourcePath: sourcePath,
          className: className,
          fieldName: fieldName,
        );
        if (mismatch != null) {
          throw FombokGenerationException(mismatch);
        }
      }
    }

    final kind = _kindOf(bindingName);
    final rule = _ruleClassOf(kind);
    final optional = binding == null
        ? constraintList.isEmpty && hasMessageBackAnnotation
        : (binding.getField('optional')?.toBoolValue() ?? false);
    final bindingMessageBack =
        binding?.getField('messageBack')?.toBoolValue() ?? false;
    final message = _checkedMessage(
      annotation: binding,
      annotationName: bindingName,
      className: className,
      fieldName: fieldName,
      sourcePath: sourcePath,
      messageBack: bindingMessageBack,
    );
    final messageBack = bindingMessageBack || constraintResult.hasMessageBack;

    final rawLocaleField = binding?.getField('localeField')?.toStringValue();
    final localeField = rawLocaleField?.trim();
    if (localeField != null && localeField.isEmpty) {
      throw FombokGenerationException(
        '$sourcePath: @$bindingName on $className.$fieldName has an empty '
        'localeField. Name another field of $className (decision 0072).',
      );
    }
    if (localeField != null && !_validateFieldReference(field, localeField)) {
      throw FombokGenerationException(
        '$sourcePath: @$bindingName on $className.$fieldName references '
        'localeField "$localeField", but $className has no public field '
        'with that name (decision 0072).',
      );
    }
    final rawCurrencyField = binding
        ?.getField('currencyField')
        ?.toStringValue();
    final currencyField = rawCurrencyField?.trim();
    if (currencyField != null && currencyField.isEmpty) {
      throw FombokGenerationException(
        '$sourcePath: @Money on $className.$fieldName has an empty '
        'currencyField. Name another field of $className (decision 0072).',
      );
    }
    if (currencyField != null &&
        !_validateFieldReference(field, currencyField)) {
      throw FombokGenerationException(
        '$sourcePath: @Money on $className.$fieldName references '
        'currencyField "$currencyField", but $className has no public field '
        'with that name (decision 0072).',
      );
    }
    final localeText = kind == 'phone' || kind == 'postalCode' || kind == 'date'
        ? (binding?.getField('locale')?.toStringValue() ?? 'pt-BR')
        : null;
    final dateLocale = localeText == null
        ? null
        : FombokLocale.tryParse(localeText);
    if (localeText != null && dateLocale == null) {
      throw FombokGenerationException(
        '$sourcePath: @$bindingName on $className.$fieldName names the locale '
        '"$localeText", which is not one of the six locales pt-BR, en, es, '
        'fr, ja and zh (decision 0030).',
      );
    }
    final currency = kind == 'money'
        ? (binding?.getField('currency')?.toStringValue() ?? 'BRL')
        : null;
    final scale = kind == 'money'
        ? (binding?.getField('scale')?.toIntValue() ?? 2)
        : null;
    if (scale != null && scale < 0) {
      throw FombokGenerationException(
        '$sourcePath: @Money on $className.$fieldName has scale $scale. '
        'The scale cannot be negative.',
      );
    }
    if (currency != null && currency.trim().isEmpty) {
      throw FombokGenerationException(
        '$sourcePath: @Money on $className.$fieldName has an empty '
        'currency code.',
      );
    }
    final explicitDatePattern = kind == 'date'
        ? binding?.getField('pattern')?.toStringValue()
        : null;
    if (kind == 'date' && localeField != null && explicitDatePattern != null) {
      throw FombokGenerationException(
        '$sourcePath: @Date on $className.$fieldName cannot combine pattern '
        'with localeField. Keep the locale-driven pattern or remove '
        'localeField (decision 0072).',
      );
    }
    final datePattern = kind == 'date'
        ? (explicitDatePattern ?? dateLocale!.datePattern)
        : null;
    if (datePattern != null &&
        (!datePattern.contains('yyyy') ||
            !datePattern.contains('MM') ||
            !datePattern.contains('dd'))) {
      throw FombokGenerationException(
        '$sourcePath: @Date on $className.$fieldName has the pattern '
        '"$datePattern". Use a pattern with yyyy, MM and dd, for example '
        'dd/MM/yyyy.',
      );
    }
    final graphicCalendar = kind == 'date'
        ? (binding?.getField('graphicCalendar')?.toBoolValue() ?? false)
        : false;
    if (kind == 'date' &&
        graphicCalendar &&
        field.type.getDisplayString().replaceAll('?', '').trim() ==
            'FombokLocalDateTime') {
      throw FombokGenerationException(
        '$sourcePath: @Date on $className.$fieldName uses graphicCalendar: '
        'true with FombokLocalDateTime. The graphic calendar selects a date '
        'only; use FombokLocalDate, String or keep graphicCalendar false '
        '(decision 0085).',
      );
    }
    String? calendarLocale;
    if (kind == 'date') {
      final rawCalendarLocale = binding
          ?.getField('calendarLocale')
          ?.toStringValue();
      if (rawCalendarLocale != null) {
        calendarLocale = _normaliseCalendarLocale(rawCalendarLocale);
        if (calendarLocale == null) {
          throw FombokGenerationException(
            '$sourcePath: @Date on $className.$fieldName has calendarLocale '
            '"$rawCalendarLocale", which is not one of pt-BR, en, es, fr, ja, '
            'zh, zh-chinese or zh-lunar (decision 0085).',
          );
        }
      }
    }
    int? calendarBackgroundColor;
    int? calendarArrowColor;
    int? calendarFontColor;
    String? calendarFontFamily;
    String? calendarArrowStyle;
    String? databaseType;
    if (kind == 'date') {
      final rawCalendarArrowStyle = binding
          ?.getField('calendarArrowStyle')
          ?.toStringValue();
      if (rawCalendarArrowStyle != null) {
        final parsedStyle = FombokCalendarArrowStyle.tryParse(
          rawCalendarArrowStyle,
        );
        if (parsedStyle == null) {
          throw FombokGenerationException(
            '$sourcePath: @Date on $className.$fieldName has '
            'calendarArrowStyle "$rawCalendarArrowStyle". Use double '
            '(default), chevronBold, triangle or circled (decision 0088).',
          );
        }
        calendarArrowStyle = parsedStyle.wireName;
      }
      final rawCalendarFontFamily = binding
          ?.getField('calendarFontFamily')
          ?.toStringValue();
      if (rawCalendarFontFamily != null) {
        final trimmed = rawCalendarFontFamily.trim();
        if (trimmed.isEmpty) {
          throw FombokGenerationException(
            '$sourcePath: @Date on $className.$fieldName has an empty '
            'calendarFontFamily. Use a font family name such as '
            "'DejaVu Serif' or omit the parameter (decision 0087).",
          );
        }
        calendarFontFamily = trimmed;
      }
      final colors = <String, int?>{
        'calendarBackgroundColor': binding
            ?.getField('calendarBackgroundColor')
            ?.toIntValue(),
        'calendarArrowColor': binding
            ?.getField('calendarArrowColor')
            ?.toIntValue(),
        'calendarFontColor': binding
            ?.getField('calendarFontColor')
            ?.toIntValue(),
      };
      for (final entry in colors.entries) {
        final value = entry.value;
        if (value != null && (value < 0 || value > 0xFFFFFFFF)) {
          throw FombokGenerationException(
            '$sourcePath: @Date on $className.$fieldName has '
            '${entry.key} $value outside the ARGB range 0x00000000 to '
            '0xFFFFFFFF (decision 0085).',
          );
        }
      }
      calendarBackgroundColor = colors['calendarBackgroundColor'];
      calendarArrowColor = colors['calendarArrowColor'];
      calendarFontColor = colors['calendarFontColor'];
      final rawDatabaseType = binding
          ?.getField('databaseType')
          ?.toStringValue();
      if (rawDatabaseType != null) {
        final trimmed = rawDatabaseType.trim();
        final parsedType = trimmed.isEmpty
            ? null
            : FombokDatabaseType.tryParse(trimmed);
        if (parsedType == null) {
          throw FombokGenerationException(
            '$sourcePath: @Date on $className.$fieldName has databaseType '
            '"$rawDatabaseType". Use dart, postgres, mysql, mariadb, '
            'sqlserver or oracle (decision 0085).',
          );
        }
        databaseType = parsedType.wireName;
      }
    }

    final phoneDdi = kind == 'phone'
        ? (binding?.getField('ddi')?.toBoolValue() ?? false)
        : false;
    final phoneDdd = kind == 'phone'
        ? (binding?.getField('ddd')?.toBoolValue() ?? true)
        : true;
    String? phoneTypeName;
    if (kind == 'phone') {
      final typeValue = binding?.getField('type');
      if (typeValue != null && !typeValue.isNull) {
        final name = _enumMemberName(typeValue);
        if (name != 'mobile' && name != 'landline') {
          throw FombokGenerationException(
            '$sourcePath: @Phone on $className.$fieldName has an unknown '
            'type "$name". Use FombokPhoneType.mobile or '
            'FombokPhoneType.landline (decision 0078).',
          );
        }
        phoneTypeName = name;
      }
    }

    final localeArg = kind == 'phone' || kind == 'postalCode'
        ? localeText
        : null;
    final nonDefaultLocale = localeArg != null && localeArg != 'pt-BR';
    final nonDefaultMoney =
        currency != null && (currency != 'BRL' || scale != 2);
    final nonDefaultDate = datePattern != null && datePattern != 'dd/MM/yyyy';
    final nonDefaultPhone =
        kind == 'phone' && (phoneDdi || !phoneDdd || phoneTypeName != null);
    final descriptorName = _descriptorName(lowerPrefix, className, fieldName);

    String formatterRef;
    String parserRef;
    String outputRef;
    String validatorRef;
    if (nonDefaultLocale ||
        nonDefaultMoney ||
        nonDefaultDate ||
        nonDefaultPhone) {
      final inputName = _topLevelName(
        lowerPrefix,
        className,
        fieldName,
        'Input',
      );
      final parseName = _topLevelName(
        lowerPrefix,
        className,
        fieldName,
        'Parse',
      );
      final outputName = _topLevelName(
        lowerPrefix,
        className,
        fieldName,
        'Output',
      );
      final validateName = _topLevelName(
        lowerPrefix,
        className,
        fieldName,
        'Validate',
      );
      final args = <String>[
        if (nonDefaultLocale) "locale: '${_dartString(localeArg)}'",
        if (nonDefaultMoney) ...<String>[
          "currency: '${_dartString(currency)}'",
          'scale: $scale',
        ],
        if (nonDefaultDate) "pattern: '${_dartString(datePattern)}'",
        if (kind == 'phone') ...<String>[
          if (phoneDdi) 'ddi: true',
          if (!phoneDdd) 'ddd: false',
          if (phoneTypeName != null) 'type: FombokPhoneType.$phoneTypeName',
        ],
      ].join(', ');
      final topLevel = StringBuffer()
        ..write('String $inputName(String raw) =>\n')
        ..write('    $rule.formatInput(raw, $args);\n\n')
        ..write('String? $parseName(String raw) =>\n')
        ..write('    $rule.parse(raw, $args);\n\n')
        ..write('String $outputName(Object? value) =>\n')
        ..write('    $rule.formatOutput(value, $args);\n\n')
        ..write('List<String> $validateName(Object? value) =>\n')
        ..write('    $rule.validate(value, $args);\n\n');
      _topLevelHelpers.write(topLevel.toString());
      formatterRef = inputName;
      parserRef = parseName;
      outputRef = outputName;
      validatorRef = validateName;
    } else {
      formatterRef = '$rule.formatInput';
      parserRef = '$rule.parse';
      outputRef = '$rule.formatOutput';
      validatorRef = '$rule.validate';
    }

    final buffer = StringBuffer()
      ..write('/// Descriptor of `$className.$fieldName` (decision 0035).\n')
      ..write(
        'const FombokFieldDescriptor '
        '$descriptorName =\n'
        '    FombokFieldDescriptor(\n',
      )
      ..write("  className: '${_dartString(className)}',\n")
      ..write("  fieldName: '${_dartString(fieldName)}',\n")
      ..write('  type: FombokFieldType.$kind,\n')
      ..write('  optional: $optional,\n')
      ..write('  inputFormatter: $formatterRef,\n')
      ..write('  parser: $parserRef,\n')
      ..write('  outputFormatter: $outputRef,\n')
      ..write('  validator: $validatorRef,\n');
    if (message != null) {
      buffer.write("  message: '${_dartString(message)}',\n");
    }
    if (messageBack) {
      buffer.write('  messageBack: true,\n');
    }
    if (hasMessageBackAnnotation) {
      buffer.write('  messageBackAll: true,\n');
    }
    if (kind == 'money') {
      buffer
        ..write("  currency: '${_dartString(currency ?? 'BRL')}',\n")
        ..write('  scale: $scale,\n');
    }
    if (kind == 'date') {
      buffer.write(
        "  datePattern: '${_dartString(datePattern ?? 'dd/MM/yyyy')}',\n",
      );
      if (graphicCalendar) {
        buffer.write('  graphicCalendar: true,\n');
      }
      if (calendarLocale != null) {
        buffer.write("  calendarLocale: '${_dartString(calendarLocale)}',\n");
      }
      if (calendarBackgroundColor != null) {
        buffer.write(
          '  calendarBackgroundColor: '
          '${_argbLiteral(calendarBackgroundColor)},\n',
        );
      }
      if (calendarArrowColor != null) {
        buffer.write(
          '  calendarArrowColor: ${_argbLiteral(calendarArrowColor)},\n',
        );
      }
      if (calendarFontColor != null) {
        buffer.write(
          '  calendarFontColor: ${_argbLiteral(calendarFontColor)},\n',
        );
      }
      if (calendarFontFamily != null) {
        buffer.write(
          "  calendarFontFamily: '${_dartString(calendarFontFamily)}',\n",
        );
      }
      if (calendarArrowStyle != null) {
        buffer.write(
          "  calendarArrowStyle: '${_dartString(calendarArrowStyle)}',\n",
        );
      }
      if (databaseType != null) {
        buffer.write("  databaseType: '${_dartString(databaseType)}',\n");
      }
    }
    if (kind == 'phone' || kind == 'postalCode') {
      buffer.write("  locale: '${_dartString(localeArg ?? 'pt-BR')}',\n");
    }
    if (kind == 'phone' && phoneDdi) {
      buffer.write('  phoneDdi: true,\n');
    }
    if (kind == 'phone' && !phoneDdd) {
      buffer.write('  phoneDdd: false,\n');
    }
    if (kind == 'phone' && phoneTypeName != null) {
      buffer.write('  phoneType: FombokPhoneType.$phoneTypeName,\n');
    }
    if (localeField != null) {
      buffer.write("  localeField: '${_dartString(localeField)}',\n");
    }
    if (currencyField != null) {
      buffer.write("  currencyField: '${_dartString(currencyField)}',\n");
    }
    final placeholder = localeField == null && currencyField == null
        ? fombokDefaultPlaceholder(
            type: kind,
            locale: localeArg ?? localeText,
            datePattern: datePattern,
            currency: currency,
            scale: scale,
            phoneDdi: phoneDdi,
            phoneDdd: phoneDdd,
            phoneType: switch (phoneTypeName) {
              'mobile' => FombokPhoneType.mobile,
              'landline' => FombokPhoneType.landline,
              _ => null,
            },
          )
        : null;
    if (placeholder != null) {
      buffer.write("  placeholder: '${_dartString(placeholder)}',\n");
    }
    if (constraintList.isEmpty) {
      buffer.write('  constraints: [],\n');
    } else {
      buffer
        ..write('  constraints: [\n')
        ..write(constraintList.map((item) => '    $item,\n').join())
        ..write('  ],\n');
    }
    buffer.write(');\n');
    return buffer.toString();
  }

  String _argbLiteral(int value) =>
      '0x${value.toRadixString(16).toUpperCase().padLeft(8, '0')}';

  String? _normaliseCalendarLocale(String raw) {
    final normalised = raw.trim().replaceAll('_', '-').toLowerCase();
    switch (normalised) {
      case 'pt':
      case 'pt-br':
        return 'pt-BR';
      case 'en':
      case 'en-us':
        return 'en';
      case 'es':
      case 'es-es':
        return 'es';
      case 'fr':
      case 'fr-fr':
        return 'fr';
      case 'ja':
      case 'ja-jp':
        return 'ja';
      case 'zh':
      case 'zh-cn':
      case 'zh-hans':
        return 'zh';
      case 'zh-chinese':
      case 'zh-lunar':
        return 'zh-chinese';
    }
    return null;
  }

  String? _enumMemberName(DartObject value) {
    final variable = value.variable;
    if (variable != null && variable.name != null) {
      return variable.name;
    }
    final match = RegExp(r'\.([A-Za-z_$][A-Za-z0-9_$]*)$')
        .firstMatch(value.toString());
    return match?.group(1);
  }

  bool _validateFieldReference(FieldElement field, String name) {
    if (!RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(name)) {
      return false;
    }
    final owner = field.enclosingElement;
    if (owner is InterfaceElement) {
      return owner.fields.any(
        (candidate) =>
            candidate.name == name &&
            !candidate.isPrivate &&
            !candidate.isStatic,
      );
    }
    return true;
  }

  String? _checkedMessage({
    required DartObject? annotation,
    required String? annotationName,
    required String className,
    required String fieldName,
    required String sourcePath,
    required bool messageBack,
  }) {
    if (annotation == null) {
      return null;
    }
    final message = annotation.getField('message')?.toStringValue();
    if (message != null && messageBack) {
      throw FombokGenerationException(
        '$sourcePath: @$annotationName on $className.$fieldName cannot '
        'combine message and messageBack: true. Keep message for a local '
        'message or use messageBack: true to show the back-end message, not '
        'both (decision 0068).',
      );
    }
    return message;
  }

  ({List<String> code, bool hasMessageBack}) _constraintsOf(
    FieldElement field, {
    required String className,
    required String fieldName,
    required String sourcePath,
  }) {
    final result = <String>[];
    var hasMessageBack = false;
    final notNull = _notNull.firstAnnotationOf(field);
    if (notNull != null) {
      final messageBack =
          notNull.getField('messageBack')?.toBoolValue() ?? false;
      hasMessageBack = hasMessageBack || messageBack;
      final message = _checkedMessage(
        annotation: notNull,
        annotationName: 'NotNull',
        className: className,
        fieldName: fieldName,
        sourcePath: sourcePath,
        messageBack: messageBack,
      );
      final parts = <String>[
        if (message != null) "message: '${_dartString(message)}'",
        if (messageBack) 'messageBack: true',
      ];
      result.add(
        parts.isEmpty
            ? 'FombokConstraint.notNull()'
            : 'FombokConstraint.notNull(${parts.join(', ')})',
      );
    }
    final size = _size.firstAnnotationOf(field);
    if (size != null) {
      final min = size.getField('min')?.toIntValue() ?? 0;
      final max = size.getField('max')?.toIntValue();
      final messageBack = size.getField('messageBack')?.toBoolValue() ?? false;
      hasMessageBack = hasMessageBack || messageBack;
      final message = _checkedMessage(
        annotation: size,
        annotationName: 'Size',
        className: className,
        fieldName: fieldName,
        sourcePath: sourcePath,
        messageBack: messageBack,
      );
      final parts = <String>['min: $min'];
      if (max != null) {
        parts.add('max: $max');
      }
      if (message != null) {
        parts.add("message: '${_dartString(message)}'");
      }
      if (messageBack) {
        parts.add('messageBack: true');
      }
      result.add('FombokConstraint.size(${parts.join(', ')})');
    }
    final pattern = _pattern.firstAnnotationOf(field);
    if (pattern != null) {
      final regexp = pattern.getField('regexp')?.toStringValue() ?? '';
      if (regexp.isEmpty) {
        throw FombokGenerationException(
          '$sourcePath: @Pattern on $className.$fieldName has an empty '
          'regular expression. Give the pattern to match.',
        );
      }
      if (regexp.length > fombokMaxPatternLength) {
        throw FombokGenerationException(
          '$sourcePath: @Pattern on $className.$fieldName is longer than '
          '$fombokMaxPatternLength characters.',
        );
      }
      if (fombokPatternHasNestedQuantifier(regexp)) {
        throw FombokGenerationException(
          '$sourcePath: @Pattern on $className.$fieldName has a nested '
          'quantifier or ambiguous repetition (a repeated group repeated '
          'again, or a repeated group containing alternation or an optional '
          'item), which can freeze the UI isolate with a hostile input. '
          'Rewrite the pattern without the ambiguous repetition (decision 0069 '
          'and decision 0081).',
        );
      }
      try {
        RegExp(regexp);
      } on FormatException catch (error) {
        throw FombokGenerationException(
          '$sourcePath: @Pattern on $className.$fieldName is not a valid '
          'regular expression: $error',
        );
      }
      final messageBack =
          pattern.getField('messageBack')?.toBoolValue() ?? false;
      hasMessageBack = hasMessageBack || messageBack;
      final message = _checkedMessage(
        annotation: pattern,
        annotationName: 'Pattern',
        className: className,
        fieldName: fieldName,
        sourcePath: sourcePath,
        messageBack: messageBack,
      );
      final parts = <String>["'${_dartString(regexp)}'"];
      if (message != null) {
        parts.add("message: '${_dartString(message)}'");
      }
      if (messageBack) {
        parts.add('messageBack: true');
      }
      result.add('FombokConstraint.pattern(${parts.join(', ')})');
    }
    return (code: result, hasMessageBack: hasMessageBack);
  }

  String _kindOf(String? bindingName) => switch (bindingName) {
    'Cpf' => 'cpf',
    'Cnpj' => 'cnpj',
    'Phone' => 'phone',
    'Email' => 'email',
    'PostalCode' => 'postalCode',
    'Money' => 'money',
    'Date' => 'date',
    'Ssn' => 'ssn',
    'Ein' => 'ein',
    'Dni' => 'dni',
    'Nie' => 'nie',
    'Siren' => 'siren',
    'Siret' => 'siret',
    'JpCorporateNumber' => 'jpCorporateNumber',
    'CnUnifiedSocialCreditCode' => 'cnUnifiedSocialCreditCode',
    _ => 'text',
  };

  String _ruleClassOf(String kind) => switch (kind) {
    'cpf' => 'FombokCpfRule',
    'cnpj' => 'FombokCnpjRule',
    'phone' => 'FombokPhoneRule',
    'email' => 'FombokEmailRule',
    'postalCode' => 'FombokPostalCodeRule',
    'money' => 'FombokMoneyRule',
    'date' => 'FombokDateRule',
    'ssn' => 'FombokSsnRule',
    'ein' => 'FombokEinRule',
    'dni' => 'FombokDniRule',
    'nie' => 'FombokNieRule',
    'siren' => 'FombokSirenRule',
    'siret' => 'FombokSiretRule',
    'jpCorporateNumber' => 'FombokJpCorporateNumberRule',
    'cnUnifiedSocialCreditCode' => 'FombokCnUnifiedSocialCreditCodeRule',
    _ => 'FombokTextRule',
  };

  String _topLevelName(
    String lowerPrefix,
    String className,
    String fieldName,
    String suffix,
  ) => '_$lowerPrefix$className${_upperFirst(fieldName)}$suffix';

  String _upperFirst(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
}

String _dartString(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    switch (rune) {
      case 0x5C:
        buffer.write(r'\\');
      case 0x27:
        buffer.write(r"\'");
      case 0x24:
        buffer.write(r'\$');
      case 0x0A:
        buffer.write(r'\n');
      case 0x0D:
        buffer.write(r'\r');
      case 0x09:
        buffer.write(r'\t');
      case 0x08:
        buffer.write(r'\b');
      case 0x0C:
        buffer.write(r'\f');
      default:
        if (rune < 0x20 || rune == 0x7F || rune == 0x2028 || rune == 0x2029) {
          buffer.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
        } else {
          buffer.writeCharCode(rune);
        }
    }
  }
  return buffer.toString();
}
