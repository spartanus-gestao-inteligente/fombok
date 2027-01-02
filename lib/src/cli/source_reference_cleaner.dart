/// Cleans the source references to the libraries removed by the install
/// (decision 0061, extending 0060).
///
/// On `fombok start -g` the developer confirms the replacement of
/// `dart_mappable`, `retrofit` and `dio` by Fombok. After the generated
/// artifacts and part directives are cleaned, the Dart sources under `lib/`
/// still carry imports, annotations and Mappable mixins of the removed stack,
/// which would stop the project from compiling. This cleaner removes those
/// references:
///
/// - drops `package:dart_mappable` imports, the `@MappableClass`,
///   `@MappableEnum` and `@MappableValue` annotations (whole lines, including
///   multi-line arguments) and the `with XMappable` mixins from class headers,
///   keeping any other mixin of the same `with` clause;
/// - replaces `package:retrofit` imports with `package:fombok/fombok.dart`,
///   renames the legacy `@RestApi` annotation to `@FombokApi` and removes the
///   `parser: Parser.DartMappable` argument of `@FombokApi` (leaving
///   `@FombokApi()` when it was the only argument);
/// - reports, without rewriting, the files that still import `package:dio`,
///   because Fombok does not export Dio (decision 0006) and network code needs
///   a manual migration.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import '../util/safe_file_writer.dart';

/// What one source cleanup pass changed and what still needs manual work.
class FombokSourceCleanupResult {
  const FombokSourceCleanupResult({
    required this.cleanedFiles,
    required this.manualDioFiles,
  });

  /// Project relative source file to the reference changes done in it.
  final Map<String, List<String>> cleanedFiles;

  /// Project relative files that still import `package:dio` and need a manual
  /// migration, as the CLI reports them.
  final List<String> manualDioFiles;
}

/// Cleans the references to the replaced packages under `lib/`.
class FombokSourceCleaner {
  const FombokSourceCleaner._();

  static const String fombokGeneratedFolder = 'lib/fombok_generated';

  static final RegExp _importDirective = RegExp(
    r"""^[ \t]*import\s+['"]package:([^'"/]+)/[^'"]+['"][^;]*;[ \t]*(\r?\n|$)""",
    multiLine: true,
  );

  static const Set<String> _mappableAnnotations = {
    'MappableClass',
    'MappableEnum',
    'MappableValue',
  };

  /// Cleans [projectRoot], considering the packages in [removedPackages].
  static FombokSourceCleanupResult clean(
    Directory projectRoot, {
    required Set<String> removedPackages,
  }) {
    final cleaned = <String, List<String>>{};
    final lib = Directory(p.join(projectRoot.path, 'lib'));
    if (lib.existsSync()) {
      final files =
          lib
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))
              .map((file) => (file, _relative(file.path, projectRoot.path)))
              .toList()
            ..sort((a, b) => a.$2.compareTo(b.$2));
      for (final (file, relative) in files) {
        if (_inFombokGenerated(relative) || _isGeneratedFile(relative)) {
          continue;
        }
        var content = file.readAsStringSync();
        final changes = <String>[];
        if (removedPackages.contains('dart_mappable')) {
          content = _removePackageImports(
            content,
            package: 'dart_mappable',
            changes: changes,
          );
          content = _removeMappableAnnotations(content, changes);
          content = _removeMappableMixins(content, changes);
        }
        if (removedPackages.contains('retrofit')) {
          content = _replaceRetrofitImport(content, changes);
          content = _migrateRestApiAnnotations(content, changes);
        }
        if (changes.isNotEmpty) {
          FombokSafeFileWriter.writeString(
            projectRoot.path,
            file.path,
            content,
          );
          cleaned[relative] = List<String>.unmodifiable(changes);
        }
      }
    }

    var manual = <String>[];
    if (removedPackages.contains('dio')) {
      manual = _filesImporting(projectRoot, 'dio');
    }
    return FombokSourceCleanupResult(
      cleanedFiles: Map<String, List<String>>.unmodifiable(cleaned),
      manualDioFiles: List<String>.unmodifiable(manual),
    );
  }

  static String _relative(String path, String root) =>
      p.relative(path, from: root).replaceAll('\\', '/');

  static bool _inFombokGenerated(String relative) =>
      relative == fombokGeneratedFolder ||
      relative.startsWith('$fombokGeneratedFolder/') ||
      relative.split('/').contains('fombok_generated');

  static bool _isGeneratedFile(String relative) {
    final name = p.basename(relative);
    return name.endsWith('.g.dart') ||
        name.endsWith('.mapper.dart') ||
        name.endsWith('.freezed.dart') ||
        name.endsWith('.generated.dart') ||
        name.endsWith('.mocks.dart');
  }

  static void _addChange(List<String> changes, String change) {
    if (!changes.contains(change)) {
      changes.add(change);
    }
  }

  /// Removes every import directive of [package] and records the change.
  static String _removePackageImports(
    String content, {
    required String package,
    required List<String> changes,
  }) {
    var removed = false;
    final updated = content.replaceAllMapped(_importDirective, (match) {
      if (match.group(1) != package) {
        return match.group(0)!;
      }
      removed = true;
      return '';
    });
    if (removed) {
      _addChange(changes, 'removed import package:$package');
    }
    return updated;
  }

  /// Replaces the `package:retrofit` import by the Fombok entrypoint, or
  /// removes it when the file already imports Fombok.
  static String _replaceRetrofitImport(String content, List<String> changes) {
    final hasFombok = RegExp(
      r"""^[ \t]*import\s+['"]package:fombok/fombok\.dart['"]""",
      multiLine: true,
    ).hasMatch(content);
    var changed = false;
    final updated = content.replaceAllMapped(_importDirective, (match) {
      if (match.group(1) != 'retrofit') {
        return match.group(0)!;
      }
      changed = true;
      if (hasFombok) {
        return '';
      }
      final newline = match.group(2) ?? '';
      return "import 'package:fombok/fombok.dart';$newline";
    });
    if (changed) {
      _addChange(
        changes,
        hasFombok ? 'removed import package:retrofit' : 'replaced import package:retrofit with package:fombok/fombok.dart',
      );
    }
    return updated;
  }

  /// Removes whole lines of the `@Mappable*` annotations, including arguments
  /// spanning several lines, and keeps code that follows the annotation on the
  /// same line.
  static String _removeMappableAnnotations(
    String content,
    List<String> changes,
  ) {
    final lines = content.split('\n');
    final kept = <String>[];
    var removing = false;
    var depth = 0;
    for (final rawLine in lines) {
      final line = rawLine.endsWith('\r')
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;
      if (removing) {
        final scan = _scanAnnotationRemainder(line, 0, depth);
        depth = scan.depth;
        if (depth <= 0) {
          removing = false;
          final trailing = line.substring(scan.index).trim();
          if (trailing.isNotEmpty) {
            kept.add(trailing);
          }
        }
        continue;
      }
      final match = RegExp(r'^\s*@([A-Za-z_][A-Za-z0-9_]*)').firstMatch(line);
      if (match == null || !_mappableAnnotations.contains(match.group(1))) {
        kept.add(line);
        continue;
      }
      final name = match.group(1)!;
      _addChange(changes, 'removed @$name');
      var cursor = match.end;
      while (cursor < line.length && _isSpace(line.codeUnitAt(cursor))) {
        cursor++;
      }
      if (cursor >= line.length || line[cursor] != '(') {
        final trailing = line.substring(cursor).trim();
        if (trailing.isNotEmpty) {
          kept.add(trailing);
        }
        continue;
      }
      final scan = _scanAnnotationRemainder(line, cursor, 0);
      if (scan.depth > 0) {
        removing = true;
        depth = scan.depth;
      } else {
        final trailing = line.substring(scan.index).trim();
        if (trailing.isNotEmpty) {
          kept.add(trailing);
        }
      }
    }
    return kept.join('\n');
  }

  /// Walks [line] from [start] consuming parenthesis groups until depth
  /// returns to zero.
  static _AnnotationScan _scanAnnotationRemainder(
    String line,
    int start,
    int initialDepth,
  ) {
    var depth = initialDepth;
    var quote = 0;
    var escape = false;
    var index = start;
    for (; index < line.length; index++) {
      final unit = line.codeUnitAt(index);
      if (quote != 0) {
        if (escape) {
          escape = false;
        } else if (unit == 0x5C) {
          escape = true;
        } else if (unit == quote) {
          quote = 0;
        }
        continue;
      }
      if (unit == 0x27 || unit == 0x22) {
        quote = unit;
        continue;
      }
      if (unit == 0x28) {
        depth++;
      } else if (unit == 0x29) {
        depth--;
        if (depth <= 0) {
          index++;
          break;
        }
      }
    }
    return _AnnotationScan(depth: depth, index: index);
  }

  /// Removes `Xmappable` mixins from class `with` clauses, keeping the other
  /// mixins and the `extends` and `implements` parts untouched.
  static String _removeMappableMixins(String content, List<String> changes) {
    final headerPattern = RegExp(
      r'^[ \t]*(?:(?:abstract|sealed|base|final|interface|mixin)\s+)*class\s+'
      r'[A-Za-z_$][A-Za-z0-9_$]*(?:\s*<[^{;]*?>)?[^{;]*?(?=[{;])',
      multiLine: true,
    );
    final matches = headerPattern.allMatches(content).toList();
    if (matches.isEmpty) {
      return content;
    }
    var updated = content;
    for (final match in matches.reversed) {
      final header = match.group(0)!;
      final withMatch = RegExp(r'\bwith\b').firstMatch(header);
      if (withMatch == null) {
        continue;
      }
      final afterWith = header.substring(withMatch.end);
      final implementsMatch = RegExp(r'\bimplements\b').firstMatch(afterWith);
      final clause = implementsMatch == null
          ? afterWith
          : afterWith.substring(0, implementsMatch.start);
      final implementsPart = implementsMatch == null
          ? ''
          : afterWith.substring(implementsMatch.start);
      final items = _splitTopLevelCommas(clause);
      final kept = <String>[];
      final removed = <String>[];
      for (final item in items) {
        final trimmed = item.trim();
        if (trimmed.isEmpty) {
          continue;
        }
        if (_isMappableMixin(trimmed)) {
          removed.add(trimmed);
        } else {
          kept.add(trimmed);
        }
      }
      if (removed.isEmpty) {
        continue;
      }
      final prefix = header.substring(0, withMatch.start);
      final trailing = RegExp(r'\s+$').firstMatch(header)?.group(0) ?? '';
      final String rebuilt;
      if (kept.isEmpty) {
        rebuilt = implementsPart.trim().isEmpty
            ? prefix
            : '$prefix${implementsPart.trimLeft()}';
      } else {
        final mixins = kept.join(', ');
        rebuilt = implementsPart.trim().isEmpty
            ? '${prefix}with $mixins$trailing'
            : '${prefix}with $mixins ${implementsPart.trimLeft()}';
      }
      updated = updated.replaceRange(match.start, match.end, rebuilt);
      for (final name in removed) {
        _addChange(changes, 'removed with $name');
      }
    }
    return updated;
  }

  static bool _isMappableMixin(String item) {
    var base = item.trim();
    final genericStart = base.indexOf('<');
    if (genericStart >= 0) {
      base = base.substring(0, genericStart).trim();
    }
    return base == 'Mappable' || base.endsWith('Mappable');
  }

  /// Renames the legacy `@RestApi` annotation to `@FombokApi` and removes the
  /// `parser: Parser.DartMappable` argument of every `@FombokApi`, leaving `()`
  /// when no other argument remains.
  static String _migrateRestApiAnnotations(
    String content,
    List<String> changes,
  ) {
    final renamed = content.replaceAll(RegExp(r'@RestApi\b'), '@FombokApi');
    if (renamed != content) {
      _addChange(changes, 'renamed @RestApi to @FombokApi');
    }
    content = renamed;
    final output = StringBuffer();
    var index = 0;
    var removedAny = false;
    while (true) {
      final start = content.indexOf('@FombokApi', index);
      if (start == -1) {
        output.write(content.substring(index));
        break;
      }
      final afterName = start + '@FombokApi'.length;
      if (afterName < content.length &&
          _isIdentifierPart(content.codeUnitAt(afterName))) {
        output.write(content.substring(index, afterName));
        index = afterName;
        continue;
      }
      output.write(content.substring(index, afterName));
      var cursor = afterName;
      while (cursor < content.length && _isSpace(content.codeUnitAt(cursor))) {
        cursor++;
      }
      if (cursor >= content.length || content[cursor] != '(') {
        index = afterName;
        continue;
      }
      final close = _matchingParen(content, cursor);
      if (close == -1) {
        index = afterName;
        continue;
      }
      final argsText = content.substring(cursor + 1, close);
      final args = _splitTopLevelCommas(argsText);
      final kept = <String>[];
      var removed = false;
      for (final arg in args) {
        final trimmed = arg.trim();
        if (trimmed.isEmpty) {
          continue;
        }
        if (RegExp(r'^parser\s*:\s*Parser\.DartMappable$').hasMatch(trimmed)) {
          removed = true;
        } else {
          kept.add(trimmed);
        }
      }
      if (!removed) {
        index = afterName;
        continue;
      }
      removedAny = true;
      output.write(kept.isEmpty ? '()' : '(${kept.join(', ')})');
      index = close + 1;
    }
    if (removedAny) {
      _addChange(
        changes,
        'removed parser: Parser.DartMappable from @FombokApi',
      );
    }
    return output.toString();
  }

  static bool _isSpace(int unit) =>
      unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;

  static bool _isIdentifierPart(int unit) =>
      (unit >= 0x30 && unit <= 0x39) ||
      (unit >= 0x41 && unit <= 0x5A) ||
      (unit >= 0x61 && unit <= 0x7A) ||
      unit == 0x5F ||
      unit == 0x24;

  static int _matchingParen(String text, int openIndex) {
    var depth = 0;
    var quote = 0;
    var escape = false;
    for (var i = openIndex; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      if (quote != 0) {
        if (escape) {
          escape = false;
        } else if (unit == 0x5C) {
          escape = true;
        } else if (unit == quote) {
          quote = 0;
        }
        continue;
      }
      if (unit == 0x27 || unit == 0x22) {
        quote = unit;
        continue;
      }
      if (unit == 0x28) {
        depth++;
      } else if (unit == 0x29) {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return -1;
  }

  static List<String> _splitTopLevelCommas(String text) {
    final parts = <String>[];
    var start = 0;
    var paren = 0;
    var bracket = 0;
    var brace = 0;
    var angle = 0;
    var quote = 0;
    var escape = false;
    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      if (quote != 0) {
        if (escape) {
          escape = false;
        } else if (unit == 0x5C) {
          escape = true;
        } else if (unit == quote) {
          quote = 0;
        }
        continue;
      }
      if (unit == 0x27 || unit == 0x22) {
        quote = unit;
        continue;
      }
      if (unit == 0x28) {
        paren++;
      } else if (unit == 0x29) {
        paren--;
      } else if (unit == 0x5B) {
        bracket++;
      } else if (unit == 0x5D) {
        bracket--;
      } else if (unit == 0x7B) {
        brace++;
      } else if (unit == 0x7D) {
        brace--;
      } else if (unit == 0x3C) {
        angle++;
      } else if (unit == 0x3E) {
        if (angle > 0) {
          angle--;
        }
      } else if (unit == 0x2C &&
          paren == 0 &&
          bracket == 0 &&
          brace == 0 &&
          angle == 0) {
        parts.add(text.substring(start, i));
        start = i + 1;
      }
    }
    if (start <= text.length && (start < text.length || parts.isNotEmpty)) {
      parts.add(text.substring(start));
    }
    return parts;
  }

  static List<String> _filesImporting(Directory projectRoot, String package) {
    final found = <String>[];
    for (final folder in ['lib', 'test', 'bin', 'example']) {
      final directory = Directory(p.join(projectRoot.path, folder));
      if (!directory.existsSync()) {
        continue;
      }
      for (final entity in directory.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        final relative = _relative(entity.path, projectRoot.path);
        if (_inFombokGenerated(relative) || _isGeneratedFile(relative)) {
          continue;
        }
        final text = entity.readAsStringSync();
        if (text.contains("package:$package/")) {
          found.add(relative);
        }
      }
    }
    found.sort();
    return found;
  }
}

class _AnnotationScan {
  const _AnnotationScan({required this.depth, required this.index});

  final int depth;
  final int index;
}
