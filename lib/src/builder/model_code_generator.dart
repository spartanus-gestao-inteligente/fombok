/// Generates the mapper library of one source file, as a standalone library.
///
/// Decision 0019: no `part` directive and no annotation authorises generation.
/// The generator drives the vendored dart_mappable builder directly, feeding
/// it the classes of the listed file with an empty annotation, and emits the
/// result as a library that imports the model and the vendored runtime.
///
/// The source file must be listen in `fombok.yaml` (decision 0018).
library;

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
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

import 'fombok_generation_exception.dart';

/// Generates the mapper code for the classes of one library.
class FombokModelCodeGenerator {
  const FombokModelCodeGenerator();

  /// Returns the body of the generated mapper library for [library], which
  /// lives at [sourcePath] and was authorised with [caseStyle].
  Future<String> generate({
    required LibraryElement library,
    required String sourcePath,
    required FombokCaseStyle caseStyle,
    required BuildStep buildStep,
  }) async {
    // The vendored dart_mappable builder reads resolved AST nodes through this
    // global resolver, as its own builder does.
    mappable_utils.nodeResolver = buildStep.resolver;

    final publicEnums = library.enums
        .where((item) => !(item.name ?? '').startsWith('_'))
        .toList(growable: false);
    if (publicEnums.isNotEmpty) {
      throw FombokGenerationException(
        '$sourcePath: the enum "${publicEnums.first.name}" has no codec in '
        'this build. The enum codec of decision 0041 arrives in the next '
        'phase; remove the file from classes or wait for it.',
      );
    }

    final classes = library.classes
        .where((item) => !(item.name ?? '').startsWith('_'))
        .toList(growable: false);
    if (classes.isEmpty) {
      throw FombokGenerationException(
        '$sourcePath lists no public class to map. Remove the file from '
        'classes in fombok.yaml or add the class.',
      );
    }

    final options = MappableOptions(caseStyle: _caseStyleFor(caseStyle));
    final group = MapperElementGroup(library, options);

    for (final element in classes) {
      _ensureMappable(element, sourcePath);
      final constructor = await ConstructorMapperElement.fromClass(element);
      // Decision 0018: generation is authorised by fombok.yaml, never by an
      // annotation, so the annotation is empty by design.
      final annotation = MapperAnnotation.empty(element);
      group.targets[element] = TargetClassMapperElement(
        group,
        element,
        options,
        annotation,
        constructor,
      );
    }

    final output = <String>[];
    for (final element in classes) {
      final target = group.targets[element]! as TargetClassMapperElement;
      output.add(await ClassMapperGenerator(target).generate());
    }
    return output.join('\n\n');
  }

  void _ensureMappable(ClassElement element, String sourcePath) {
    final name = element.name ?? '';
    final generative = element.constructors
        .where((item) => !item.isPrivate && !item.isFactory)
        .toList(growable: false);
    if (generative.isEmpty) {
      throw FombokGenerationException(
        'Class $name in $sourcePath has no public constructor, so it cannot '
        'be mapped (decision 0019). Add one or remove the file from classes.',
      );
    }
    final publicFields = element.fields
        .where((item) => !item.isPrivate && !item.isStatic)
        .toList(growable: false);
    if (publicFields.isEmpty) {
      throw FombokGenerationException(
        'Class $name in $sourcePath has no public field, so it cannot be '
        'mapped (decision 0019). Expose the fields or remove the file from '
        'classes.',
      );
    }
  }

  CaseStyle? _caseStyleFor(FombokCaseStyle style) => switch (style) {
    FombokCaseStyle.upperSnake => CaseStyle.upperSnakeCase,
    FombokCaseStyle.lowerSnake => CaseStyle.snakeCase,
    FombokCaseStyle.camel => CaseStyle.camelCase,
    FombokCaseStyle.asIs => null,
  };
}
