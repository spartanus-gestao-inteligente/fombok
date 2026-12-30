/// Locates the Dart executable of the running Flutter SDK (decision 0069).
///
/// The CLI never resolves `dart` through the PATH: a hostile or stale entry
/// in PATH could run an arbitrary binary. It uses the Dart SDK under the
/// Flutter root that owns this process when that root is found, and otherwise
/// the absolute path of the Dart VM that is executing this file.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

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
  for (final key in const ['FLUTTER_ROOT', 'FLUTTER_HOME']) {
    final value = Platform.environment[key];
    if (value == null || value.trim().isEmpty) {
      continue;
    }
    final candidate = _dartInRoot(Directory(value));
    if (candidate != null) {
      return candidate;
    }
  }
  var directory = Directory(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 10; i++) {
    final candidate = _dartInRoot(directory);
    if (candidate != null) {
      return candidate;
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      break;
    }
    directory = parent;
  }
  return null;
}

String? _dartInRoot(Directory root) {
  final looksLikeFlutter =
      File(p.join(root.path, 'bin', 'cache', 'flutter.version.json'))
          .existsSync() ||
      File(p.join(root.path, 'version')).existsSync();
  if (!looksLikeFlutter) {
    return null;
  }
  final candidates = <String>[
    p.join(root.path, 'bin', 'cache', 'dart-sdk', 'bin', 'dart'),
    p.join(root.path, 'bin', 'cache', 'dart-sdk', 'bin', 'dart.exe'),
    p.join(root.path, 'bin', 'cache', 'dart-sdk', 'bin', 'dart.bat'),
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) {
      return candidate;
    }
  }
  return null;
}
