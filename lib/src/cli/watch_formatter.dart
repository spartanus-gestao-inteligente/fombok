import 'dart:io';

import 'package:fombok/src/cli/ansi_colors.dart';
import 'package:fombok/src/config/fombok_build_diary.dart';
import 'package:path/path.dart' as p;

/// Signature of the files under the generated folder before and after a
/// build. The map key is the project relative path and the value changes when
/// the file is created or modified.
typedef FombokWatchSnapshot = Map<String, String> Function();

/// Reads the signatures of the files under [generatedFolder] of [projectRoot].
///
/// The key is the project relative path with forward slashes and the value is
/// the modification time in microseconds plus the size. Missing folders return
/// an empty map.
Map<String, String> fombokSnapshotGeneratedFiles({
  required String projectRoot,
  required String generatedFolder,
}) {
  final directory = Directory(p.join(projectRoot, generatedFolder));
  if (!directory.existsSync()) {
    return const <String, String>{};
  }
  final result = <String, String>{};
  for (final entity in directory.listSync(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File) {
      continue;
    }
    final stat = entity.statSync();
    final relative = p
        .relative(entity.path, from: projectRoot)
        .replaceAll('\\', '/');
    result[relative] = '${stat.modified.microsecondsSinceEpoch}:${stat.size}';
  }
  return result;
}

/// Renders the colored watcher messages of `fombok start` (decisions 0076
/// and 0084).
///
/// The formatter no longer parses build_runner text. Every build starts with
/// a yellow `Generating...` line. A zero exit code produces the green summary
/// from the generated folder snapshot: the list of changed files or
/// `No files changed.`. A non-zero exit code produces one red line from the
/// builder diary: `Error in file:line: message`, `Error: message` without a
/// location, or `Build failed.` when the diary is missing or empty.
class FombokWatchFormatter {
  /// Creates the formatter that writes to [out] and [err].
  ///
  /// [colors] controls the ANSI sequences and [snapshot] reads the generated
  /// files before and after each build.
  FombokWatchFormatter({
    required StringSink out,
    required StringSink err,
    required FombokAnsi colors,
    required FombokWatchSnapshot snapshot,
  }) : _out = out,
       _err = err,
       _colors = colors,
       _snapshot = snapshot;

  final StringSink _out;
  final StringSink _err;
  final FombokAnsi _colors;
  final FombokWatchSnapshot _snapshot;

  Map<String, String> _before = const <String, String>{};

  /// Takes the snapshot before the build and prints the yellow line.
  void beginBuild() {
    _before = _snapshot();
    _out.writeln(_colors.yellow('Generating...'));
  }

  /// Prints the result of a build that ended with [exitCode].
  void finishBuild({required int exitCode, FombokBuildDiary? diary}) {
    if (exitCode == 0) {
      _finishSuccess();
    } else {
      _finishFailure(diary);
    }
  }

  void _finishSuccess() {
    final after = _snapshot();
    final changed = <String>[];
    for (final entry in after.entries) {
      if (_before[entry.key] != entry.value) {
        changed.add(entry.key);
      }
    }
    changed.sort();
    if (changed.isEmpty) {
      _out.writeln(_colors.green('No files changed.'));
    } else {
      final count = changed.length;
      final label = count == 1 ? 'file' : 'files';
      _out.writeln(_colors.green('Generated $count $label:'));
      for (final path in changed) {
        _out.writeln(_colors.green('  $path'));
      }
    }
  }

  void _finishFailure(FombokBuildDiary? diary) {
    final errors = diary?.errors ?? const <FombokBuildDiaryError>[];
    FombokBuildDiaryError? error;
    for (final candidate in errors) {
      if (candidate.message.trim().isNotEmpty) {
        if (candidate.file != null) {
          error = candidate;
          break;
        }
        error ??= candidate;
      }
    }
    if (error == null) {
      _err.writeln(_colors.red('Build failed.'));
      return;
    }
    final file = error.file;
    final line = error.line;
    final at = file == null
        ? ''
        : line == null
        ? ' in $file'
        : ' in $file:$line';
    final message = error.message.trim();
    _err.writeln(_colors.red('Error$at: $message'));
  }
}
