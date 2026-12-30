/// Generates the field descriptors of decision 0035.
///
/// For every annotated field of a public class in a listed file the generator
/// emits a small [FombokFieldDescriptor] holding the type, the input
/// formatter, the parser, the output formatter and the validator, plus a map
/// keyed `ClassName.fieldName`. The input widget consumes the descriptor, so
/// the developer writes one annotation on the model and the mask follows.
///
/// A type incompatible with the annotation (an `int` with `@FombokCpf`, for
/// example) stops generation with a readable English message.
library;

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:fombok/src/annotations/fombok_constraints.dart' as constraints;
import 'package:fombok/src/annotations/fombok_field_types.dart' as field_types;
import 'package:fombok/src/field/fombok_pattern_limits.dart';
import 'package:source_gen/source_gen.dart';

import 'fombok_generation_exception.dart';

/// Dart field types each annotation accepts. A nullability marker is ignored.
const Map<String, List<String>> fombokAnnotationFieldTypes = {
  'FombokCpf': ['String'],
  'FombokCnpj': ['String'],
  'FombokPhone': ['String'],
  'FombokEmail': ['String'],
  'FombokPostalCode': ['String'],
  'FombokMoney': ['Money'],
  'FombokDate': ['FombokLocalDate', 'FombokLocalDateTime', 'String'],
  'NotNull': ['dynamic'],
  'Size': ['String', 'Iterable'],
  'Email': ['String'],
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
  const FombokFieldDescriptorGenerator();

  static const _bindings = <String, TypeChecker>{
    'FombokCpf': TypeChecker.typeNamed(field_types.FombokCpf),
    'FombokCnpj': TypeChecker.typeNamed(field_types.FombokCnpj),
    'FombokPhone': TypeChecker.typeNamed(field_types.FombokPhone),
    'FombokEmail': TypeChecker.typeNamed(field_types.FombokEmail),
    'FombokPostalCode': TypeChecker.typeNamed(field_types.FombokPostalCode),
    'FombokMoney': TypeChecker.typeNamed(field_types.FombokMoney),
    'FombokDate': TypeChecker.typeNamed(field_types.FombokDate),
  };

  static final TypeChecker _notNull = TypeChecker.typeNamed(constraints.NotNull);
  static final TypeChecker _size = TypeChecker.typeNamed(constraints.Size);
  static final TypeChecker _email = TypeChecker.typeNamed(constraints.Email);
  static final TypeChecker _pattern = TypeChecker.typeNamed(constraints.Pattern);

  FombokFieldDescriptorOutput generate(
    LibraryElement library, {
    required String sourcePath,
    required String lowerPrefix,
  }) {
    final descriptors = <String>[];
    final mapEntries = <String>[];
    for (final element in library.classes) {
      final className = element.name ?? '';
      if (className.startsWith('_')) {
        continue;
      }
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
        descriptors.add(descriptor);
        mapEntries.add(
          "  '${_dartString('$className.$fieldName')}': ${_descriptorName(lowerPrefix, className, fieldName)},",
        );
      }
    }
    final mapName = '${lowerPrefix}FombokFieldDescriptors';
    if (descriptors.isEmpty) {
      return FombokFieldDescriptorOutput(
        code: 'const Map<String, FombokFieldDescriptor> $mapName =\n'
            '    <String, FombokFieldDescriptor>{};\n',
        hasDescriptors: false,
      );
    }
    final buffer = StringBuffer()
      ..write('/// Field descriptors of the annotated fields of this library\n')
      ..write('/// (decision 0035). The input widget reads them by field.\n');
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

  String _descriptorName(String lowerPrefix, String className, String fieldName) =>
      '$lowerPrefix$className${_upperFirst(fieldName)}Descriptor';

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

    final constraintList = _constraintsOf(
      field,
      className: className,
      fieldName: fieldName,
      sourcePath: sourcePath,
    );

    if (bindingName == null && constraintList.isEmpty) {
      return null;
    }

    final checked = bindingName == null
        ? <String>[]
        : <String>[bindingName];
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
      'Email': _email,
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
        ? false
        : (binding.getField('optional')?.toBoolValue() ?? false);
    final message = binding?.getField('message')?.toStringValue();

    final buffer = StringBuffer()
      ..write('/// Descriptor of `$className.$fieldName` (decision 0035).\n')
      ..write(
        'const FombokFieldDescriptor '
        '${_descriptorName(lowerPrefix, className, fieldName)} =\n'
        '    FombokFieldDescriptor(\n',
      )
      ..write("  className: '${_dartString(className)}',\n")
      ..write("  fieldName: '${_dartString(fieldName)}',\n")
      ..write('  type: FombokFieldType.$kind,\n')
      ..write('  optional: $optional,\n')
      ..write('  inputFormatter: $rule.formatInput,\n')
      ..write('  parser: $rule.parse,\n')
      ..write('  outputFormatter: $rule.formatOutput,\n')
      ..write('  validator: $rule.validate,\n');
    if (message != null) {
      buffer.write("  message: '${_dartString(message)}',\n");
    }
    if (kind == 'money') {
      final currency = binding?.getField('currency')?.toStringValue() ?? 'BRL';
      final scale = binding?.getField('scale')?.toIntValue() ?? 2;
      buffer
        ..write("  currency: '${_dartString(currency)}',\n")
        ..write('  scale: $scale,\n');
    }
    if (kind == 'date') {
      final pattern = binding?.getField('pattern')?.toStringValue() ?? 'dd/MM/yyyy';
      buffer.write("  datePattern: '${_dartString(pattern)}',\n");
    }
    if (kind == 'phone' || kind == 'postalCode') {
      final locale = binding?.getField('locale')?.toStringValue() ?? 'pt-BR';
      buffer.write("  locale: '${_dartString(locale)}',\n");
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

  List<String> _constraintsOf(
    FieldElement field, {
    required String className,
    required String fieldName,
    required String sourcePath,
  }) {
    final result = <String>[];
    final notNull = _notNull.firstAnnotationOf(field);
    if (notNull != null) {
      final message = notNull.getField('message')?.toStringValue();
      result.add(
        message == null
            ? 'FombokConstraint.notNull()'
            : "FombokConstraint.notNull(message: '${_dartString(message)}')",
      );
    }
    final size = _size.firstAnnotationOf(field);
    if (size != null) {
      final min = size.getField('min')?.toIntValue() ?? 0;
      final max = size.getField('max')?.toIntValue();
      final message = size.getField('message')?.toStringValue();
      final parts = <String>['min: $min'];
      if (max != null) {
        parts.add('max: $max');
      }
      if (message != null) {
        parts.add("message: '${_dartString(message)}'");
      }
      result.add('FombokConstraint.size(${parts.join(', ')})');
    }
    final email = _email.firstAnnotationOf(field);
    if (email != null) {
      final message = email.getField('message')?.toStringValue();
      result.add(
        message == null
            ? 'FombokConstraint.email()'
            : "FombokConstraint.email(message: '${_dartString(message)}')",
      );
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
      try {
        RegExp(regexp);
      } on FormatException catch (error) {
        throw FombokGenerationException(
          '$sourcePath: @Pattern on $className.$fieldName is not a valid '
          'regular expression: $error',
        );
      }
      final message = pattern.getField('message')?.toStringValue();
      final parts = <String>["'${_dartString(regexp)}'"];
      if (message != null) {
        parts.add("message: '${_dartString(message)}'");
      }
      result.add('FombokConstraint.pattern(${parts.join(', ')})');
    }
    return result;
  }

  String _kindOf(String? bindingName) => switch (bindingName) {
    'FombokCpf' => 'cpf',
    'FombokCnpj' => 'cnpj',
    'FombokPhone' => 'phone',
    'FombokEmail' => 'email',
    'FombokPostalCode' => 'postalCode',
    'FombokMoney' => 'money',
    'FombokDate' => 'date',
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
    _ => 'FombokTextRule',
  };

  String _upperFirst(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
}

String _dartString(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\n', r'\n');
