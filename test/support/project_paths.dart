/// Stable paths of the Fombok package under test.
///
/// The suite runs with the package root as the working directory, so every
/// path here resolves in a local checkout and in CI. Keeping them in one place
/// means the golden tests, the path sentinel and the fixture tests all speak
/// about the same folders.
library;

import 'dart:io';

/// The folder the generated code has to land in (decision 0034).
const String generatedFolder = 'lib/fombok_generated';

/// The folder holding the committed golden text of the generated files
/// (decision 0051).
const String goldenFolder = 'test/golden';

/// The folder holding the real Spring Boot payloads of the contracts
/// (decision 0042).
const String springFixtureFolder = 'test/fixtures/spring';

/// The root of the Fombok package.
Directory get projectRoot => Directory.current;

/// Absolute path of [relative] inside the package, with platform separators.
String projectPath(String relative) =>
    '${projectRoot.path}${Platform.pathSeparator}'
    '${relative.replaceAll('/', Platform.pathSeparator)}';

/// Reads a file of the package as text, with a readable failure when the file
/// is not there, because a missing golden or fixture must never look like a
/// content mismatch.
String readProjectFile(String relative) {
  final file = File(projectPath(relative));
  if (!file.existsSync()) {
    throw StateError(
      'The file "$relative" is missing from the Fombok package.',
    );
  }
  return file.readAsStringSync();
}
