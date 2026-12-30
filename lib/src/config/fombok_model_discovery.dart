/// Automatic discovery of the models to generate (decision 0060).
///
/// Fombok no longer needs one entry per file in `fombok.yaml`. Every eligible
/// source under `lib/`, outside the generated folder and generated files, is
/// discovered and generated. `fombok.yaml` lists what must be excluded and the
/// optional per file overrides.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import 'fombok_config.dart';

/// Which generated categories one enabled source file produces (decision
/// 0067).
class FombokSourceProfile {
  const FombokSourceProfile({
    this.hasModels = false,
    this.hasEnums = false,
    this.hasValidations = false,
    this.hasApi = false,
  });

  /// Whether the file declares a public class that receives a mapper.
  final bool hasModels;

  /// Whether the file declares a public enum that receives a codec.
  final bool hasEnums;

  /// Whether a public class carries annotated fields that receive field
  /// descriptors.
  final bool hasValidations;

  /// Whether the file declares a public `@FombokApi` client.
  final bool hasApi;

  /// Whether no category is produced.
  bool get isEmpty => !hasModels && !hasEnums && !hasValidations && !hasApi;
}

/// The resolved configuration of one project: the raw file plus the files that
/// are enabled after discovery and exclusions.
class FombokProjectConfig {
  const FombokProjectConfig({
    required this.config,
    required this.enabledPaths,
    required this.discoveredPaths,
    required this.missingEntries,
  });

  final FombokConfig config;

  /// Files that are generated, sorted, already free of exclusions and of the
  /// generated folder.
  final List<String> enabledPaths;

  /// Eligible files found by scanning `lib/` before exclusions.
  final List<String> discoveredPaths;

  /// `classes` entries whose file does not exist and is not excluded.
  final List<String> missingEntries;

  /// Entries of `classes` that are also in `exclude`; exclude wins
  /// (decision 0043).
  List<String> get excludedConflicts => [
    for (final entry in config.classes)
      if (config.isExcluded(entry.path)) FombokConfig.normalisePath(entry.path),
  ];

  /// The entry of [path]: its `classes` override when present, otherwise the
  /// default entry.
  FombokClassEntry entryFor(String path) {
    final normalised = FombokConfig.normalisePath(path);
    return config.entryFor(normalised) ?? FombokClassEntry(path: normalised);
  }
}

/// Discovers the models of a project and resolves the configuration.
class FombokModelDiscovery {
  const FombokModelDiscovery._();

  /// Generated source suffixes that are never candidate models.
  static const List<String> generatedFileSuffixes = <String>[
    '.g.dart',
    '.freezed.dart',
    '.generated.dart',
    '.mocks.dart',
  ];

  /// Resolves [config] against the files of [projectRoot].
  static FombokProjectConfig resolve(
    Directory projectRoot,
    FombokConfig config,
  ) {
    final discovered = discover(projectRoot, config);
    final explicit = <String>[];
    for (final entry in config.classes) {
      final path = FombokConfig.normalisePath(entry.path);
      if (!explicit.contains(path)) {
        explicit.add(path);
      }
    }
    final missing = <String>[
      for (final path in explicit)
        if (!config.isExcluded(path) &&
            !_inGeneratedFolder(path, config) &&
            !File(p.join(projectRoot.path, path)).existsSync())
          path,
    ];
    final enabled = <String>{...discovered, ...explicit}.where((path) {
      if (config.isExcluded(path) || _inGeneratedFolder(path, config)) {
        return false;
      }
      if (missing.contains(path)) {
        return false;
      }
      return true;
    }).toList()..sort();
    return FombokProjectConfig(
      config: config,
      enabledPaths: List<String>.unmodifiable(enabled),
      discoveredPaths: List<String>.unmodifiable(discovered),
      missingEntries: List<String>.unmodifiable(missing),
    );
  }

  /// Scans `lib/` of [projectRoot] and returns the eligible files, sorted.
  static List<String> discover(Directory projectRoot, FombokConfig config) {
    final lib = Directory(p.join(projectRoot.path, 'lib'));
    if (!lib.existsSync()) {
      return const <String>[];
    }
    final found = <String>[];
    for (final entity in lib.listSync(recursive: true, followLinks: false)) {
      if (entity is! File) {
        continue;
      }
      final relative = p
          .relative(entity.path, from: projectRoot.path)
          .replaceAll('\\', '/');
      if (!relative.endsWith('.dart')) {
        continue;
      }
      if (_inGeneratedFolder(relative, config)) {
        continue;
      }
      if (generatedFileSuffixes.any(relative.endsWith)) {
        continue;
      }
      if (config.isExcluded(relative)) {
        continue;
      }
      final String source;
      try {
        source = entity.readAsStringSync();
      } on FileSystemException {
        continue;
      }
      if (isEligibleSource(source)) {
        found.add(relative);
      }
    }
    found.sort();
    return found;
  }

  /// The generated categories that [source] produces (decision 0067).
  static FombokSourceProfile profileOfSource(String source) {
    final result = parseString(content: source, throwIfDiagnostics: false);
    var hasModels = false;
    var hasEnums = false;
    var hasValidations = false;
    var hasApi = false;
    for (final declaration in result.unit.declarations) {
      if (declaration is EnumDeclaration) {
        if (!declaration.namePart.typeName.lexeme.startsWith('_')) {
          hasEnums = true;
        }
        continue;
      }
      if (declaration is! ClassDeclaration) {
        continue;
      }
      final name = declaration.namePart.typeName.lexeme;
      if (name.startsWith('_')) {
        continue;
      }
      if (_isFombokApiClient(declaration)) {
        hasApi = true;
        continue;
      }
      hasModels = true;
      final body = declaration.body;
      if (body is BlockClassBody) {
        for (final member in body.members) {
          if (member is FieldDeclaration && member.metadata.isNotEmpty) {
            hasValidations = true;
            break;
          }
        }
      }
    }
    if (hasApi) {
      return const FombokSourceProfile(hasApi: true);
    }
    return FombokSourceProfile(
      hasModels: hasModels,
      hasEnums: hasEnums,
      hasValidations: hasValidations,
    );
  }

  /// The generated categories that the file at [projectPath] produces.
  static FombokSourceProfile profileOfFile(Directory projectRoot, String path) {
    final file = File(p.join(projectRoot.path, path));
    if (!file.existsSync()) {
      return const FombokSourceProfile();
    }
    return profileOfSource(file.readAsStringSync());
  }

  /// Whether [source] declares at least one eligible model, public enum or
  /// API client.
  static bool isEligibleSource(String source) {
    final result = parseString(content: source, throwIfDiagnostics: false);
    for (final declaration in result.unit.declarations) {
      if (declaration is EnumDeclaration) {
        if (!declaration.namePart.typeName.lexeme.startsWith('_')) {
          return true;
        }
        continue;
      }
      if (declaration is! ClassDeclaration) {
        continue;
      }
      final name = declaration.namePart.typeName.lexeme;
      if (name.startsWith('_')) {
        continue;
      }
      if (_isFombokApiClient(declaration)) {
        return true;
      }
      if (_isEligibleModel(declaration)) {
        return true;
      }
    }
    return false;
  }

  /// Whether a class declaration is a public @FombokApi client interface.
  static bool _isFombokApiClient(ClassDeclaration declaration) {
    for (final annotation in declaration.metadata) {
      final name = annotation.name.toSource().split('.').last.trim();
      if (name == 'FombokApi') {
        return true;
      }
    }
    return false;
  }

  /// Decision 0060 criterion: a public, concrete class with a public
  /// generative constructor and public fields, not a Widget, State,
  /// ChangeNotifier, mixin or extension.
  static bool _isEligibleModel(ClassDeclaration declaration) {
    if (declaration.abstractKeyword != null) {
      return false;
    }
    if (declaration.mixinKeyword != null ||
        declaration.sealedKeyword != null ||
        declaration.interfaceKeyword != null) {
      return false;
    }
    final supertypes = <String>[
      if (declaration.extendsClause != null)
        declaration.extendsClause!.superclass.toSource(),
      if (declaration.withClause != null)
        ...declaration.withClause!.mixinTypes.map((type) => type.toSource()),
      if (declaration.implementsClause != null)
        ...declaration.implementsClause!.interfaces.map(
          (type) => type.toSource(),
        ),
    ];
    if (supertypes.any(_isUiType)) {
      return false;
    }
    final body = declaration.body;
    if (body is! BlockClassBody) {
      return false;
    }
    final constructors = body.members.whereType<ConstructorDeclaration>();
    final hasPublicConstructor =
        constructors.isEmpty ||
        constructors.any(
          (constructor) =>
              constructor.factoryKeyword == null &&
              !(constructor.name?.lexeme.startsWith('_') ?? false),
        );
    if (!hasPublicConstructor) {
      return false;
    }
    final hasPublicField = body.members.any((member) {
      if (member is FieldDeclaration) {
        if (member.isStatic) {
          return false;
        }
        return member.fields.variables.any(
          (variable) => !variable.name.lexeme.startsWith('_'),
        );
      }
      if (member is MethodDeclaration) {
        return member.isGetter &&
            !member.isStatic &&
            !member.name.lexeme.startsWith('_');
      }
      return false;
    });
    return hasPublicField;
  }

  static bool _isUiType(String rawType) {
    final name = rawType.split('<').first.split('.').last.trim();
    if (name == 'Widget' ||
        name == 'State' ||
        name == 'ChangeNotifier' ||
        name.endsWith('Widget') ||
        name.endsWith('State') ||
        name.endsWith('ChangeNotifier')) {
      return true;
    }
    return false;
  }

  static bool _inGeneratedFolder(String path, FombokConfig config) {
    final normalised = FombokConfig.normalisePath(path);
    final folder = FombokConfig.normalisePath(config.generate.folder);
    if (normalised == folder || normalised.startsWith('$folder/')) {
      return true;
    }
    for (final segment in normalised.split('/')) {
      if (segment == 'fombok_generated' || segment.endsWith('_generated')) {
        return true;
      }
    }
    return false;
  }
}
