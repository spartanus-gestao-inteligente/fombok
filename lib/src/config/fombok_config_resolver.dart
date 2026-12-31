/// Resolves the enabled files of a project without the analyzer (decision
/// 0083).
///
/// The builder writes the analyzer discovery into
/// `.dart_tool/fombok/discovered.json`. The CLI reads that manifest and
/// applies the current `fombok.yaml` exclusions and file stats. When the
/// manifest does not exist yet, a light text scanner takes its place.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'fombok_config.dart';
import 'fombok_discovery_manifest.dart';
import 'fombok_light_discovery.dart';
import 'fombok_project_config.dart';

/// Reads the discovery manifest, or falls back to the light scanner, and
/// resolves the project configuration.
class FombokConfigResolver {
  const FombokConfigResolver._();

  /// Resolves [config] of [projectRoot] from the builder manifest, falling
  /// back to [FombokLightDiscovery] when the manifest is missing or invalid.
  static FombokProjectConfig resolve(
    Directory projectRoot,
    FombokConfig config,
  ) {
    final manifest = FombokDiscoveryManifest.read(projectRoot);
    final candidates = manifest != null
        ? manifest.files
        : FombokLightDiscovery.discover(projectRoot, config);
    return resolveFromCandidates(projectRoot, config, candidates);
  }

  /// Resolves [config] of [projectRoot] from candidate [paths] (the manifest
  /// of the builder or the light scanner), applying the `exclude` list, the
  /// generated folder rules and a pure file existence check.
  static FombokProjectConfig resolveFromCandidates(
    Directory projectRoot,
    FombokConfig config,
    Iterable<String> paths,
  ) {
    final eligible = <String>{};
    for (final raw in paths) {
      final path = FombokConfig.normalisePath(raw);
      if (path.isEmpty || !path.endsWith('.dart')) {
        continue;
      }
      if (fombokIsInGeneratedFolder(path, config)) {
        continue;
      }
      if (fombokGeneratedFileSuffixes.any(path.endsWith)) {
        continue;
      }
      if (!_isFile(projectRoot, path)) {
        continue;
      }
      eligible.add(path);
    }
    final eligiblePaths = eligible.toList()..sort();
    final discovered = <String>[
      for (final path in eligiblePaths)
        if (!config.isExcluded(path)) path,
    ];

    final explicit = <String>[];
    for (final entry in config.classes) {
      final path = FombokConfig.normalisePath(entry.path);
      if (!explicit.contains(path)) {
        explicit.add(path);
      }
    }
    final missing = <String>[
      for (final path in explicit)
        if (!config.isExcluded(path) &&
            !fombokIsInGeneratedFolder(path, config) &&
            !_isFile(projectRoot, path))
          path,
    ];
    final enabled = <String>{...discovered, ...explicit}.where((path) {
      if (config.isExcluded(path)) {
        return false;
      }
      if (fombokIsInGeneratedFolder(path, config)) {
        return false;
      }
      if (missing.contains(path)) {
        return false;
      }
      return true;
    }).toList()..sort();
    return FombokProjectConfig(
      config: config,
      enabledPaths: List<String>.unmodifiable(enabled),
      discoveredPaths: List<String>.unmodifiable(discovered),
      eligiblePaths: List<String>.unmodifiable(eligiblePaths),
      missingEntries: List<String>.unmodifiable(missing),
    );
  }

  static bool _isFile(Directory projectRoot, String relativePath) {
    return File(p.join(projectRoot.path, relativePath)).existsSync();
  }
}
