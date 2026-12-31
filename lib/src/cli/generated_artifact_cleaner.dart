/// Removes the generated artifacts left behind by the replaced libraries when
/// the developer confirms the replacement in `fombok start -g` (decision
/// 0060).
///
/// Only files recognised as outputs of the removed generators are deleted,
/// plus the `part` and `part of` directives of the sources that pointed to
/// them. Other `.g.dart` files, and everything under `lib/fombok_generated`,
/// stay untouched.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import '../util/safe_file_writer.dart';

/// What one cleanup pass removed and cleaned.
class FombokCleanupResult {
  const FombokCleanupResult({
    required this.removedFiles,
    required this.cleanedSources,
  });

  /// Generated files deleted, as project relative posix paths.
  final List<String> removedFiles;

  /// Source file to the part directives removed from it, both project
  /// relative posix paths and directive text.
  final Map<String, List<String>> cleanedSources;
}

/// Finds and removes the generated files of the replaced libraries under
/// `lib/` and cleans the part directives that pointed to them.
class FombokGeneratedCleaner {
  const FombokGeneratedCleaner._();

  /// Folder of the Fombok generated code that is never touched (decision
  /// 0034).
  static const String fombokGeneratedFolder = 'lib/fombok_generated';

  /// Runs the cleanup for [projectRoot] and reports what changed.
  static FombokCleanupResult clean(Directory projectRoot) {
    final lib = Directory(p.join(projectRoot.path, 'lib'));
    if (!lib.existsSync()) {
      return const FombokCleanupResult(
        removedFiles: <String>[],
        cleanedSources: <String, List<String>>{},
      );
    }
    final removed = <String>[];
    final removedAbsolute = <String>{};
    final sources = <File>[];
    final entities = lib
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in entities) {
      if (!file.path.endsWith('.dart')) {
        continue;
      }
      final relative = _relative(file.path, projectRoot.path);
      if (_inFombokGenerated(relative)) {
        continue;
      }
      if (_removableGeneratedFile(file)) {
        removedAbsolute.add(p.normalize(file.path));
        removed.add(relative);
        file.deleteSync();
      } else {
        sources.add(file);
      }
    }

    final cleanedSources = <String, List<String>>{};
    for (final file in sources) {
      final relative = _relative(file.path, projectRoot.path);
      if (_inFombokGenerated(relative)) {
        continue;
      }
      final lines = file.readAsLinesSync();
      final kept = <String>[];
      final removedDirectives = <String>[];
      var changed = false;
      for (final line in lines) {
        final directive = _partDirectiveOf(line);
        if (directive != null &&
            _pointsToRemoved(
              file,
              directive,
              projectRoot.path,
              removedAbsolute,
            )) {
          removedDirectives.add(line.trim());
          changed = true;
          continue;
        }
        kept.add(line);
      }
      if (changed) {
        FombokSafeFileWriter.writeString(
          projectRoot.path,
          file.path,
          kept.join('\n'),
        );
        cleanedSources[relative] = removedDirectives;
      }
    }
    return FombokCleanupResult(
      removedFiles: List<String>.unmodifiable(removed),
      cleanedSources: Map<String, List<String>>.unmodifiable(cleanedSources),
    );
  }

  static String _relative(String path, String root) =>
      p.relative(path, from: root).replaceAll('\\', '/');

  static bool _inFombokGenerated(String relative) =>
      relative == fombokGeneratedFolder ||
      relative.startsWith('$fombokGeneratedFolder/') ||
      relative.split('/').contains('fombok_generated');

  /// Whether [file] is a generated artifact of the replaced libraries:
  /// `*.mapper.dart` of dart_mappable_builder, `*.freezed.dart` of freezed,
  /// or a `*.g.dart` of retrofit_generator or json_serializable. A `*.g.dart`
  /// of any other generator is kept.
  static bool _removableGeneratedFile(File file) {
    final name = p.basename(file.path);
    final String content;
    try {
      content = file.readAsStringSync();
    } on FileSystemException {
      return false;
    }
    if (name.endsWith('.mapper.dart')) {
      return content.contains("part of '") &&
          (content.contains('ClassMapperBase') ||
              content.contains('MapperContainer'));
    }
    if (name.endsWith('.freezed.dart')) {
      return content.contains("part of '") ||
          content.contains('GENERATED CODE - DO NOT MODIFY BY HAND');
    }
    if (name.endsWith('.g.dart')) {
      return _isRetrofitOrJsonSerializable(content);
    }
    return false;
  }

  static bool _isRetrofitOrJsonSerializable(String content) {
    if (!content.contains("part of '")) {
      return false;
    }
    // Retrofit generator: private client class implementing the interface
    // plus Dio usage.
    if (RegExp(r'\bclass\s+_\w+\s+implements\s+\w+').hasMatch(content) &&
        content.contains('Dio')) {
      return true;
    }
    // json_serializable: generated _$TypeFromJson, _$TypeToJson, _$TypeEnumMap
    // or _$TypeJsonSchema helpers.
    if (RegExp(
      r'\b_\$\w*(FromJson|ToJson|EnumMap|JsonSchema|JsonMap)\b',
    ).hasMatch(content)) {
      return true;
    }
    return false;
  }

  /// Returns the URI of a `part` or `part of` directive line, or null when
  /// the line is not such a directive.
  static String? _partDirectiveOf(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('part ')) {
      return null;
    }
    final match = RegExp(
      r'''^part\s+(?:of\s+)?['"]([^'"]+)['"]\s*;''',
    ).firstMatch(trimmed);
    return match?.group(1);
  }

  static bool _pointsToRemoved(
    File source,
    String uri,
    String projectRoot,
    Set<String> removedAbsolute,
  ) {
    if (uri.startsWith('package:') ||
        uri.startsWith('dart:') ||
        uri.startsWith('/')) {
      return false;
    }
    final target = p.normalize(p.join(source.parent.path, uri));
    if (removedAbsolute.contains(target)) {
      return true;
    }
    // An orphan reference to a generated file that is already gone is also
    // cleaned, limited to the generated suffixes of the removed stack.
    final removedSuffixes = const [
      '.g.dart',
      '.mapper.dart',
      '.freezed.dart',
    ];
    if (!removedSuffixes.any(uri.endsWith)) {
      return false;
    }
    if (!target.startsWith(p.normalize(projectRoot))) {
      return false;
    }
    final relative = _relative(target, projectRoot);
    if (_inFombokGenerated(relative)) {
      return false;
    }
    return !File(target).existsSync();
  }
}
