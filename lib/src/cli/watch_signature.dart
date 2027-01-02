/// Portable, analyzer free signature of the files watched by `fombok start`
/// (decision 0084).
///
/// The signature covers the 0083 discovery manifest, `fombok.yaml` and the
/// source files under `lib/` (excluding the generated folder and generated
/// files). Changes to any of them change the signature, so the watcher knows
/// when to run a single shot `build_runner build`.
library;

import 'dart:io';

import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_file.dart';
import 'package:fombok/src/config/fombok_discovery_manifest.dart';
import 'package:fombok/src/config/fombok_project_config.dart';
import 'package:fombok/src/translations/fombok_translations_names.dart';
import 'package:path/path.dart' as p;

/// Builds a comparable signature of the watched state of [projectRoot].
String fombokWatchSignature({
  required Directory projectRoot,
  required FombokConfig config,
}) {
  final parts = <String>[];
  final configFile = FombokConfigFile.fileIn(projectRoot);
  parts.add('config:${_statSignature(configFile)}');
  final manifestFile = FombokDiscoveryManifest.fileIn(projectRoot);
  parts.add('manifest:${_statSignature(manifestFile)}');
  final translationsFile = File(
    p.join(projectRoot.path, fombokTranslationsFileName),
  );
  parts.add('translations:${_statSignature(translationsFile)}');
  final lib = Directory(p.join(projectRoot.path, 'lib'));
  if (lib.existsSync()) {
    for (final entity in lib.listSync(recursive: true, followLinks: false)) {
      if (entity is! File) {
        continue;
      }
      final relative = p
          .relative(entity.path, from: projectRoot.path)
          .replaceAll('\\', '/');
      if (!relative.endsWith('.dart')) {
        continue;
      }
      if (fombokIsInGeneratedFolder(relative, config)) {
        continue;
      }
      if (fombokGeneratedFileSuffixes.any(relative.endsWith)) {
        continue;
      }
      parts.add('$relative:${_statSignature(entity)}');
    }
  }
  parts.sort();
  return parts.join('\n');
}

String _statSignature(FileSystemEntity entity) {
  if (!entity.existsSync()) {
    return '0';
  }
  try {
    final stat = entity.statSync();
    return '${stat.modified.microsecondsSinceEpoch}:${stat.size}';
  } on FileSystemException {
    return '0';
  }
}
