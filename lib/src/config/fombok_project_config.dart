/// The resolved configuration of one project (decisions 0060 and 0083).
///
/// Pure Dart: no analyzer, no YAML parsing and no filesystem access. The CLI
/// builds this object from the builder manifest, while the builder builds it
/// from the analyzer scan.
library;

import 'fombok_config.dart';

/// Generated source suffixes that are never candidate models.
const List<String> fombokGeneratedFileSuffixes = <String>[
  '.g.dart',
  '.freezed.dart',
  '.generated.dart',
  '.mocks.dart',
];

/// Whether [path] lies in the generated folder or in a folder whose name
/// marks it as generated (decision 0039).
bool fombokIsInGeneratedFolder(String path, FombokConfig config) {
  final normalised = FombokConfig.normalisePath(path);
  final folder = FombokConfig.normalisePath(config.generate.folder);
  if (normalised == folder || normalised.startsWith('$folder/')) {
    return true;
  }
  for (final segment in normalised.split('/')) {
    if (segment == 'fombok_generated' || segment.endsWith('_generated')) {
      return true;
    }
  }
  return false;
}

/// The resolved configuration of one project: the raw file plus the files that
/// are enabled after discovery and exclusions.
class FombokProjectConfig {
  const FombokProjectConfig({
    required this.config,
    required this.enabledPaths,
    required this.discoveredPaths,
    required this.eligiblePaths,
    required this.missingEntries,
  });

  final FombokConfig config;

  /// Files that are generated, sorted, already free of exclusions and of the
  /// generated folder.
  final List<String> enabledPaths;

  /// Analyzer eligible files found by scanning `lib/`, after exclusions.
  final List<String> discoveredPaths;

  /// Analyzer eligible files found by scanning `lib/`, before the `exclude`
  /// list of `fombok.yaml`. This is what the builder writes to the discovery
  /// manifest of decision 0083.
  final List<String> eligiblePaths;

  /// `classes` entries whose file does not exist and is not excluded.
  final List<String> missingEntries;

  /// Entries of `classes` that are also in `exclude`; exclude wins
  /// (decision 0043).
  List<String> get excludedConflicts => [
    for (final entry in config.classes)
      if (config.isExcluded(entry.path)) FombokConfig.normalisePath(entry.path),
  ];

  /// The entry of [path]: its `classes` override when present, otherwise the
  /// default entry.
  FombokClassEntry entryFor(String path) {
    final normalised = FombokConfig.normalisePath(path);
    return config.entryFor(normalised) ?? FombokClassEntry(path: normalised);
  }
}
