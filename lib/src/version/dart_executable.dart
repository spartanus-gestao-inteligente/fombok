/// Locates the Dart executable of the running Flutter SDK (decision 0069).
///
/// The CLI never resolves `dart` through the PATH: a hostile or stale entry
/// in PATH could run an arbitrary binary. It uses the Dart SDK under the
/// Flutter root that owns this process when that root is found, and otherwise
/// the absolute path of the Dart VM that is executing this file.
library;

import 'dart:io';

import 'flutter_sdk_root.dart';

/// Absolute path of the Dart executable to run the project tools with.
String fombokDartExecutable() {
  final fromFlutter = _dartFromFlutterRoot();
  if (fromFlutter != null) {
    return fromFlutter;
  }
  final resolved = Platform.resolvedExecutable;
  if (resolved.isNotEmpty) {
    return resolved;
  }
  // Platform.resolvedExecutable is absolute on every supported VM; this line
  // is only reachable in an embedded Dart VM with no executable path.
  throw StateError(
    'Fombok could not resolve the Dart executable of the running SDK. '
    'Run the command with the Dart SDK of the installed Flutter (decision '
    '0069).',
  );
}

String? _dartFromFlutterRoot() {
  final root = fombokTrustedFlutterRoot();
  if (root != null) {
    final candidate = fombokDartInFlutterRoot(Directory(root));
    if (candidate != null) {
      return candidate;
    }
  }
  return null;
}
