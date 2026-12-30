import 'dart:io';

import 'package:fombok/src/cli/ansi_colors.dart';
import 'package:path/path.dart' as p;

/// Signature of the files under the generated folder before and after a
/// build. The map key is the project relative path and the value changes when
/// the file is created or modified.
typedef FombokWatchSnapshot = Map<String, String> Function();

/// Tells whether [path] in the project has [line], so the error summary can
/// prefer the diagnostic that points at the real saved file (a broken import
/// can also be reported under the dependent file with the same line number).
typedef FombokWatchErrorLocationCheck = bool Function(String path, int? line);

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

/// Formats the streaming output of `build_runner watch` for `fombok start`.
///
/// The first compilation is passed through as received, keeping the current
/// output and the status of the first build. After it, every rebuild prints a
/// short yellow line when it starts, a green summary listing the generated
/// files when it succeeds and one red line with file and line when the saved
/// file is broken. The watcher child stays alive on errors, and the next
/// rebuild produces the same messages again.
class FombokWatchFormatter {
  /// Creates the formatter that writes to [out] and [err].
  ///
  /// [colors] controls the ANSI sequences, [snapshot] reads the generated
  /// files before and after each rebuild and [isErrorLocation] optionally
  /// checks whether a diagnostic file and line exist in the project.
  FombokWatchFormatter({
    required StringSink out,
    required StringSink err,
    required FombokAnsi colors,
    required FombokWatchSnapshot snapshot,
    FombokWatchErrorLocationCheck? isErrorLocation,
  }) : _out = out,
       _err = err,
       _colors = colors,
       _snapshot = snapshot,
       _isErrorLocation = isErrorLocation;

  final StringSink _out;
  final StringSink _err;
  final FombokAnsi _colors;
  final FombokWatchSnapshot _snapshot;
  final FombokWatchErrorLocationCheck? _isErrorLocation;

  static final RegExp _startBuild = RegExp(r'^Starting build #\d+\.?$');
  static final RegExp _errorHeader = RegExp(
    r'^\s*E\s+.+\son\s+(.+?\.dart):\s*(.*)$',
  );
  static final RegExp _diagnostic = RegExp(r'^\s*(\d+):(\d+):\s*(.+)$');
  static final RegExp _directError = RegExp(
    r'^(.+?\.dart):(\d+):(\d+):\s*(?:Error:\s*)?(.+)$',
  );

  bool _initialDone = false;
  bool _buildActive = false;
  Map<String, String> _before = const <String, String>{};
  String? _currentErrorPath;
  final List<_WatchError> _errors = <_WatchError>[];
  String? _fallback;

  /// Consumes one line from the child standard output.
  void addStdoutLine(String rawLine) {
    final line = _stripCr(rawLine);
    if (!_initialDone) {
      _out.writeln(line);
      if (_isSuccess(line) || _isFailure(line)) {
        _initialDone = true;
      }
      return;
    }
    if (_startBuild.hasMatch(line.trim())) {
      _beginBuild();
      return;
    }
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (_parseErrorHeader(line)) {
      return;
    }
    if (_parseDiagnostic(line)) {
      return;
    }
    if (_parseDirectError(line)) {
      return;
    }
    if (_isSuccess(line)) {
      _finishSuccess();
      return;
    }
    if (_isFailure(line)) {
      _finishFailure();
      return;
    }
    _captureFallback(trimmed);
  }

  /// Consumes one line from the child standard error.
  void addStderrLine(String rawLine) {
    final line = _stripCr(rawLine);
    if (!_initialDone) {
      _err.writeln(line);
      return;
    }
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (_parseDirectError(line) || _parseDiagnostic(line)) {
      return;
    }
    _captureFallback(trimmed);
  }

  String _stripCr(String line) =>
      line.endsWith('\r') ? line.substring(0, line.length - 1) : line;

  bool _isSuccess(String line) =>
      line.trimLeft().startsWith('Built with build_runner');

  bool _isFailure(String line) =>
      line.trimLeft().startsWith('Failed to build with build_runner');

  void _beginBuild() {
    _buildActive = true;
    _before = _snapshot();
    _currentErrorPath = null;
    _errors.clear();
    _fallback = null;
    _out.writeln(_colors.yellow('Generating...'));
  }

  bool _parseErrorHeader(String line) {
    final match = _errorHeader.firstMatch(line);
    if (match == null) {
      return false;
    }
    _currentErrorPath = match.group(1);
    final inline = match.group(2)?.trim() ?? '';
    if (inline.isNotEmpty) {
      _recordError(_currentErrorPath, null, inline);
    }
    return true;
  }

  bool _parseDiagnostic(String line) {
    final match = _diagnostic.firstMatch(line);
    if (match == null) {
      return false;
    }
    final path = _currentErrorPath;
    _recordError(path, int.tryParse(match.group(1)!), match.group(3)!);
    return true;
  }

  bool _parseDirectError(String line) {
    final match = _directError.firstMatch(line.trim());
    if (match == null) {
      return false;
    }
    _recordError(
      match.group(1),
      int.tryParse(match.group(2)!),
      match.group(4)!,
    );
    return true;
  }

  void _recordError(String? path, int? line, String message) {
    final trimmed = message.trim();
    if (_errors.any(
      (error) =>
          error.path == path && error.line == line && error.message == trimmed,
    )) {
      return;
    }
    _errors.add(_WatchError(path: path, line: line, message: trimmed));
  }

  void _captureFallback(String line) {
    if (_fallback != null || line.startsWith('#')) {
      return;
    }
    if (line.contains('Error') ||
        line.contains('Exception') ||
        line.contains('error:')) {
      _fallback = line.length > 200 ? '${line.substring(0, 200)}...' : line;
    }
  }

  void _finishSuccess() {
    if (!_buildActive) {
      return;
    }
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
    _buildActive = false;
    _currentErrorPath = null;
  }

  void _finishFailure() {
    if (!_buildActive) {
      return;
    }
    final error = _selectError();
    if (error != null) {
      final at = error.path == null
          ? ''
          : error.line == null
          ? ' in ${error.path}'
          : ' in ${error.path}:${error.line}';
      _err.writeln(
        _colors.red('Error${at.isEmpty ? '' : at}: ${error.message}'),
      );
    } else {
      final fallback = _fallback ?? 'Build failed.';
      _err.writeln(_colors.red(fallback));
    }
    _buildActive = false;
    _currentErrorPath = null;
  }

  _WatchError? _selectError() {
    if (_errors.isEmpty) {
      return null;
    }
    final check = _isErrorLocation;
    if (check == null) {
      return _errors.first;
    }
    for (final error in _errors) {
      final path = error.path;
      if (path != null && check(path, error.line)) {
        return error;
      }
    }
    return _errors.first;
  }
}

class _WatchError {
  const _WatchError({
    required this.path,
    required this.line,
    required this.message,
  });

  final String? path;
  final int? line;
  final String message;
}
