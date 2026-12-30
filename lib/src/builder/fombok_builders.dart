/// The two builders of Fombok: the per file generator and the registry.
///
/// Both write into the central generated folder (decision 0039). The per file
/// builder declares one input and one output per enabled entry of
/// `fombok.yaml`, with the flat, deterministic name of decision 0039, so the
/// builder extensions are computed from the configuration when the build
/// script loads the builder.
library;

import 'dart:io';

import 'package:build/build.dart';
import 'package:collection/collection.dart' show IterableExtension;
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:fombok/src/version/runtime_floor.dart';
import 'package:path/path.dart' as p;

import 'client_code_generator.dart';
import 'code_format.dart';
import 'fombok_generation_exception.dart';
import 'generated_file_header.dart';
import 'model_code_generator.dart';
import 'registry_code_generator.dart';
import 'standalone_imports.dart';

/// The project path (`lib/...`) behind a `package:<package>/...` URI, when the
/// URI points inside the package that is being built.
String? _projectPathOf(String package, String uri) {
  final prefix = 'package:$package/';
  if (!uri.startsWith(prefix)) {
    return null;
  }
  return 'lib/${uri.substring(prefix.length)}';
}

/// Dart import of the vendored mapper runtime.
const String fombokMapperImport =
    'package:fombok/src/vendor/dart_mappable/dart_mappable.dart';

/// Dart imports of the vendored bits a generated client needs.
const List<String> fombokClientImports = [
  'package:fombok/src/vendor/dio/dio.dart',
  'package:fombok/src/vendor/retrofit/retrofit.dart',
];

/// Generates one library per authorised file, at the flat name of 0039.
class FombokSourceBuilder implements Builder {
  FombokSourceBuilder(this.folder, Map<String, List<String>> extensions)
    : _extensions = extensions;

  final String folder;
  final Map<String, List<String>> _extensions;

  @override
  Map<String, List<String>> get buildExtensions => _extensions;

  @override
  Future<void> build(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final input = buildStep.inputId;
    final package = input.package;
    final configText = await buildStep.readAsString(
      AssetId(package, fombokConfigFileName),
    );
    final config = FombokConfigParser.parse(configText);
    final entry = config.classes
        .where((item) => FombokConfig.normalisePath(item.path) == input.path)
        .firstOrNull;
    if (entry == null || !entry.yes || config.isExcluded(entry.path)) {
      return;
    }
    if (!await buildStep.resolver.isLibrary(input)) {
      throw FombokGenerationException(
        '${entry.path} is not a Dart library. Remove it from classes in '
        'fombok.yaml or point the entry to a .dart file.',
      );
    }

    final library = await buildStep.inputLibrary;
    final isClient = FombokClientCodeGenerator.containsClient(library);

    // Model classes that have a generated mapper: the client calls
    // UserMapper.fromJson instead of User.fromJson, because the model carries
    // no annotation and no generated code of its own (decision 0019).
    final mappableTypes = <String>{};
    if (isClient) {
      for (final projectImport in projectImportsOf(package, library, entry.path)) {
        final path = _projectPathOf(package, projectImport);
        if (path == null || !config.enabledPaths.contains(path)) {
          continue;
        }
        final modelLibrary = await buildStep.resolver.libraryFor(
          AssetId(package, path),
        );
        for (final element in modelLibrary.classes) {
          final name = element.name ?? '';
          if (!name.startsWith('_')) {
            mappableTypes.add(name);
          }
        }
      }
    }

    final body = isClient
        ? await const FombokClientCodeGenerator().generate(
            library: library,
            sourcePath: entry.path,
            buildStep: buildStep,
            mappableTypes: mappableTypes,
          )
        : await const FombokModelCodeGenerator().generate(
            library: library,
            sourcePath: entry.path,
            caseStyle: entry.caseStyle,
            buildStep: buildStep,
          );

    final runtimeImports = isClient
        ? fombokClientImports
        : const [fombokMapperImport];
    final projectImports = projectImportsOf(package, library, entry.path);

    // A generated file that uses a model of another generated file (the client
    // calls User.fromJson, which comes from the generated mapper extension)
    // imports that generated library, in the same flat folder.
    final generatedImports = <String>{};
    final enabledPaths = config.enabledPaths.toSet();
    for (final uri in projectImports) {
      final path = _projectPathOf(package, uri);
      if (path != null && enabledPaths.contains(path)) {
        generatedImports.add(FombokGeneratedNames.fileNameFor(path));
      }
    }

    final packages = <String>{...runtimeImports, ...projectImports};
    final relatives = <String>{...generatedImports}
      ..remove(FombokGeneratedNames.fileNameFor(entry.path));

    final content = StringBuffer()
      ..write(generatedFileHeader(entry.path))
      ..write('//\n')
      ..write('// Standalone library (decision 0019): no part directive and no\n')
      ..write('// annotation authorises generation.\n')
      ..write('\n');
    for (final uri in packages.toList()..sort()) {
      content.write("import '$uri';\n");
    }
    for (final name in relatives.toList()..sort()) {
      content.write("import '$name';\n");
    }
    content
      ..write('\n')
      ..write(formatGeneratedCode(body, entry.path))
      ..write('\n');

    final output = buildStep.allowedOutputs.first;
    await buildStep.writeAsString(output, content.toString());
  }
}

/// Generates `fombok_registry.dart`, the single import point of 0039.
class FombokRegistryBuilder implements Builder {
  FombokRegistryBuilder(this.folder);

  final String folder;

  @override
  Map<String, List<String>> get buildExtensions => {
    '^$fombokConfigFileName': ['$folder/$fombokRegistryFileName'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final package = buildStep.inputId.package;
    final config = FombokConfigParser.parse(
      await buildStep.readAsString(buildStep.inputId),
    );

    for (final conflict in config.excludedConflicts) {
      log.warning(
        'fombok.yaml: "${conflict.path}" says yes and is also in exclude. '
        'Exclude wins (decision 0043), so the file is not generated.',
      );
    }

    final enabled = config.enabledPaths;
    final collisions = FombokGeneratedNames.collisions(enabled);
    if (collisions.isNotEmpty) {
      final clash = collisions.entries.first;
      throw FombokGenerationException(
        'Two files land on the same generated name "${clash.key}": '
        '${clash.value.join(' and ')}. Rename one of them (decision 0039).',
      );
    }

    for (final path in enabled) {
      if (!await buildStep.canRead(AssetId(package, path))) {
        throw FombokGenerationException(
          'fombok.yaml lists "$path", which no longer resolves to a file. It '
          'was probably renamed, moved or deleted. Fix the entry and run '
          'again (decision 0039).',
        );
      }
    }

    final output = buildStep.allowedOutputs.first;
    await buildStep.writeAsString(output, fombokRegistryCode(config));
  }
}

/// Reads `fombok.yaml` from the project root, for the builder factories.
///
/// The factory runs when the build script loads the builders, so the flat
/// output names of decision 0039 are known to build_runner before the first
/// step. A missing file leaves the builders with nothing to do; an invalid
/// file stops the build with the readable configuration error.
FombokConfig? readProjectConfig() {
  final file = File(p.join(Directory.current.path, fombokConfigFileName));
  if (!file.existsSync()) {
    return null;
  }
  return FombokConfigParser.parse(file.readAsStringSync());
}

/// Builds the per file builder from the current project configuration.
Builder fombokSourceBuilderFromProject() {
  final config = readProjectConfig();
  if (config == null) {
    return FombokSourceBuilder(FombokGenerateSection.defaultFolder, const {});
  }
  final extensions = <String, List<String>>{};
  for (final entry in config.enabledEntries) {
    final path = FombokConfig.normalisePath(entry.path);
    final name = FombokGeneratedNames.fileNameFor(path);
    extensions['^$path'] = ['${config.generate.folder}/$name'];
  }
  return FombokSourceBuilder(config.generate.folder, extensions);
}

/// Builds the registry builder from the current project configuration.
Builder fombokRegistryBuilderFromProject() {
  final config = readProjectConfig();
  return FombokRegistryBuilder(
    config?.generate.folder ?? FombokGenerateSection.defaultFolder,
  );
}
