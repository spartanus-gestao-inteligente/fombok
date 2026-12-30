/// Identifier prefixes for the top level names of a generated library.
///
/// Every generated file is a standalone library and the registry exports all
/// of them (decision 0039), so a top level name that repeats in two generated
/// files would be an ambiguous export. Prefixing with the source path keeps
/// every generated identifier unique across the project.
library;

/// Builds the UpperCamel prefix of [sourcePath], for example
/// `lib/features/user/model.dart` becomes `FeaturesUserModel` and
/// `lib/example/order_model.dart` becomes `ExampleOrderModel`.
String fombokIdentifierPrefixFor(String sourcePath) {
  var path = sourcePath.replaceAll('\\', '/').trim();
  if (path.startsWith('lib/')) {
    path = path.substring('lib/'.length);
  }
  if (path.endsWith('.dart')) {
    path = path.substring(0, path.length - '.dart'.length);
  }
  final words = path
      .split(RegExp(r'[^A-Za-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList();
  return words
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join();
}

/// Lower camel variant of [fombokIdentifierPrefixFor].
String fombokLowerIdentifierPrefixFor(String sourcePath) {
  final prefix = fombokIdentifierPrefixFor(sourcePath);
  if (prefix.isEmpty) {
    return 'fombok';
  }
  return '${prefix[0].toLowerCase()}${prefix.substring(1)}';
}
