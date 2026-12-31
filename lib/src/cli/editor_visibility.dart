/// Writes and removes the editor hiding entries of `generated_files_visible`
/// (decision 0034): `files.exclude` in `.vscode/settings.json` and the
/// excluded folder entry in `.idea/`.
///
/// The switch controls only the editor entries, never generation. The edits
/// are idempotent and leave every other setting, comment and file untouched.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/fombok_config.dart';
import '../util/safe_file_writer.dart';

/// Outcome of one visibility pass.
class FombokEditorVisibilityResult {
  const FombokEditorVisibilityResult({
    required this.vscodeChanged,
    required this.ideaChanged,
  });

  final bool vscodeChanged;
  final bool ideaChanged;

  bool get changed => vscodeChanged || ideaChanged;
}

/// Applies `generated_files_visible` to the editor configuration of [root].
class FombokEditorVisibility {
  const FombokEditorVisibility._();

  static const String _vscodeSettingsPath = '.vscode/settings.json';

  static FombokEditorVisibilityResult apply(String root, FombokConfig config) {
    final folder = config.generate.folder.replaceAll('\\', '/');
    final hide = !config.generatedFilesVisible;
    final vscode = _applyVsCode(root, folder, hide);
    final idea = _applyIdea(root, folder, hide);
    return FombokEditorVisibilityResult(
      vscodeChanged: vscode,
      ideaChanged: idea,
    );
  }

  // ---------------------------------------------------------------- VS Code

  static bool _applyVsCode(String root, String folder, bool hide) {
    final file = p.join(root, _vscodeSettingsPath);
    if (!_exists(file)) {
      if (!hide) {
        return false;
      }
      _write(root, file, _vsCodeWithFolder(folder));
      return true;
    }
    final original = _read(file);
    final updated = _editVsCodeSettings(original, folder, hide);
    if (updated == null || updated == original) {
      return false;
    }
    _write(root, file, updated);
    return true;
  }

  static String _vsCodeWithFolder(String folder) {
    return '{\n'
        '  "files.exclude": {\n'
        '    ${jsonEncode(folder)}: true\n'
        '  }\n'
        '}\n';
  }

  /// Edits the JSONC text preserving comments, ordering and every other key.
  /// Returns null when the text cannot be read as a JSON object.
  static String? _editVsCodeSettings(String source, String folder, bool hide) {
    final tokens = _tokenize(source);
    if (tokens == null) {
      return null;
    }
    final rootOpen = tokens.indexWhere((t) => t.text == '{');
    if (rootOpen < 0) {
      return source.trim().isEmpty ? _vsCodeWithFolder(folder) : null;
    }
    final rootClose = _matching(tokens, rootOpen);
    if (rootClose < 0) {
      return null;
    }
    final exclude = _findMember(tokens, rootOpen, rootClose, 'files.exclude');
    if (exclude == null) {
      if (!hide) {
        return source;
      }
      return _insertMember(
        source,
        tokens,
        rootOpen,
        rootClose,
        jsonEncode('files.exclude'),
        '{ ${jsonEncode(folder)}: true }',
      );
    }
    final valueStart = exclude.valueStart;
    if (tokens[valueStart].text != '{') {
      return source;
    }
    final objClose = _matching(tokens, valueStart);
    if (objClose < 0) {
      return source;
    }
    final existing = _findMember(tokens, valueStart, objClose, folder);
    if (hide) {
      if (existing == null) {
        return _insertMember(
          source,
          tokens,
          valueStart,
          objClose,
          jsonEncode(folder),
          'true',
        );
      }
      return _replaceValue(source, tokens, existing, 'true');
    }
    if (existing == null) {
      return source;
    }
    return _removeMember(source, tokens, existing);
  }

  // ------------------------------------------------------------------- IDEA

  static bool _applyIdea(String root, String folder, bool hide) {
    final ideaDir = p.join(root, '.idea');
    final imls = _findImlFiles(root);
    var changed = false;
    if (imls.isEmpty) {
      if (!hide) {
        return false;
      }
      final projectName = _projectName(root);
      final iml = p.join(ideaDir, '$projectName.iml');
      final safeFolder = _escapeXml(folder);
      final content =
          '<module type="JAVA_MODULE" version="4">\n'
          '  <component name="NewModuleRootManager" inherit-compiler-output="true">\n'
          '    <exclude-output />\n'
          '    <content url="file://\$MODULE_DIR\$">\n'
          '      <excludeFolder url="file://\$MODULE_DIR\$/$safeFolder" />\n'
          '    </content>\n'
          '    <orderEntry type="inheritedJdk" />\n'
          '    <orderEntry type="sourceFolder" forTests="false" />\n'
          '  </component>\n'
          '</module>\n';
      _write(root, iml, content);
      _ensureModulesXml(root, projectName);
      return true;
    }
    for (final iml in imls) {
      final original = _read(iml);
      final updated = _editIml(original, folder, hide);
      if (updated != original) {
        _write(root, iml, updated);
        changed = true;
      }
    }
    return changed;
  }

  static List<String> _findImlFiles(String root) {
    final found = <String>[];
    final rootDir = _directory(root);
    if (rootDir == null) {
      return found;
    }
    for (final entity in rootDir.listSync(followLinks: false)) {
      if (entity.path.endsWith('.iml')) {
        found.add(entity.path);
      }
    }
    final ideaDir = _directory(p.join(root, '.idea'));
    if (ideaDir != null) {
      for (final entity in ideaDir.listSync(followLinks: false)) {
        if (entity.path.endsWith('.iml')) {
          found.add(entity.path);
        }
      }
    }
    found.sort();
    return found;
  }

  static void _ensureModulesXml(String root, String projectName) {
    final file = p.join(root, '.idea', 'modules.xml');
    final safeProjectName = _escapeXml(projectName);
    final moduleLine =
        '      <module fileurl="file://\$PROJECT_DIR\$/.idea/$safeProjectName.iml" '
        'filepath="\$PROJECT_DIR\$/.idea/$safeProjectName.iml" />';
    if (_exists(file)) {
      final text = _read(file);
      if (text.contains('$safeProjectName.iml')) {
        return;
      }
      if (text.contains('</modules>')) {
        _write(
          root,
          file,
          text.replaceFirst('</modules>', '$moduleLine\n    </modules>'),
        );
        return;
      }
    }
    _write(
      root,
      file,
      '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<project version="4">\n'
      '  <component name="ProjectModuleManager">\n'
      '    <modules>\n'
      '$moduleLine\n'
      '    </modules>\n'
      '  </component>\n'
      '</project>\n',
    );
  }

  static String _editIml(String source, String folder, bool hide) {
    final exclude =
        '<excludeFolder url="file://\$MODULE_DIR\$/${_escapeXml(folder)}" />';
    if (hide) {
      if (source.contains(exclude)) {
        return source;
      }
      final contentOpen = RegExp(r'<content url="file://\$MODULE_DIR\$"\s*/>');
      if (contentOpen.hasMatch(source)) {
        return source.replaceFirstMapped(contentOpen, (match) {
          return '<content url="file://\$MODULE_DIR\$">\n'
              '      $exclude\n'
              '    </content>';
        });
      }
      final closing = '</content>';
      if (source.contains(closing)) {
        final index = source.indexOf(closing);
        final lineStart = source.lastIndexOf('\n', index) + 1;
        final indent =
            RegExp(r'^\s*')
                .firstMatch(source.substring(lineStart, index))
                ?.group(0) ??
            '    ';
        final insertAt = lineStart;
        return '${source.substring(0, insertAt)}'
            '$indent  $exclude\n'
            '${source.substring(insertAt)}';
      }
      if (source.contains('</module>')) {
        final insertAt = source.indexOf('</module>');
        return '${source.substring(0, insertAt)}'
            '  <content url="file://\$MODULE_DIR\$">\n'
            '    $exclude\n'
            '  </content>\n'
            '${source.substring(insertAt)}';
      }
      return source;
    }
    final line = RegExp('[ \t]*' + RegExp.escape(exclude) + r'[ \t]*\r?\n?');
    return source.replaceAll(line, '');
  }

  static String _escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _projectName(String root) {
    final pubspec = p.join(root, 'pubspec.yaml');
    if (_exists(pubspec)) {
      final match = RegExp(
        r'^name:\s*([A-Za-z_][A-Za-z0-9_]*)',
        multiLine: true,
      ).firstMatch(_read(pubspec));
      if (match != null) {
        return match.group(1)!;
      }
    }
    return p.basename(root);
  }

  // --------------------------------------------------------------- JSONC

  static List<_JsonToken>? _tokenize(String source) {
    final tokens = <_JsonToken>[];
    var i = 0;
    while (i < source.length) {
      final char = source[i];
      if (char == ' ' || char == '\t' || char == '\n' || char == '\r') {
        i++;
        continue;
      }
      if (char == '/' && i + 1 < source.length) {
        final next = source[i + 1];
        if (next == '/') {
          i += 2;
          while (i < source.length && source[i] != '\n') {
            i++;
          }
          continue;
        }
        if (next == '*') {
          i += 2;
          while (i + 1 < source.length &&
              !(source[i] == '*' && source[i + 1] == '/')) {
            i++;
          }
          i += 2;
          continue;
        }
      }
      if (char == '"') {
        final start = i;
        i++;
        var closed = false;
        while (i < source.length) {
          final current = source[i];
          if (current == r'\') {
            i += 2;
            continue;
          }
          if (current == '"') {
            i++;
            closed = true;
            break;
          }
          i++;
        }
        if (!closed) {
          return null;
        }
        tokens.add(_JsonToken('string', source.substring(start, i), start, i));
        continue;
      }
      if ('{}[]:,'.contains(char)) {
        tokens.add(_JsonToken(char, char, i, i + 1));
        i++;
        continue;
      }
      final start = i;
      while (i < source.length && !' \t\n\r{}[]:,"'.contains(source[i])) {
        if (source[i] == '/' &&
            i + 1 < source.length &&
            (source[i + 1] == '/' || source[i + 1] == '*')) {
          break;
        }
        i++;
      }
      if (i == start) {
        i++;
        continue;
      }
      tokens.add(_JsonToken('literal', source.substring(start, i), start, i));
    }
    return tokens;
  }

  static int _matching(List<_JsonToken> tokens, int openIndex) {
    final open = tokens[openIndex].text;
    final close = open == '{'
        ? '}'
        : open == '['
        ? ']'
        : null;
    if (close == null) {
      return -1;
    }
    var depth = 0;
    for (var i = openIndex; i < tokens.length; i++) {
      final text = tokens[i].text;
      if (tokens[i].kind == '{' || tokens[i].kind == '[') {
        depth++;
      } else if (text == close) {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return -1;
  }

  static _JsonProperty? _findMember(
    List<_JsonToken> tokens,
    int openIndex,
    int closeIndex,
    String key,
  ) {
    var i = openIndex + 1;
    while (i < closeIndex) {
      if (tokens[i].kind != 'string') {
        i++;
        continue;
      }
      final name = _decodeString(tokens[i].text);
      if (name == null || i + 1 >= closeIndex || tokens[i + 1].text != ':') {
        i++;
        continue;
      }
      var valueEnd = i + 2;
      var depth = 0;
      while (valueEnd < closeIndex) {
        final token = tokens[valueEnd];
        if (token.kind == '{' || token.kind == '[') {
          depth++;
        } else if (token.kind == '}' || token.kind == ']') {
          depth--;
        } else if (token.kind == ',' && depth == 0) {
          break;
        }
        valueEnd++;
      }
      if (name == key) {
        return _JsonProperty(
          keyStart: tokens[i].start,
          valueStart: i + 2,
          valueEnd: valueEnd,
          memberEnd: tokens[valueEnd - 1].end,
        );
      }
      i = valueEnd + 1;
    }
    return null;
  }

  static String? _decodeString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is String ? decoded : null;
    } on FormatException {
      if (raw.length >= 2) {
        return raw.substring(1, raw.length - 1);
      }
      return null;
    }
  }

  static String? _replaceValue(
    String source,
    List<_JsonToken> tokens,
    _JsonProperty property,
    String value,
  ) {
    final start = tokens[property.valueStart].start;
    final end = tokens[property.valueEnd - 1].end;
    return source.replaceRange(start, end, value);
  }

  static String? _removeMember(
    String source,
    List<_JsonToken> tokens,
    _JsonProperty property,
  ) {
    var start = property.keyStart;
    var end = property.memberEnd;
    // Absorb the following comma when there is one.
    var next = property.valueEnd;
    if (next < tokens.length && tokens[next].kind == ',') {
      end = tokens[next].end;
    } else {
      // Otherwise absorb the preceding comma.
      var previous = 0;
      for (var i = 0; i < tokens.length; i++) {
        if (tokens[i].end <= property.keyStart) {
          previous = i;
        } else {
          break;
        }
      }
      if (tokens.isNotEmpty &&
          previous < tokens.length &&
          tokens[previous].kind == ',') {
        start = tokens[previous].start;
      }
    }
    return source.replaceRange(start, end, '');
  }

  static String? _insertMember(
    String source,
    List<_JsonToken> tokens,
    int openIndex,
    int closeIndex,
    String keyLiteral,
    String valueLiteral,
  ) {
    final hasMembers = _hasMembers(tokens, openIndex, closeIndex);
    final openEnd = tokens[openIndex].end;
    final closeStart = tokens[closeIndex].start;
    // Determine indentation from the line of the opening brace.
    final lineStart =
        source.lastIndexOf('\n', openIndex < 0 ? 0 : tokens[openIndex].start) +
        1;
    final openLinePrefix = source.substring(lineStart, tokens[openIndex].start);
    final baseIndent = RegExp(r'^\s*').firstMatch(openLinePrefix)!.group(0)!;
    final memberIndent = '$baseIndent  ';
    if (!hasMembers) {
      final insertAt = openEnd;
      return '${source.substring(0, insertAt)}\n'
          '$memberIndent$keyLiteral: $valueLiteral\n'
          '$baseIndent${source.substring(closeStart)}';
    }
    // Insert after the last member, with a comma, before trailing comments.
    var lastEnd = closeStart;
    var i = closeIndex - 1;
    while (i > openIndex) {
      if (tokens[i].kind != ',') {
        lastEnd = tokens[i].end;
        break;
      }
      i--;
    }
    return '${source.substring(0, lastEnd)},\n'
        '$memberIndent$keyLiteral: $valueLiteral'
        '${source.substring(lastEnd)}';
  }

  static bool _hasMembers(
    List<_JsonToken> tokens,
    int openIndex,
    int closeIndex,
  ) {
    for (var i = openIndex + 1; i < closeIndex; i++) {
      if (tokens[i].kind != ',') {
        return true;
      }
    }
    return false;
  }

  // ------------------------------------------------------------- file I/O

  static bool _exists(String path) => File(path).existsSync();

  static String _read(String path) => File(path).readAsStringSync();

  static void _write(String root, String path, String content) {
    FombokSafeFileWriter.writeString(root, path, content);
  }

  static Directory? _directory(String path) {
    final directory = Directory(path);
    return directory.existsSync() ? directory : null;
  }
}

class _JsonProperty {
  const _JsonProperty({
    required this.keyStart,
    required this.valueStart,
    required this.valueEnd,
    required this.memberEnd,
  });

  final int keyStart;
  final int valueStart;
  final int valueEnd;
  final int memberEnd;
}

class _JsonToken {
  const _JsonToken(this.kind, this.text, this.start, this.end);

  final String kind;
  final String text;
  final int start;
  final int end;
}
