/// The two builders of Fombok: the per file generator and the registry.
///
/// Both write into the central generated folder (decisions 0039 and 0067),
/// split into the category subfolders `models`, `enums`, `validations` and
/// `api`. The per file builder declares one input and the outputs of the
/// categories its source produces; the categories are computed from the
/// source profile when the build script loads the builder.
library;

import 'dart:io';

import 'package:build/build.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_build_diary.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/config/fombok_discovery_manifest.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:fombok/src/translations/fombok_translations_names.dart';
import 'package:fombok/src/translations/fombok_translations_yaml.dart';
import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';
import 'package:fombok/src/version/runtime_floor.dart';
import 'package:path/path.dart' as p;

import 'client_code_generator.dart';
import 'code_format.dart';
import 'fombok_generation_exception.dart';
import 'generated_literal.dart';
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

/// Dart import of the runtime field descriptor registry (decision 0067).
const String fombokFieldRegistryImport =
    'package:fombok/src/field/fombok_field_registry.dart';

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

/// The categories a source profile declares (decision 0067).
List<FombokGeneratedCategory> fombokCategoriesForProfile(
  FombokSourceProfile profile,
) {
  if (profile.hasApi) {
    return const <FombokGeneratedCategory>[FombokGeneratedCategory.api];
  }
  return <FombokGeneratedCategory>[
    if (profile.hasModels) FombokGeneratedCategory.models,
    if (profile.hasEnums) FombokGeneratedCategory.enums,
    if (profile.hasValidations) FombokGeneratedCategory.validations,
  ];
}

/// Generates the category libraries of one enabled file (decision 0067).
class FombokSourceBuilder implements Builder {
  FombokSourceBuilder(this.folder, Map<String, List<String>> extensions)
    : _extensions = extensions;

  final String folder;
  final Map<String, List<String>> _extensions;

  @override
  Map<String, List<String>> get buildExtensions => _extensions;

  FombokGeneratedCategory? _categoryFor(String outputPath, String sourcePath) {
    for (final category in FombokGeneratedCategory.values) {
      if (FombokGeneratedNames.pathFor(category, sourcePath, folder) ==
          outputPath) {
        return category;
      }
    }
    return null;
  }

  /// Generated imports of the generated libraries of the project sources that
  /// [projectImports] references, relative to a file in [fromCategory].
  List<String> _generatedImportsFor(
    String fromCategoryFolder,
    String package,
    String selfPath,
    List<String> projectImports,
    Set<String> enabledPaths,
  ) {
    final fromCategory = FombokGeneratedCategory.values.firstWhere(
      (category) => category.folder == fromCategoryFolder,
    );
    final result = <String>{};
    for (final uri in projectImports) {
      final path = _projectPathOf(package, uri);
      if (path == null || path == selfPath || !enabledPaths.contains(path)) {
        continue;
      }
      final profile = FombokModelDiscovery.profileOfFile(
        Directory.current,
        path,
      );
      final categories = fombokCategoriesForProfile(profile);
      for (final category in categories) {
        result.add(
          FombokGeneratedNames.relativeImportFromCategory(
            fromCategory,
            category,
            FombokGeneratedNames.fileNameFor(path),
          ),
        );
      }
    }
    return result.toList()..sort();
  }

  String _assemble({
    required String sourcePath,
    required Iterable<String> packages,
    required Iterable<String> relatives,
    required String body,
  }) {
    final content = StringBuffer()
      ..write(generatedFileHeader(sourcePath))
      ..write('//\n')
      ..write(
        '// Standalone library (decision 0019): no part directive and no\n',
      )
      ..write('// annotation authorises generation.\n')
      ..write('\n');
    for (final uri in packages.toList()..sort()) {
      content.write('import ${dartStringLiteral(uri)};\n');
    }
    for (final name in relatives.toList()..sort()) {
      content.write('import ${dartStringLiteral(name)};\n');
    }
    content
      ..write('\n')
      ..write(formatGeneratedCode(body, sanitizeGeneratedComment(sourcePath)))
      ..write('\n');
    return content.toString();
  }

  @override
  Future<void> build(BuildStep buildStep) async {
    try {
      await _buildSource(buildStep);
    } on SyntaxErrorInAssetException catch (error) {
      _recordSyntaxFailure(error);
      rethrow;
    } on FombokGenerationException catch (error) {
      _recordGenerationFailure(error);
      rethrow;
    }
  }

  Future<void> _buildSource(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final input = buildStep.inputId;
    final package = input.package;
    final configText = await buildStep.readAsString(
      AssetId(package, fombokConfigFileName),
    );
    final config = FombokConfigParser.parse(configText);
    final resolved = FombokModelDiscovery.resolve(Directory.current, config);
    _writeDiscoveryManifest(Directory.current, resolved);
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
    final profile = FombokModelDiscovery.profileOfFile(
      Directory.current,
      entry.path,
    );
    final isClient =
        profile.hasApi || FombokClientCodeGenerator.containsClient(library);

    final mappableTypes = <String>{};
    if (isClient) {
      for (final projectImport in projectImportsOf(
        package,
        library,
        entry.path,
      )) {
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

    final enabledPaths = resolved.enabledPaths.toSet();
    final projectImports = projectImportsOf(package, library, entry.path);
    final allowedOutputs = buildStep.allowedOutputs.toList();
    final categories = <FombokGeneratedCategory, String>{};
    for (final output in allowedOutputs) {
      final category = _categoryFor(output.path, entry.path);
      if (category != null) {
        categories[category] = output.path;
      }
    }

    if (isClient) {
      final String body;
      final runtimeImports = <String>[];
      if (!config.generate.client) {
        body =
            '// The client generator is off (generate.client: false in '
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
      final packages = <String>{...runtimeImports, ...projectImports};
      final relatives = _generatedImportsFor(
        FombokGeneratedCategory.api.folder,
        package,
        entry.path,
        projectImports,
        enabledPaths,
      );
      final content = _assemble(
        sourcePath: entry.path,
        packages: packages,
        relatives: relatives,
        body: body,
      );
      final outputPath = categories[FombokGeneratedCategory.api];
      if (outputPath == null) {
        throw FombokGenerationException(
          '${entry.path} is an API client, but the build extension did not '
          'declare an api output in $folder.',
        );
      }
      await buildStep.writeAsString(AssetId(package, outputPath), content);
      return;
    }

    final generation = await const FombokModelCodeGenerator().generate(
      library: library,
      sourcePath: entry.path,
      caseStyle: entry.caseStyle,
      buildStep: buildStep,
      override: entry.override,
      serializers: entry.serializers,
    );
    final generatedBaseName = FombokGeneratedNames.fileNameFor(entry.path);

    final modelsOutput = categories[FombokGeneratedCategory.models];
    if (modelsOutput != null) {
      final packages = <String>{
        fombokMapperImport,
        ...projectImports,
        if (generation.needsRuntimeMappers) fombokRuntimeMappersImport,
        if (generation.needsMoneyImport) fombokMoneyImport,
        if (generation.needsDateImport) fombokDatesImport,
        if (generation.needsDescriptorRegistry) fombokFieldRegistryImport,
      };
      final relatives = <String>{
        if (generation.hasEnums)
          FombokGeneratedNames.relativeImportFromCategory(
            FombokGeneratedCategory.models,
            FombokGeneratedCategory.enums,
            generatedBaseName,
          ),
        if (generation.needsDescriptorRegistry)
          FombokGeneratedNames.relativeImportFromCategory(
            FombokGeneratedCategory.models,
            FombokGeneratedCategory.validations,
            generatedBaseName,
          ),
        ..._generatedImportsFor(
          FombokGeneratedCategory.models.folder,
          package,
          entry.path,
          projectImports,
          enabledPaths,
        ),
      };
      final body = generation.modelsCode.isEmpty
          ? '// This source declares no public model class.\n'
          : generation.modelsCode;
      await buildStep.writeAsString(
        AssetId(package, modelsOutput),
        _assemble(
          sourcePath: entry.path,
          packages: packages,
          relatives: relatives,
          body: body,
        ),
      );
    }

    final enumsOutput = categories[FombokGeneratedCategory.enums];
    if (enumsOutput != null) {
      final packages = <String>{
        fombokMapperImport,
        fombokEnumRuntimeImport,
        ...projectImports,
      };
      final body = generation.enumsCode.isEmpty
          ? '// This source declares no public enum.\n'
          : generation.enumsCode;
      await buildStep.writeAsString(
        AssetId(package, enumsOutput),
        _assemble(
          sourcePath: entry.path,
          packages: packages,
          relatives: _generatedImportsFor(
            FombokGeneratedCategory.enums.folder,
            package,
            entry.path,
            projectImports,
            enabledPaths,
          ),
          body: body,
        ),
      );
    }

    final validationsOutput = categories[FombokGeneratedCategory.validations];
    if (validationsOutput != null) {
      final packages = <String>{
        fombokFieldDescriptorImport,
        if (generation.needsFieldRuntime) fombokFieldRulesImport,
      };
      await buildStep.writeAsString(
        AssetId(package, validationsOutput),
        _assemble(
          sourcePath: entry.path,
          packages: packages,
          relatives: const <String>[],
          body: generation.validationsCode,
        ),
      );
    }
  }
}

/// Generates `fombok_registry.dart`, the single import point of decision
/// 0039 in the root of the category layout of decision 0067, and, when
/// `generate.mix` is true, the chaining library of the project (decisions
/// 0027 and 0055).
class FombokRegistryBuilder implements Builder {
  FombokRegistryBuilder(
    this.folder, {
    this.mix = false,
    this.translations = false,
  });

  final String folder;

  /// Whether `generate.mix` is on in `fombok.yaml`. When it is off the
  /// chaining library is not declared as an output and never written.
  final bool mix;

  /// Whether `generate.translations` is on in `fombok.yaml`. When true the
  /// builder also reads `fombok_translations.yaml` and writes the Dart
  /// translation map under `translations/` inside the generated folder.
  final bool translations;

  @override
  Map<String, List<String>> get buildExtensions => {
    '^$fombokConfigFileName': [
      '$folder/$fombokRegistryFileName',
      if (mix) '$folder/$fombokChainingFileName',
    ],
    if (translations)
      '^$fombokTranslationsFileName': [fombokTranslationsGeneratedPath(folder)],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    try {
      if (buildStep.inputId.path == fombokTranslationsFileName) {
        await _buildTranslations(buildStep);
        return;
      }
      await _buildRegistry(buildStep);
    } on FombokGenerationException catch (error) {
      _recordGenerationFailure(error);
      rethrow;
    }
  }

  Future<void> _buildTranslations(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final source = await buildStep.readAsString(buildStep.inputId);
    final catalog = FombokTranslationsCatalog.parse(
      source,
      sourcePath: fombokTranslationsFileName,
    );
    final output = buildStep.allowedOutputs.firstWhere(
      (asset) => asset.path.endsWith(fombokTranslationsGeneratedFileName),
    );
    await buildStep.writeAsString(output, fombokTranslationsCode(catalog));
  }

  Future<void> _buildRegistry(BuildStep buildStep) async {
    ensureRuntimeSupported();
    final package = buildStep.inputId.package;
    final config = FombokConfigParser.parse(
      await buildStep.readAsString(buildStep.inputId),
    );

    final resolved = FombokModelDiscovery.resolve(Directory.current, config);
    _writeDiscoveryManifest(Directory.current, resolved);
    for (final conflict in resolved.excludedConflicts) {
      log.warning(
        'fombok.yaml: "$conflict" is listed in classes and also in exclude. '
        'Exclude wins, so the file is not generated.',
      );
    }

    if (resolved.missingEntries.isNotEmpty) {
      final path = resolved.missingEntries.first;
      throw FombokGenerationException(
        'fombok.yaml lists "$path" in classes, and it no longer resolves to a '
        'file. It was probably renamed, moved or deleted. Fix the entry and '
        'run again.',
      );
    }

    final enabled = resolved.enabledPaths;
    final collisions = FombokGeneratedNames.collisions(enabled);
    if (collisions.isNotEmpty) {
      final clash = collisions.entries.first;
      throw FombokGenerationException(
        'Two files land on the same generated name "${clash.key}": '
        '${clash.value.join(' and ')}. Rename one of them.',
      );
    }

    for (final path in enabled) {
      if (!await buildStep.canRead(AssetId(package, path))) {
        throw FombokGenerationException(
          'fombok.yaml lists "$path", which no longer resolves to a file. It '
          'was probably renamed, moved or deleted. Fix the entry and run '
          'again.',
        );
      }
    }

    if (config.generate.translations &&
        !await buildStep.canRead(
          AssetId(package, fombokTranslationsFileName),
        )) {
      throw const FombokGenerationException(
        'fombok_translations.yaml is missing while generate.translations is '
        'true in fombok.yaml. Run "fombok start" or "fombok start -g" to '
        'create the template, then fill the translations and run again.',
      );
    }

    final profiles = <String, FombokSourceProfile>{
      for (final path in enabled)
        path: FombokModelDiscovery.profileOfFile(Directory.current, path),
    };

    final outputs = buildStep.allowedOutputs.toList();
    final registryOutput = outputs.firstWhere(
      (output) => output.path.endsWith(fombokRegistryFileName),
    );
    await buildStep.writeAsString(
      registryOutput,
      fombokRegistryCode(config, enabledPaths: enabled, profiles: profiles),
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
/// The factory runs when the build script loads the builders, so the category
/// outputs of decision 0067 are known to build_runner before the first step.
/// A missing file leaves the builders with nothing to do; an invalid file
/// stops the build with the readable configuration error.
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
  _writeDiscoveryManifest(Directory.current, resolved);
  final extensions = <String, List<String>>{};
  for (final path in resolved.enabledPaths) {
    final profile = FombokModelDiscovery.profileOfFile(Directory.current, path);
    final categories = fombokCategoriesForProfile(profile);
    if (categories.isEmpty) {
      continue;
    }
    extensions['^$path'] = <String>[
      for (final category in categories)
        FombokGeneratedNames.pathFor(category, path, config.generate.folder),
    ];
  }
  return FombokSourceBuilder(config.generate.folder, extensions);
}

/// Builds the registry builder from the current project configuration.
Builder fombokRegistryBuilderFromProject() {
  final config = readProjectConfig();
  if (config == null) {
    return FombokRegistryBuilder(FombokGenerateSection.defaultFolder);
  }
  final resolved = FombokModelDiscovery.resolve(Directory.current, config);
  _writeDiscoveryManifest(Directory.current, resolved);
  return FombokRegistryBuilder(
    config.generate.folder,
    mix: config.generate.mix,
    translations: config.generate.translations,
  );
}

/// Records the analyzer eligible files in `.dart_tool/fombok/discovered.json`
/// so the CLI reads discovery without the analyzer (decision 0083).
void _writeDiscoveryManifest(
  Directory projectRoot,
  FombokProjectConfig resolved,
) {
  FombokDiscoveryManifest(files: resolved.eligiblePaths).write(projectRoot);
}

/// Writes the structured build diary for a syntax error in a source file
/// (decision 0084) and never hides the original failure.
void _recordSyntaxFailure(SyntaxErrorInAssetException error) {
  final errors = <FombokBuildDiaryError>[];
  for (final diagnostic in error.syntaxErrors) {
    final result = error.errorToResult[diagnostic];
    final location = result?.lineInfo.getLocation(diagnostic.offset);
    String? file;
    if (result != null) {
      final uri = result.uri;
      final package = error.assetId.package;
      if (uri.scheme == 'package') {
        final prefix = '$package/';
        if (uri.path.startsWith(prefix)) {
          file = 'lib/${uri.path.substring(prefix.length)}';
        }
      } else if (uri.scheme == 'asset') {
        file = uri.path;
      }
      file ??= _projectPathFromVirtual(result.path, package);
    }
    errors.add(
      FombokBuildDiaryError(
        file: file ?? FombokConfig.normalisePath(error.assetId.path),
        line: location?.lineNumber,
        column: location?.columnNumber,
        message: diagnostic.message,
      ),
    );
  }
  if (errors.isEmpty) {
    errors.add(
      FombokBuildDiaryError(
        file: FombokConfig.normalisePath(error.assetId.path),
        message: error.toString(),
      ),
    );
  }
  _writeBuildDiary(FombokBuildDiary.failure(errors));
}

/// Writes the structured build diary for a Fombok generation error (decision
/// 0084) and never hides the original failure.
void _recordGenerationFailure(FombokGenerationException error) {
  _writeBuildDiary(
    FombokBuildDiary.failure(<FombokBuildDiaryError>[
      FombokBuildDiaryError(
        file: _fileInMessage(error.message),
        message: error.message,
      ),
    ]),
  );
}

/// Turns the virtual analyzer path `/<package>/<asset path>` of the build
/// resolver back into a project relative path.
String? _projectPathFromVirtual(String path, String package) {
  final normalised = path.replaceAll('\\', '/');
  final prefix = '/$package/';
  if (!normalised.startsWith(prefix)) {
    return null;
  }
  final rest = normalised.substring(prefix.length);
  return rest.startsWith('lib/') ? rest : 'lib/$rest';
}

String? _fileInMessage(String message) {
  final match = RegExp(r'([A-Za-z0-9_./\\-]+\.dart)').firstMatch(message);
  if (match == null) {
    return null;
  }
  return FombokConfig.normalisePath(match.group(1)!);
}

void _writeBuildDiary(FombokBuildDiary diary) {
  try {
    diary.write(Directory.current);
  } on FileSystemException {
    // The diary must never mask the real build error.
  }
}
