/// Manifest of the eligible model files written by the builder (decision
/// 0083).
///
/// The builder already parses every source with the analyzer to discover the
/// models of decision 0060. It records the eligible paths in
/// `.dart_tool/fombok/discovered.json`, so `fombok start` reads the manifest
/// with plain JSON and file stats instead of loading the analyzer in the
/// wrapper process.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'fombok_config.dart';
import 'fombok_project_config.dart';

/// Folder of the discovery manifest under `.dart_tool`.
const String fombokManifestFolder = '.dart_tool/fombok';

/// File name of the discovery manifest.
const String fombokManifestFileName = 'discovered.json';

/// Project relative path of the discovery manifest.
const String fombokManifestPath =
    '$fombokManifestFolder/$fombokManifestFileName';

/// Schema version of the manifest. A reader refuses another version and falls
/// back to the light scanner.
const int fombokManifestVersion = 1;

/// The eligible source paths recorded by the last builder run, sorted and
/// without the `exclude` list of `fombok.yaml`, so the reader applies the
/// current configuration.
class FombokDiscoveryManifest {
  /// Creates a manifest with [files], normalised, de-duplicated and sorted.
  FombokDiscoveryManifest({required Iterable<String> files})
    : version = fombokManifestVersion,
      files = _normalise(files);

  const FombokDiscoveryManifest._({
    required this.version,
    required this.files,
  });

  final int version;
  final List<String> files;

  static List<String> _normalise(Iterable<String> files) {
    final unique = <String>{};
    for (final raw in files) {
      final path = FombokConfig.normalisePath(raw);
      if (path.isEmpty || !path.endsWith('.dart')) {
        continue;
      }
      if (fombokGeneratedFileSuffixes.any(path.endsWith)) {
        continue;
      }
      unique.add(path);
    }
    final sorted = unique.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }

  /// The manifest file of [projectRoot].
  static File fileIn(Directory projectRoot) => File(
    p.joinAll(<String>[
      projectRoot.path,
      '.dart_tool',
      'fombok',
      fombokManifestFileName,
    ]),
  );

  /// Reads the manifest of [projectRoot], or null when it is missing,
  /// unreadable, malformed or of another schema version.
  static FombokDiscoveryManifest? read(Directory projectRoot) {
    final file = fileIn(projectRoot);
    if (!file.existsSync()) {
      return null;
    }
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      if (decoded['version'] != fombokManifestVersion) {
        return null;
      }
      final rawFiles = decoded['files'];
      if (rawFiles is! List) {
        return null;
      }
      final files = <String>[];
      for (final item in rawFiles) {
        if (item is! String) {
          return null;
        }
        files.add(item);
      }
      return FombokDiscoveryManifest._(
        version: fombokManifestVersion,
        files: _normalise(files),
      );
    } on Object {
      return null;
    }
  }

  /// The JSON text of this manifest.
  String toJsonString() {
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert(<String, Object>{'version': version, 'files': files})}\n';
  }

  /// Writes the manifest of [projectRoot] atomically. A manifest already on
  /// disk with the same text is left untouched.
  void write(Directory projectRoot) {
    final file = fileIn(projectRoot);
    final text = toJsonString();
    try {
      if (file.existsSync() && file.readAsStringSync() == text) {
        return;
      }
    } on FileSystemException {
      // The write below replaces it.
    }
    file.parent.createSync(recursive: true);
    final temporary = File(
      p.join(
        file.parent.path,
        '$fombokManifestFileName.${pid}.${DateTime.now().microsecondsSinceEpoch}.tmp',
      ),
    );
    try {
      temporary.writeAsStringSync(text, flush: true);
      temporary.renameSync(file.path);
    } on FileSystemException {
      if (temporary.existsSync()) {
        try {
          temporary.deleteSync();
        } on FileSystemException {
          // Nothing else to clean.
        }
      }
      rethrow;
    }
  }
}
