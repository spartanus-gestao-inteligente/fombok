/// Deterministic, collision free names of the generated files (decision 0039).
///
/// Generated code lives flat in one folder, so two models named `model.dart`
/// in different folders must not collide. The name is built from the source
/// path relative to `lib/`, each path separator replaced by a double
/// underscore, plus the suffix `.generated.dart`:
///
///     lib/features/user/model.dart   ->  features__user__model.generated.dart
///     lib/features/order/model.dart  ->  features__order__model.generated.dart
library;

/// The registry generated in the central folder (decision 0039).
const String fombokRegistryFileName = 'fombok_registry.dart';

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

  static String _normalise(String path) {
    var value = path.replaceAll('\\', '/').trim();
    while (value.startsWith('./')) {
      value = value.substring(2);
    }
    return value;
  }
}
