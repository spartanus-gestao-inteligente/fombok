/// Automatic discovery of the models to generate (decision 0060).
///
/// Fombok no longer needs one entry per file in `fombok.yaml`. Every eligible
/// source under `lib/`, outside the generated folder and generated files, is
/// discovered and generated. `fombok.yaml` lists what must be excluded and the
/// optional per file overrides.
///
/// This analyzer based module belongs to the builder only (decision 0083).
/// The CLI reads the manifest written by the builder and never imports this
/// file.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import 'fombok_config.dart';
import 'fombok_config_resolver.dart';
import 'fombok_project_config.dart';
import 'fombok_source_profile.dart';

export 'fombok_project_config.dart';
export 'fombok_source_profile.dart';

/// Discovers the models of a project with the analyzer.
class FombokModelDiscovery {
  const FombokModelDiscovery._();

  /// Generated source suffixes that are never candidate models.
  static const List<String> generatedFileSuffixes = fombokGeneratedFileSuffixes;

  /// Resolves [config] against the files of [projectRoot].
  static FombokProjectConfig resolve(
    Directory projectRoot,
    FombokConfig config,
  ) {
    final candidates = discoverCandidates(projectRoot, config);
    return FombokConfigResolver.resolveFromCandidates(
      projectRoot,
      config,
      candidates,
    );
  }

  /// Scans `lib/` of [projectRoot] and returns the analyzer eligible files
  /// after the `exclude` list of [config], sorted.
  static List<String> discover(Directory projectRoot, FombokConfig config) {
    final candidates = discoverCandidates(projectRoot, config);
    return <String>[
      for (final path in candidates)
        if (!config.isExcluded(path)) path,
    ];
  }

  /// Scans `lib/` of [projectRoot] and returns every analyzer eligible file,
  /// sorted and before the `exclude` list of [config]. The builder records
  /// this list in the discovery manifest (decision 0083).
  static List<String> discoverCandidates(
    Directory projectRoot,
    FombokConfig config,
  ) {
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
      if (fombokIsInGeneratedFolder(relative, config)) {
        continue;
      }
      if (generatedFileSuffixes.any(relative.endsWith)) {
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
}
