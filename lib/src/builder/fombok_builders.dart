/// The two builders of Fombok: the per file generator and the registry.
///
/// Both write into the central generated folder (decision 0039). The per file
/// builder declares one input and one output per eligible model discovered
/// under `lib/` (decision 0060), with the flat, deterministic name of decision
/// 0039, so the builder extensions are computed from the project files when
/// the build script loads the builder.
library;

import 'dart:io';

import 'package:build/build.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';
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

/// Dart import of the enum codec runtime (decision 0041).
const String fombokEnumRuntimeImport =
    'package:fombok/src/enum/fombok_enum_mapper.dart';

/// Dart import of the generated field descriptor runtime (decision 0035).
const String fombokFieldDescriptorImport =
    'package:fombok/src/field/fombok_field_descriptor.dart';

/// Dart import of the mask, parse and validate rules of the descriptors.
const String fombokFieldRulesImport =
    'package:fombok/src/field/fombok_field_rules.dart';

/// Dart import of the Money and date mapper registration (decision 0042).
const String fombokRuntimeMappersImport =
    'package:fombok/src/runtime/fombok_runtime_mappers.dart';

/// Dart import of the Money declaration, needed when a mapped field has it.
const String fombokMoneyImport = 'package:fombok/src/money/money.dart';

/// Dart import of the local and offset date declarations.
const String fombokDatesImport = 'package:fombok/src/date/fombok_dates.dart';

/// Dart imports of the vendored bits a generated client needs.
const List<String> fombokClientImports = [
  'package:fombok/fombok.dart',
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
    final resolved = FombokModelDiscovery.resolve(Directory.current, config);
    if (!resolved.enabledPaths.contains(input.path)) {
      return;
    }
    final entry = resolved.entryFor(input.path);
    if (!await buildStep.resolver.isLibrary(input)) {
      throw FombokGenerationException(
        '${entry.path} is not a Dart library. Exclude it in fombok.yaml or '
        'keep it as a .dart source file.',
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
        if (path == null || !resolved.enabledPaths.contains(path)) {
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

    final String body;
    final runtimeImports = <String>[];
    if (isClient) {
      if (!config.generate.client) {
        // Decision 0052: the consumer keeps its own dio and disables the
        // client generator. The file still has a declared output, so an empty
        // generated library is written instead of an implementation.
        body = '// The client generator is off (generate.client: false in '
            'fombok.yaml).\n';
      } else {
        body = await const FombokClientCodeGenerator().generate(
          library: library,
          sourcePath: entry.path,
          buildStep: buildStep,
          mappableTypes: mappableTypes,
        );
        runtimeImports.addAll(fombokClientImports);
      }
    } else {
      final generation = await const FombokModelCodeGenerator().generate(
        library: library,
        sourcePath: entry.path,
        caseStyle: entry.caseStyle,
        buildStep: buildStep,
        override: entry.override,
        serializers: entry.serializers,
      );
      body = generation.code;
      runtimeImports.add(fombokMapperImport);
      if (generation.needsEnumRuntime) {
        runtimeImports.add(fombokEnumRuntimeImport);
      }
      if (generation.needsFieldRuntime) {
        runtimeImports.add(fombokFieldDescriptorImport);
        runtimeImports.add(fombokFieldRulesImport);
      }
      if (generation.needsRuntimeMappers) {
        runtimeImports.add(fombokRuntimeMappersImport);
      }
      if (generation.needsMoneyImport) {
        runtimeImports.add(fombokMoneyImport);
      }
      if (generation.needsDateImport) {
        runtimeImports.add(fombokDatesImport);
      }
    }
    final projectImports = projectImportsOf(package, library, entry.path);

    // A generated file that uses a model of another generated file (the client
    // calls User.fromJson, which comes from the generated mapper extension)
    // imports that generated library, in the same flat folder.
    final generatedImports = <String>{};
    final enabledPaths = resolved.enabledPaths.toSet();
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

/// Generated file name of the chaining library over Mix (decision 0027).
const String fombokChainingFileName = 'fombok_chaining.dart';

/// Generates `fombok_registry.dart`, the single import point of 0039, and,
/// when `generate.mix` is true, the chaining library of the project
/// (decisions 0027 and 0055).
class FombokRegistryBuilder implements Builder {
  FombokRegistryBuilder(this.folder, {this.mix = false});

  final String folder;

  /// Whether `generate.mix` is on in `fombok.yaml`. When it is off the
  /// chaining library is not declared as an output and never written.
  final bool mix;

  @override
  Map<String, List<String>> get buildExtensions => {
    '^$fombokConfigFileName': [
      '$folder/$fombokRegistryFileName',
      if (mix) '$folder/$fombokChainingFileName',
    ],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final package = buildStep.inputId.package;
    final config = FombokConfigParser.parse(
      await buildStep.readAsString(buildStep.inputId),
    );

    final resolved = FombokModelDiscovery.resolve(Directory.current, config);
    for (final conflict in resolved.excludedConflicts) {
      log.warning(
        'fombok.yaml: "$conflict" is listed in classes and also in exclude. '
        'Exclude wins (decision 0043), so the file is not generated.',
      );
    }

    if (resolved.missingEntries.isNotEmpty) {
      final path = resolved.missingEntries.first;
      throw FombokGenerationException(
        'fombok.yaml lists "$path" in classes, and it no longer resolves to a '
        'file. It was probably renamed, moved or deleted. Fix the entry and '
        'run again (decision 0060).',
      );
    }

    final enabled = resolved.enabledPaths;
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

    final outputs = buildStep.allowedOutputs.toList();
    final registryOutput = outputs.firstWhere(
      (output) => output.path.endsWith(fombokRegistryFileName),
    );
    await buildStep.writeAsString(
      registryOutput,
      fombokRegistryCode(config, enabledPaths: enabled),
    );
    if (mix) {
      final chainingOutput = outputs.firstWhere(
        (output) => output.path.endsWith(fombokChainingFileName),
      );
      final chaining = fombokChainingLibrary(mixEnabled: config.generate.mix);
      await buildStep.writeAsString(chainingOutput, chaining ?? '');
    }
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
  final resolved = FombokModelDiscovery.resolve(Directory.current, config);
  final extensions = <String, List<String>>{};
  for (final path in resolved.enabledPaths) {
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
    mix: config?.generate.mix ?? false,
  );
}
