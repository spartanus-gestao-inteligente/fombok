/// Generates the mapper library of one source file, as a standalone library.
///
/// Decision 0019: no `part` directive and no annotation authorises generation.
/// The generator drives the vendored dart_mappable builder directly, feeding
/// it the classes of the listed file with an empty annotation, and emits the
/// result as a library that imports the model and the vendored runtime.
///
/// The source file is discovered automatically under `lib/` and adjusted in
/// `fombok.yaml` (decisions 0018 and 0060).
library;

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:fombok/src/annotations/fombok_enum.dart';
import 'package:fombok/src/annotations/fombok_field_types.dart' show Money;
import 'package:fombok/src/annotations/fombok_model.dart';
import 'package:source_gen/source_gen.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/vendor/dart_mappable/dart_mappable.dart'
    show CaseStyle;
import 'package:fombok/src/vendor/dart_mappable_builder/src/builder_options.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/elements/class/target_class_mapper_element.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/elements/constructor/constructor_mapper_element.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/elements/mapper_element.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/generators/class_mapper_generator.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/mapper_group.dart';
import 'package:fombok/src/vendor/dart_mappable_builder/src/utils.dart'
    as mappable_utils;

import 'enum_code_generator.dart';
import 'field_descriptor_generator.dart';
import 'fombok_generation_exception.dart';
import 'generated_identifier_prefix.dart';

/// The generated code of one model source, split by generated category
/// (decision 0067).
class FombokModelGeneration {
  const FombokModelGeneration({
    required this.modelsCode,
    required this.enumsCode,
    required this.validationsCode,
    required this.hasModels,
    required this.hasEnums,
    required this.hasValidations,
    required this.needsEnumRuntime,
    required this.needsFieldRuntime,
    required this.needsDescriptorRegistry,
    required this.needsRuntimeMappers,
    required this.needsMoneyImport,
    required this.needsDateImport,
  });

  /// Code of the `models/` library: mappers and data of the model classes.
  final String modelsCode;

  /// Code of the `enums/` library: enum codecs.
  final String enumsCode;

  /// Code of the `validations/` library: field descriptors and the map.
  final String validationsCode;

  /// Whether a public class produced a mapper.
  final bool hasModels;

  /// Whether a public enum produced a codec.
  final bool hasEnums;

  /// Whether annotated fields produced field descriptors.
  final bool hasValidations;

  /// Whether the enum library needs the enum codec runtime.
  final bool needsEnumRuntime;

  /// Whether the validation library needs the descriptor runtime.
  final bool needsFieldRuntime;

  /// Whether the model library registers the generated field descriptors in
  /// the runtime registry (decision 0067).
  final bool needsDescriptorRegistry;

  /// Whether the model library maps a class and needs the FombokMoney and
  /// date mappers.
  final bool needsRuntimeMappers;

  /// Whether a mapped field references the [FombokMoney] type, so the
  /// generated library imports the money declaration.
  final bool needsMoneyImport;

  /// Whether a mapped field references one of the local or offset date types,
  /// so the generated library imports the date declarations.
  final bool needsDateImport;
}

/// Generates the mapper code for the classes of one library.
class FombokModelCodeGenerator {
  const FombokModelCodeGenerator();

  /// Returns the body of the generated mapper library for [library], which
  /// lives at [sourcePath] and was authorised with [caseStyle].
  ///
  /// [override] is the enum escape hatch of fombok.yaml (decision 0041).
  Future<FombokModelGeneration> generate({
    required LibraryElement library,
    required String sourcePath,
    required FombokCaseStyle caseStyle,
    required BuildStep buildStep,
    Map<String, String> override = const {},
    List<String> serializers = const [],
  }) async {
    // The vendored dart_mappable builder reads resolved AST nodes through this
    // global resolver, as its own builder does.
    mappable_utils.nodeResolver = buildStep.resolver;

    final prefix = fombokIdentifierPrefixFor(sourcePath);
    final lowerPrefix = fombokLowerIdentifierPrefixFor(sourcePath);

    final publicEnums = library.enums
        .where((item) => !(item.name ?? '').startsWith('_'))
        .toList(growable: false);

    final classes = library.classes
        .where((item) => !(item.name ?? '').startsWith('_'))
        .toList(growable: false);
    if (classes.isEmpty && publicEnums.isEmpty) {
      throw FombokGenerationException(
        '$sourcePath lists no public class or enum to map. Exclude the file '
        'in fombok.yaml or add the class.',
      );
    }

    final options = MappableOptions(caseStyle: _caseStyleFor(caseStyle));
    final group = MapperElementGroup(library, options);

    final fieldHooks = <String, String>{};
    for (final element in publicEnums) {
      if (TypeChecker.typeNamed(FombokModel).hasAnnotationOf(element)) {
        throw FombokGenerationException(
          '$sourcePath: @FombokModel on enum ${element.name} is only valid on '
          'a class (decision 0066). Remove the annotation or keep the enum '
          'managed with @FombokEnum.',
        );
      }
    }
    for (final element in classes) {
      _ensureMappable(element, sourcePath);
      if (TypeChecker.typeNamed(FombokEnum).hasAnnotationOf(element)) {
        throw FombokGenerationException(
          '$sourcePath: @FombokEnum on class ${element.name} is only valid on '
          'an enum (decision 0065). Remove the annotation or apply it to the '
          'enum declaration.',
        );
      }
      for (final field in element.fields) {
        final name = field.name ?? '';
        if (field.isPrivate || field.isStatic || name.isEmpty) {
          continue;
        }
        final money = _moneyCurrencyOf(field);
        if (money != null && money != 'BRL') {
          fieldHooks[name] =
              "const FombokMoneyHook(currency: '${_escapeDart(money)}')";
        }
      }
    }
    for (final element in classes) {
      _ensureMappable(element, sourcePath);
      final constructor = await ConstructorMapperElement.fromClass(element);
      // Decision 0018: generation is authorised by fombok.yaml, never by an
      // annotation, so the annotation is empty by design. The per field
      // overrides and hooks come from fombok.yaml (decision 0043).
      final annotation = MapperAnnotation.empty(
        element,
        fieldOverrides: override,
        fieldHooks: fieldHooks,
      );
      group.targets[element] = TargetClassMapperElement(
        group,
        element,
        options,
        annotation,
        constructor,
      );
    }

    final classOutput = <String>[];
    for (final element in classes) {
      final target = group.targets[element]! as TargetClassMapperElement;
      var mapperCode = await ClassMapperGenerator(target).generate();
      // The enum codecs and the shared mappers must be registered before the
      // first class mapper registers itself, because a class field of an enum
      // or Money type is decoded through the container (decision 0041).
      mapperCode = mapperCode.replaceAll(
        'MapperContainer.globals.use(_instance = ',
        'fombok${prefix}EnsureCodecsInitialized();\n      '
            'MapperContainer.globals.use(_instance = ',
      );
      classOutput.add(mapperCode);
    }

    final enumOutput = <String>[];
    if (override.isNotEmpty) {
      final members = <String>{
        for (final enumElement in publicEnums)
          for (final field in enumElement.fields)
            if (field.isEnumConstant && field.name != null) field.name!,
      };
      final known = {
        for (final enumElement in publicEnums) enumElement.name ?? '',
      };
      final fields = <String>{
        for (final element in classes)
          for (final field in element.fields)
            if (!field.isPrivate && !field.isStatic && field.name != null)
              field.name!,
      };
      for (final key in override.keys) {
        if (!members.contains(key) &&
            !known.contains(key) &&
            !fields.contains(key)) {
          throw FombokGenerationException(
            '$sourcePath: override names "$key", which is not a member of an '
            'enum or a public field of a class of this file. The override '
            'map maps enum members or class fields to their wire value '
            '(decisions 0041 and 0043). Fix it in fombok.yaml.',
          );
        }
        if (override[key]!.trim().isEmpty) {
          throw FombokGenerationException(
            '$sourcePath: override of "$key" is empty. Give the wire value '
            'or remove the entry from fombok.yaml.',
          );
        }
      }
    }
    for (final element in publicEnums) {
      enumOutput.add(
        fombokEnumCodecCode(
          element,
          sourcePath: sourcePath,
          override: override,
          prefix: prefix,
        ),
      );
    }

    final descriptors = FombokFieldDescriptorGenerator().generate(
      library,
      sourcePath: sourcePath,
      lowerPrefix: lowerPrefix,
    );

    final usesMoney =
        _referencesTypes(classes, const {'FombokMoney'}) ||
        serializers.contains('money');
    final usesDate =
        _referencesTypes(classes, const {
          'FombokLocalDate',
          'FombokLocalDateTime',
          'FombokOffsetDateTime',
        }) ||
        serializers.contains('date');

    final modelsBuffer = StringBuffer();
    if (serializers.isNotEmpty) {
      modelsBuffer.write('// Spring serializers: ${serializers.join(', ')}.\n');
    }
    if (classOutput.isNotEmpty) {
      modelsBuffer
        ..write(classOutput.join('\n\n'))
        ..write('\n\n');
      final enumInits = publicEnums
          .map(
            (element) =>
                '  ${prefix}${element.name}FombokCodec.ensureInitialized();\n',
          )
          .join();
      modelsBuffer
        ..write('bool _fombok${prefix}CodecsReady = false;\n\n')
        ..write(
          '/// Registers the shared mappers and the enum codecs of this\n',
        )
        ..write('/// library once, before the first class mapper registers\n')
        ..write('/// itself (decisions 0041 and 0042).\n')
        ..write('void fombok${prefix}EnsureCodecsInitialized() {\n')
        ..write('  if (_fombok${prefix}CodecsReady) {\n')
        ..write('    return;\n')
        ..write('  }\n')
        ..write('  _fombok${prefix}CodecsReady = true;\n')
        ..write(
          '  fombokRegisterRuntimeMappers('
          'money: $usesMoney, date: $usesDate);\n',
        );
      if (enumInits.isNotEmpty) {
        modelsBuffer.write(enumInits);
      }
      if (descriptors.hasDescriptors) {
        modelsBuffer.write(
          '  FombokFieldDescriptorRegistry.registerAll('
          '${lowerPrefix}FombokFieldDescriptors);\n',
        );
      }
      modelsBuffer.write('}\n');
    }

    final enumsBuffer = StringBuffer();
    if (enumOutput.isNotEmpty) {
      enumsBuffer
        ..write(enumOutput.join('\n'))
        ..write('\n');
    }

    return FombokModelGeneration(
      modelsCode: modelsBuffer.toString(),
      enumsCode: enumsBuffer.toString(),
      validationsCode: descriptors.code,
      hasModels: classOutput.isNotEmpty,
      hasEnums: enumOutput.isNotEmpty,
      hasValidations: descriptors.hasDescriptors,
      needsEnumRuntime: publicEnums.isNotEmpty,
      needsFieldRuntime: descriptors.hasDescriptors,
      needsDescriptorRegistry: descriptors.hasDescriptors,
      needsRuntimeMappers: classOutput.isNotEmpty || serializers.isNotEmpty,
      needsMoneyImport: _referencesTypes(classes, const {'FombokMoney'}),
      needsDateImport: _referencesTypes(classes, const {
        'FombokLocalDate',
        'FombokLocalDateTime',
        'FombokOffsetDateTime',
      }),
    );
  }

  bool _referencesTypes(List<ClassElement> classes, Set<String> names) {
    for (final element in classes) {
      for (final field in element.fields) {
        if (field.isPrivate || field.isStatic) {
          continue;
        }
        final text = field.type.getDisplayString();
        for (final name in names) {
          if (RegExp('(^|[^A-Za-z0-9_])$name([^A-Za-z0-9_]|\$)')
              .hasMatch(text)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  void _ensureMappable(ClassElement element, String sourcePath) {
    final name = element.name ?? '';
    final generative = element.constructors
        .where((item) => !item.isPrivate && !item.isFactory)
        .toList(growable: false);
    if (generative.isEmpty) {
      throw FombokGenerationException(
        'Class $name in $sourcePath has no public constructor, so it cannot '
        'be mapped (decision 0019). Add one or exclude the file in fombok.yaml.',
      );
    }
    final publicFields = element.fields
        .where((item) => !item.isPrivate && !item.isStatic)
        .toList(growable: false);
    if (publicFields.isEmpty) {
      throw FombokGenerationException(
        'Class $name in $sourcePath has no public field, so it cannot be '
        'mapped (decision 0019). Expose the fields or exclude the file in '
        'fombok.yaml.',
      );
    }
  }

  String? _moneyCurrencyOf(FieldElement field) {
    final annotation = TypeChecker.typeNamed(Money).firstAnnotationOf(field);
    return annotation?.getField('currency')?.toStringValue();
  }

  String _escapeDart(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');

  CaseStyle? _caseStyleFor(FombokCaseStyle style) => switch (style) {
    FombokCaseStyle.upperSnake => CaseStyle.upperSnakeCase,
    FombokCaseStyle.lowerSnake => CaseStyle.snakeCase,
    FombokCaseStyle.camel => CaseStyle.camelCase,
    FombokCaseStyle.asIs => null,
  };
}
