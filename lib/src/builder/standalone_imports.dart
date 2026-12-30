/// Computes the imports of a generated standalone library.
///
/// Generated code is an independent library (decision 0019), so it imports
/// what the source library imports: the model types the generated code uses
/// and the classes declared there. Vendor imports of the source library are
/// not copied; the generated file imports the vendored runtime it needs.
library;

import 'package:analyzer/dart/element/element.dart';

import 'generated_literal.dart';

/// The `package:` URI of a project path such as `lib/example/user_model.dart`.
String packageUriOf(String package, String projectPath) {
  final path = projectPath.startsWith('lib/')
      ? projectPath.substring('lib/'.length)
      : projectPath;
  return sanitizeGeneratedComment('package:$package/$path');
}

/// The `package:` URIs of the libraries that [library] imports and that live
/// in the project itself, vendor folders excluded, plus the library itself.
List<String> projectImportsOf(
  String package,
  LibraryElement library,
  String selfPath,
) {
  final uris = <String>{packageUriOf(package, selfPath)};
  for (final directive in library.firstFragment.libraryImports) {
    final uri = directive.importedLibrary?.firstFragment.source.uri;
    if (uri == null || uri.scheme != 'package') {
      continue;
    }
    final segments = uri.pathSegments;
    if (segments.isEmpty || segments.first != package) {
      continue;
    }
    final inner = uri.path.substring('$package/'.length);
    if (inner.startsWith('src/vendor/') ||
        inner == 'fombok.dart' ||
        inner == 'builder.dart') {
      continue;
    }
    uris.add(uri.toString());
  }
  final sorted = uris.toList()..sort();
  return sorted;
}
