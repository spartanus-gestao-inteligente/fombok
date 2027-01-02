/// The registry: one generated file that exports every generated library
/// (decisions 0039 and 0067).
library;

import 'package:fombok/src/builder/generated_identifier_prefix.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:fombok/src/translations/fombok_translations_names.dart';

import 'generated_file_header.dart';
import 'generated_literal.dart';

/// Builds the text of `fombok_registry.dart` for [config] and the resolved
/// [enabledPaths] (decisions 0039, 0060 and 0067).
///
/// The registry is generated in the root of the central folder, reexports
/// every generated library of the category subfolders and wires the field
/// descriptor registration. The order is deterministic: the generated file
/// paths sorted as text, so two runs over the same configuration produce the
/// same file.
String fombokRegistryCode(
  FombokConfig config, {
  List<String> enabledPaths = const <String>[],
  Map<String, FombokSourceProfile> profiles =
      const <String, FombokSourceProfile>{},
}) {
  final entries = <_RegistryEntry>[];
  for (final path in enabledPaths) {
    final profile =
        profiles[path] ?? const FombokSourceProfile(hasModels: true);
    final categories = <FombokGeneratedCategory>[];
    if (profile.hasApi) {
      categories.add(FombokGeneratedCategory.api);
    } else {
      if (profile.hasModels) categories.add(FombokGeneratedCategory.models);
      if (profile.hasEnums) categories.add(FombokGeneratedCategory.enums);
      if (profile.hasValidations) {
        categories.add(FombokGeneratedCategory.validations);
      }
    }
    for (final category in categories) {
      entries.add(
        _RegistryEntry(
          sourcePath: path,
          category: category,
          relativePath: FombokGeneratedNames.relativePathFor(category, path),
        ),
      );
    }
  }
  entries.sort((a, b) => a.relativePath.compareTo(b.relativePath));

  final validations =
      entries
          .where(
            (entry) => entry.category == FombokGeneratedCategory.validations,
          )
          .toList(growable: false)
        ..sort((a, b) => a.relativePath.compareTo(b.relativePath));

  final files = <String>[
    for (final entry in entries) entry.relativePath,
    if (config.generate.mix) fombokChainingFileName,
    if (config.generate.translations) fombokTranslationsRelativePath,
  ]..sort();

  final buffer = StringBuffer()
    ..write(generatedFileHeader(fombokRegistrySource))
    ..write('//\n')
    ..write(
      '// The single import point of the generated code (decisions 0039\n',
    )
    ..write('// and 0067). The application imports only this file, never the\n')
    ..write(
      '// folder by hand. Call fombokRegisterFieldDescriptors() once at\n',
    )
    ..write(
      '// startup, or initialize the generated mappers, so FombokTextField\n',
    )
    ..write('// resolves the generated field descriptors.\n')
    ..write('\n');

  if (validations.isNotEmpty) {
    buffer..write(
      "import 'package:fombok/src/field/fombok_field_registry.dart';\n",
    );
    for (var i = 0; i < validations.length; i++) {
      buffer.write(
        'import ${dartStringLiteral(validations[i].relativePath)} '
        'as fombokValidations$i;\n',
      );
    }
    buffer.write('\n');
  }

  if (config.generate.translations) {
    buffer.write(
      'import ${dartStringLiteral(fombokTranslationsRelativePath)} '
      'as fombokTranslations;\n\n',
    );
  }

  if (files.isEmpty) {
    buffer.write('// No eligible model was found under lib/.\n');
  } else {
    for (final relative in files) {
      buffer.write('export ${dartStringLiteral(relative)};\n');
    }
    buffer.write('\n');
  }

  buffer
    ..write(
      '/// Registers the generated field descriptors of this project, so\n',
    )
    ..write('/// FombokTextField resolves modelKey and field. Call once at\n')
    ..write('/// startup, for example in main before runApp, or in the test\n')
    ..write('/// setup.\n')
    ..write('void fombokRegisterFieldDescriptors() {\n');
  if (config.generate.translations) {
    buffer.write('  fombokTranslations.fombokRegisterTranslations();\n');
  }
  for (var i = 0; i < validations.length; i++) {
    final entry = validations[i];
    final mapName =
        '${fombokLowerIdentifierPrefixFor(entry.sourcePath)}'
        'FombokFieldDescriptors';
    buffer.write(
      '  FombokFieldDescriptorRegistry.registerAll(\n'
      '    fombokValidations$i.$mapName,\n'
      '  );\n',
    );
  }
  buffer
    ..write('}\n\n')
    ..write('/// The generated files of this project, in export order.\n')
    ..write('const List<String> fombokGeneratedFiles = <String>[\n');
  for (final relative in files) {
    buffer.write('  ${dartStringLiteral(relative)},\n');
  }
  buffer.write('];\n');
  return buffer.toString();
}

class _RegistryEntry {
  const _RegistryEntry({
    required this.sourcePath,
    required this.category,
    required this.relativePath,
  });

  final String sourcePath;
  final FombokGeneratedCategory category;
  final String relativePath;
}
