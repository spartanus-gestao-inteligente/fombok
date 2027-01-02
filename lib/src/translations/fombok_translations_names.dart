/// Names and paths of the global translation flow (decision 0094).
library;

/// Name of the global translation file at the project root, next to
/// `fombok.yaml`.
const String fombokTranslationsFileName = 'fombok_translations.yaml';

/// Subfolder of the generated folder that holds the translation map.
const String fombokTranslationsFolder = 'translations';

/// File name of the generated translation map library.
const String fombokTranslationsGeneratedFileName =
    'fombok_translations.generated.dart';

/// Path of the generated translation map relative to the generated folder.
const String fombokTranslationsRelativePath =
    '$fombokTranslationsFolder/$fombokTranslationsGeneratedFileName';

/// Project path of the generated translation map inside [folder].
String fombokTranslationsGeneratedPath(String folder) {
  var root = folder.replaceAll('\\', '/').trim();
  while (root.endsWith('/')) {
    root = root.substring(0, root.length - 1);
  }
  return '$root/$fombokTranslationsRelativePath';
}
