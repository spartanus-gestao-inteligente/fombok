import 'dart:io';

import 'package:path/path.dart' as p;

/// Resolves the Flutter SDK root that owns the executable running this code
/// (decision 0081).
///
/// `FLUTTER_ROOT` and `FLUTTER_HOME` are accepted only when they resolve to
/// the same Flutter root that owns `Platform.resolvedExecutable` (or, when the
/// executable is not under a Flutter root, when the candidate root's Dart
/// binary resolves to the same executable). A root supplied only by the
/// environment without that check is refused, so a hostile environment cannot
/// point the CLI at another binary or forge the version floor.
String? fombokTrustedFlutterRoot({
  Map<String, String>? environment,
  String? resolvedExecutable,
}) {
  final executable = resolvedExecutable ?? Platform.resolvedExecutable;
  final realExecutable = _canonicalExisting(executable);
  final fromExecutable = _flutterRootOfExecutable(realExecutable);
  if (fromExecutable != null) {
    final realFromExecutable = _canonicalDir(Directory(fromExecutable));
    final env = environment ?? Platform.environment;
    for (final key in const ['FLUTTER_ROOT', 'FLUTTER_HOME']) {
      final value = env[key];
      if (value == null || value.trim().isEmpty) {
        continue;
      }
      final candidate = _canonicalDirOrNull(Directory(value));
      if (candidate != null && p.equals(candidate, realFromExecutable)) {
        return realFromExecutable;
      }
    }
    return realFromExecutable;
  }
  final env = environment ?? Platform.environment;
  for (final key in const ['FLUTTER_ROOT', 'FLUTTER_HOME']) {
    final value = env[key];
    if (value == null || value.trim().isEmpty) {
      continue;
    }
    final candidate = Directory(value);
    if (!_looksLikeFlutterRoot(candidate)) {
      continue;
    }
    final candidateDart = _dartInRoot(candidate);
    if (candidateDart != null &&
        _sameExecutable(candidateDart, realExecutable)) {
      return _canonicalDir(candidate);
    }
  }
  return null;
}

/// Whether [directory] carries the Flutter SDK version marker files.
bool fombokLooksLikeFlutterRoot(Directory directory) =>
    _looksLikeFlutterRoot(directory);

/// Dart executable inside a Flutter [root], or null when absent.
String? fombokDartInFlutterRoot(Directory root) => _dartInRoot(root);

String? _flutterRootOfExecutable(String executable) {
  var directory = Directory(p.dirname(executable));
  for (var i = 0; i < 10; i++) {
    if (_looksLikeFlutterRoot(directory)) {
      return directory.path;
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      break;
    }
    directory = parent;
  }
  return null;
}

bool _looksLikeFlutterRoot(Directory directory) {
  if (File(
    p.join(directory.path, 'bin', 'cache', 'flutter.version.json'),
  ).existsSync()) {
    return true;
  }
  final hasVersionFile = File(
    p.join(directory.path, 'version'),
  ).existsSync();
  final hasFlutterScript =
      File(p.join(directory.path, 'bin', 'flutter')).existsSync() ||
      File(p.join(directory.path, 'bin', 'flutter.bat')).existsSync();
  return hasVersionFile && hasFlutterScript;
}

String? _dartInRoot(Directory root) {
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

String _canonicalExisting(String path) {
  try {
    final file = File(path);
    if (file.existsSync()) {
      return p.normalize(file.resolveSymbolicLinksSync());
    }
  } on FileSystemException {
    // Fall through to the normalized absolute path.
  }
  return p.normalize(p.absolute(path));
}

String _canonicalDir(Directory directory) {
  try {
    return p.normalize(directory.resolveSymbolicLinksSync());
  } on FileSystemException {
    return p.normalize(directory.absolute.path);
  }
}

String? _canonicalDirOrNull(Directory directory) {
  if (!directory.existsSync()) {
    return null;
  }
  return _canonicalDir(directory);
}

bool _sameExecutable(String left, String right) {
  final a = _canonicalExisting(left);
  final b = _canonicalExisting(right);
  return p.equals(a, b);
}
