/// Deterministic, collision free names of the generated files (decisions 0039
/// and 0067).
///
/// Generated code lives in one central folder, split into one subfolder per
/// category (`models`, `enums`, `validations` and `api`), so two models named
/// `model.dart` in different folders must not collide. The file name is built
/// from the source path relative to `lib/`, each path separator replaced by a
/// double underscore, plus the suffix `.generated.dart`:
///
///     lib/features/user/model.dart   ->  features__user__model.generated.dart
///     lib/features/order/model.dart  ->  features__order__model.generated.dart
///
/// The category folder is added on top of that name, for example
/// `models/features__user__model.generated.dart` (decision 0067).
library;

/// Category subfolders of the generated folder (decision 0067).
enum FombokGeneratedCategory {
  /// Mappers and data code of the models.
  models('models'),

  /// Enum codecs.
  enums('enums'),

  /// Generated field descriptors and the rules behind them.
  validations('validations'),

  /// Generated HTTP client implementations.
  api('api');

  const FombokGeneratedCategory(this.folder);

  /// Subfolder name inside the generated root.
  final String folder;
}

/// The registry generated in the central folder (decision 0039).
const String fombokRegistryFileName = 'fombok_registry.dart';

/// The chaining library generated in the central folder when
/// `generate.mix` is on (decisions 0027 and 0055).
const String fombokChainingFileName = 'fombok_chaining.dart';

/// Builds the generated file names and detects collisions.
class FombokGeneratedNames {
  const FombokGeneratedNames._();

  static const String _libPrefix = 'lib/';
  static const String _sourceSuffix = '.dart';
  static const String _generatedSuffix = '.generated.dart';

  /// The generated file name for [sourcePath], for example
  /// `lib/features/user/model.dart` becomes
  /// `features__user__model.generated.dart`.
  static String fileNameFor(String sourcePath) {
    final path = _normalise(sourcePath);
    if (!path.startsWith(_libPrefix) || !path.endsWith(_sourceSuffix)) {
      throw ArgumentError.value(
        sourcePath,
        'sourcePath',
        'A generated source must be a .dart file under lib/',
      );
    }
    final relative = path.substring(
      _libPrefix.length,
      path.length - _sourceSuffix.length,
    );
    if (relative.isEmpty) {
      throw ArgumentError.value(sourcePath, 'sourcePath', 'The path is empty');
    }
    return '${relative.replaceAll('/', '__')}$_generatedSuffix';
  }

  /// The path of [sourcePath] inside [category], relative to the generated
  /// folder, for example `models/features__user__model.generated.dart`.
  static String relativePathFor(
    FombokGeneratedCategory category,
    String sourcePath,
  ) => '${category.folder}/${fileNameFor(sourcePath)}';

  /// The project path of [sourcePath] in [category] under [folder], for
  /// example `lib/fombok_generated/models/features__user__model.generated.dart`.
  static String pathFor(
    FombokGeneratedCategory category,
    String sourcePath,
    String folder,
  ) =>
      '${_trimTrailingSlash(_normalise(folder))}/'
      '${relativePathFor(category, sourcePath)}';

  /// The relative import from a generated file in [from] to a generated file
  /// named [fileName] in [to], both inside the same generated root.
  static String relativeImportFromCategory(
    FombokGeneratedCategory from,
    FombokGeneratedCategory to,
    String fileName,
  ) => from == to ? fileName : '../${to.folder}/$fileName';

  /// Groups the source paths that would land on the same generated file.
  ///
  /// The double underscore is the path separator, so `lib/a__b.dart` and
  /// `lib/a/b.dart` produce the same name when the source file itself carries
  /// a double underscore in its name. The clash is reported, never written.
  static Map<String, List<String>> collisions(Iterable<String> sourcePaths) {
    final byName = <String, List<String>>{};
    for (final path in sourcePaths) {
      byName.putIfAbsent(fileNameFor(path), () => []).add(path);
    }
    return {
      for (final entry in byName.entries)
        if (entry.value.length > 1) entry.key: entry.value,
    };
  }

  /// The import URI of a generated file, relative to the generated folder.
  static String relativeImportFrom(
    String fromFolder,
    String generatedFileName,
  ) {
    final folder = _normalise(fromFolder);
    final prefix = folder.endsWith('/') ? folder : '$folder/';
    return '$prefix$generatedFileName';
  }

  static String _trimTrailingSlash(String path) {
    if (path.length > 1 && path.endsWith('/')) {
      return path.substring(0, path.length - 1);
    }
    return path;
  }

  static String _normalise(String path) {
    var value = path.replaceAll('\\', '/').trim();
    while (value.startsWith('./')) {
      value = value.substring(2);
    }
    return value;
  }
}
