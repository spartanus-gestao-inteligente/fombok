/// Light fallback discovery when the builder manifest does not exist yet
/// (decision 0083).
///
/// This scanner never imports the analyzer. It reads each candidate source as
/// text and recognises public classes, public enums and `@FombokApi` clients
/// with conservative rules. It is only used on the first `fombok start` of a
/// project that has not generated with the new Fombok yet; the next build
/// writes `.dart_tool/fombok/discovered.json` and the manifest takes over.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'fombok_config.dart';
import 'fombok_project_config.dart';

/// Text based discovery used when the manifest is missing or unreadable.
class FombokLightDiscovery {
  const FombokLightDiscovery._();

  /// Scans `lib/` of [projectRoot] and returns the files that look like
  /// eligible models, sorted.
  static List<String> discover(Directory projectRoot, FombokConfig config) {
    final lib = Directory(p.join(projectRoot.path, 'lib'));
    if (!lib.existsSync()) {
      return const <String>[];
    }
    final found = <String>[];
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
      final String source;
      try {
        source = entity.readAsStringSync();
      } on FileSystemException {
        continue;
      }
      if (isLikelyEligibleSource(source)) {
        found.add(relative);
      }
    }
    found.sort();
    return found;
  }

  /// Whether [source] looks like it declares a public model class, a public
  /// enum or a public `@FombokApi` client.
  static bool isLikelyEligibleSource(String source) {
    final clean = _stripCommentsAndStrings(source);
    if (_hasEligibleEnum(clean)) {
      return true;
    }
    return _hasEligibleClass(clean);
  }

  static final RegExp _enumPattern = RegExp(
    r'\benum\s+([A-Za-z_$][A-Za-z0-9_$]*)',
  );

  static final RegExp _classPattern = RegExp(
    r'\b((?:(?:abstract|base|final|interface|mixin|sealed)\s+)*)class\s+([A-Za-z_$][A-Za-z0-9_$]*)',
  );

  static bool _hasEligibleEnum(String source) {
    for (final match in _enumPattern.allMatches(source)) {
      if (!match.group(1)!.startsWith('_')) {
        return true;
      }
    }
    return false;
  }

  static bool _hasEligibleClass(String source) {
    final hasApiAnnotation = RegExp(r'@FombokApi\b').hasMatch(source);
    for (final match in _classPattern.allMatches(source)) {
      final modifiers = match.group(1) ?? '';
      final name = match.group(2)!;
      if (name.startsWith('_')) {
        continue;
      }
      if (modifiers.contains('abstract') ||
          modifiers.contains('mixin') ||
          modifiers.contains('sealed') ||
          modifiers.contains('interface')) {
        if (hasApiAnnotation) {
          return true;
        }
        continue;
      }
      final brace = source.indexOf('{', match.end);
      final semicolon = source.indexOf(';', match.end);
      if (brace < 0 || (semicolon >= 0 && semicolon < brace)) {
        continue;
      }
      final header = source.substring(match.end, brace);
      if (_hasUiSupertype(header)) {
        continue;
      }
      if (hasApiAnnotation) {
        return true;
      }
      final body = _classBody(source, brace);
      if (body == null) {
        continue;
      }
      if (_hasPublicConstructor(body, name) &&
          _hasPublicFieldOrGetter(body)) {
        return true;
      }
    }
    return false;
  }

  static bool _hasUiSupertype(String header) {
    final clauses = <String>[];
    final clausePattern = RegExp(
      r'\b(?:extends|with|implements)\b([^{]*?)(?=\b(?:extends|with|implements)\b|$)',
      dotAll: true,
    );
    for (final match in clausePattern.allMatches(header)) {
      clauses.add(match.group(1)!);
    }
    if (clauses.isEmpty) {
      return false;
    }
    final identifier = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
    for (final clause in clauses) {
      for (final token in identifier.allMatches(clause)) {
        final value = token.group(0)!;
        if (value == 'Widget' ||
            value == 'State' ||
            value == 'ChangeNotifier' ||
            value.endsWith('Widget') ||
            value.endsWith('State') ||
            value.endsWith('ChangeNotifier')) {
          return true;
        }
      }
    }
    return false;
  }

  static String? _classBody(String source, int openBrace) {
    var depth = 0;
    for (var i = openBrace; i < source.length; i++) {
      final char = source.codeUnitAt(i);
      if (char == 0x7B) {
        depth++;
      } else if (char == 0x7D) {
        depth--;
        if (depth == 0) {
          return source.substring(openBrace + 1, i);
        }
      }
    }
    return null;
  }

  static bool _hasPublicConstructor(String body, String className) {
    final pattern = RegExp(
      '(?:^|[^A-Za-z0-9_\$])(?:(factory)\\s+)?'
      '${RegExp.escape(className)}\\s*'
      r'(?:\.\s*([A-Za-z_$][A-Za-z0-9_$]*))?\s*\(',
    );
    var hasAny = false;
    for (final match in pattern.allMatches(body)) {
      if (match.group(1) != null) {
        continue;
      }
      hasAny = true;
      final named = match.group(2);
      if (named == null || !named.startsWith('_')) {
        return true;
      }
    }
    return !hasAny;
  }

  static final RegExp _getterPattern = RegExp(
    r'\bget\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*(?:=>|\{)',
  );

  static final RegExp _fieldPattern = RegExp(
    r'(?:^|[;{}])\s*((?:(?:static|final|const|late|covariant|external|abstract)\s+)*)'
    r'[A-Za-z_$][A-Za-z0-9_$<>?,\s.]*\s+'
    r'([A-Za-z_$][A-Za-z0-9_$]*)\s*(?:=|;)',
  );

  static final RegExp _annotationPattern = RegExp(
    r'@[A-Za-z_$][A-Za-z0-9_$.]*(?:\s*\([^)]*\))?',
  );

  static bool _hasPublicFieldOrGetter(String body) {
    // Annotations sit between the separators and the field, so removing them
    // lets an annotated field count like any other field.
    final tidy = body.replaceAll(_annotationPattern, ' ');
    for (final match in _getterPattern.allMatches(tidy)) {
      if (!match.group(1)!.startsWith('_')) {
        return true;
      }
    }
    for (final match in _fieldPattern.allMatches(tidy)) {
      final modifiers = match.group(1) ?? '';
      if (modifiers.contains('static')) {
        continue;
      }
      final name = match.group(2)!;
      if (!name.startsWith('_')) {
        return true;
      }
    }
    return false;
  }

  /// Replaces comments and string literals with spaces, keeping newlines, so
  /// declaration keywords inside them never count.
  static String _stripCommentsAndStrings(String source) {
    final buffer = StringBuffer();
    final length = source.length;
    var i = 0;
    while (i < length) {
      final char = source[i];
      if (char == '/' && i + 1 < length && source[i + 1] == '/') {
        while (i < length && source[i] != '\n') {
          i++;
        }
        continue;
      }
      if (char == '/' && i + 1 < length && source[i + 1] == '*') {
        i += 2;
        while (i + 1 < length) {
          if (source[i] == '*' && source[i + 1] == '/') {
            i += 2;
            break;
          }
          if (source[i] == '\n') {
            buffer.write('\n');
          }
          i++;
        }
        if (i >= length) {
          break;
        }
        continue;
      }
      if (char == "'" || char == '"') {
        final triple =
            i + 2 < length && source[i + 1] == char && source[i + 2] == char;
        final quote = triple ? char * 3 : char;
        i += quote.length;
        while (i < length) {
          if (!triple && source[i] == '\\' && i + 1 < length) {
            i += 2;
            continue;
          }
          if (source.startsWith(quote, i)) {
            i += quote.length;
            break;
          }
          if (source[i] == '\n') {
            buffer.write('\n');
          }
          i++;
        }
        buffer.write(' ');
        continue;
      }
      buffer.write(char);
      i++;
    }
    return buffer.toString();
  }
}
