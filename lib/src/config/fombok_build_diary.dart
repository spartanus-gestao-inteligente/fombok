/// Build diary written by the Fombok builders on failure (decision 0084).
///
/// The watcher wrapper of `fombok start` no longer parses build_runner console
/// text. When a build fails, the builders record the structured error here,
/// beside the discovery manifest of decision 0083, and the wrapper prints the
/// red line from this JSON.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Folder of the discovery manifest and the build diary under `.dart_tool`.
const String fombokDiaryFolder = '.dart_tool/fombok';

/// File name of the build diary.
const String fombokDiaryFileName = 'build-diary.json';

/// Project relative path of the build diary.
const String fombokDiaryPath = '$fombokDiaryFolder/$fombokDiaryFileName';

/// Schema version of the build diary. A reader refuses another version.
const int fombokDiaryVersion = 1;

/// One structured build error: a syntax diagnostic or a Fombok generation
/// error.
class FombokBuildDiaryError {
  const FombokBuildDiaryError({
    this.file,
    this.line,
    this.column,
    required this.message,
  });

  /// Project relative path of the broken file, when known.
  final String? file;

  /// One-based line number, when known.
  final int? line;

  /// One-based column number, when known.
  final int? column;

  /// Error message shown to the developer.
  final String message;

  Map<String, Object?> toJson() => <String, Object?>{
    if (file != null) 'file': file,
    if (line != null) 'line': line,
    if (column != null) 'column': column,
    'message': message,
  };

  /// Parses one error, or returns null when the JSON shape is invalid.
  static FombokBuildDiaryError? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      return null;
    }
    final message = value['message'];
    if (message is! String) {
      return null;
    }
    final file = value['file'];
    if (file != null && file is! String) {
      return null;
    }
    final line = value['line'];
    if (line != null && line is! int) {
      return null;
    }
    final column = value['column'];
    if (column != null && column is! int) {
      return null;
    }
    return FombokBuildDiaryError(
      file: file as String?,
      line: line as int?,
      column: column as int?,
      message: message,
    );
  }
}

/// The diary of one failed build. Successful builds do not write it.
class FombokBuildDiary {
  const FombokBuildDiary({
    required this.ok,
    required this.errors,
    this.version = fombokDiaryVersion,
  });

  /// Records a failed build with [errors].
  factory FombokBuildDiary.failure(
    Iterable<FombokBuildDiaryError> errors,
  ) => FombokBuildDiary(
    ok: false,
    errors: List<FombokBuildDiaryError>.unmodifiable(errors),
  );

  final int version;

  /// Whether the build succeeded. The builders only write `false`.
  final bool ok;

  final List<FombokBuildDiaryError> errors;

  /// The diary file of [projectRoot].
  static File fileIn(Directory projectRoot) => File(
    p.joinAll(<String>[
      projectRoot.path,
      '.dart_tool',
      'fombok',
      fombokDiaryFileName,
    ]),
  );

  /// Removes the previous diary before a new build, so a stale error never
  /// leaks into the next save.
  static void clear(Directory projectRoot) {
    final file = fileIn(projectRoot);
    if (!file.existsSync()) {
      return;
    }
    try {
      file.deleteSync();
    } on FileSystemException {
      // A missing or already removed diary is the normal case.
    }
  }

  /// Reads the diary of [projectRoot], or returns null when it is missing,
  /// unreadable, malformed or of another schema version.
  static FombokBuildDiary? read(Directory projectRoot) {
    final file = fileIn(projectRoot);
    if (!file.existsSync()) {
      return null;
    }
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      if (decoded['version'] != fombokDiaryVersion) {
        return null;
      }
      final ok = decoded['ok'];
      if (ok is! bool) {
        return null;
      }
      final rawErrors = decoded['errors'];
      if (rawErrors is! List) {
        return null;
      }
      final errors = <FombokBuildDiaryError>[];
      for (final raw in rawErrors) {
        final error = FombokBuildDiaryError.fromJson(raw);
        if (error == null) {
          return null;
        }
        errors.add(error);
      }
      return FombokBuildDiary(
        ok: ok,
        errors: List<FombokBuildDiaryError>.unmodifiable(errors),
      );
    } on Object {
      return null;
    }
  }

  /// The JSON text of this diary.
  String toJsonString() {
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert(<String, Object>{
          'version': version,
          'ok': ok,
          'errors': <Map<String, Object?>>[
            for (final error in errors) error.toJson(),
          ],
        })}\n';
  }

  /// Writes the diary of [projectRoot] atomically. Identical content is left
  /// untouched.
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
        '$fombokDiaryFileName.${pid}.${DateTime.now().microsecondsSinceEpoch}.tmp',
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
