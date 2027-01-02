/// Edits `pubspec.yaml` as text, keeping comments and layout.
///
/// The install of decision 0045 removes `dart_mappable`, `retrofit` and `dio`
/// and their builders `dart_mappable_builder` and `retrofit_generator`
/// (regardless of version and section, decision 0060) and adds `fombok`.
/// Rewriting the whole file would drop the developer's comments, so the edit
/// works line by line and only touches the entries it names.
library;

/// The three runtime packages that cannot coexist with Fombok (decision 0017).
const List<String> fombokReplacedPackages = [
  'dart_mappable',
  'retrofit',
  'dio',
];

/// The dev dependencies of the replaced libraries (decision 0060). The
/// install removes them too and keeps `build_runner`, which Fombok uses.
const List<String> fombokReplacedDevPackages = [
  'dart_mappable_builder',
  'retrofit_generator',
];

/// Every package the install removes: the three runtime packages plus the
/// two builders (decisions 0017 and 0060).
const List<String> fombokReplacedAllPackages = [
  ...fombokReplacedPackages,
  ...fombokReplacedDevPackages,
];

/// Name of the package itself.
const String fombokPackageName = 'fombok';

/// The version of this build, written into pubspec.yaml by the install.
const String fombokPackageVersion = '1.0.0';

const _dependencySections = {
  'dependencies',
  'dev_dependencies',
  'dependency_overrides',
};

/// Result of a pubspec edit: the new text and the packages that were removed.
class PubspecEditResult {
  const PubspecEditResult(this.content, this.removed, this.added);

  final String content;
  final List<String> removed;
  final bool added;
}

/// Line based reader and editor of the dependency sections of a pubspec.
class PubspecEditor {
  PubspecEditor._(this._lines);

  final List<String> _lines;

  factory PubspecEditor.parse(String content) =>
      PubspecEditor._(content.split('\n'));

  String get content => _lines.join('\n');

  /// The dependency section a top-level line opens, or null.
  static String? _sectionOf(String line) {
    if (line.isEmpty || line.startsWith(' ') || line.startsWith('\t')) {
      return null;
    }
    if (line.startsWith('#')) {
      return null;
    }
    final match = RegExp(r'^([a-zA-Z_][\w]*)\s*:').firstMatch(line);
    if (match == null) {
      return null;
    }
    final name = match.group(1)!;
    return _dependencySections.contains(name) ? name : '';
  }

  /// Package names that appear in `dependencies`, `dev_dependencies` or
  /// `dependency_overrides`, regardless of version.
  ///
  /// Only the entries at the indentation of the section count; a nested key
  /// such as `sdk:` or `version:` is part of an entry, not a package name.
  Set<String> packagesIn(Iterable<String> sections) {
    final wanted = sections.toSet();
    final found = <String>{};
    String? section;
    var entryIndent = -1;
    for (final line in _lines) {
      final opened = _sectionOf(line);
      if (opened != null) {
        section = opened;
        entryIndent = -1;
        continue;
      }
      if (section == null || !wanted.contains(section)) {
        continue;
      }
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) {
        continue;
      }
      final indent = _indentOf(line);
      if (indent == 0) {
        continue;
      }
      if (entryIndent < 0) {
        entryIndent = indent;
      }
      if (indent != entryIndent) {
        continue;
      }
      final match = RegExp(r'^\s+([a-zA-Z_][\w]*)\s*:').firstMatch(line);
      if (match != null) {
        found.add(match.group(1)!);
      }
    }
    return found;
  }

  /// Every package name that appears in any dependency section.
  Set<String> get allPackages => packagesIn(_dependencySections);

  /// Removes [names] from every dependency section and adds `fombok` to
  /// `dependencies` when it is not already there.
  PubspecEditResult replaceWithFombok({
    required Iterable<String> names,
    required String constraint,
  }) {
    final targets = names.toSet();
    final removed = <String>[];
    final kept = <String>[];

    String? section;
    var skippingEntryIndent = -1;

    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      final opened = _sectionOf(line);
      if (opened != null) {
        section = opened;
        skippingEntryIndent = -1;
        kept.add(line);
        continue;
      }
      final indent = _indentOf(line);
      if (skippingEntryIndent >= 0) {
        if (line.trim().isEmpty || indent > skippingEntryIndent) {
          // Continuation lines of the removed entry (a nested map or a list).
          continue;
        }
        skippingEntryIndent = -1;
      }
      if (section != null &&
          _dependencySections.contains(section) &&
          indent > 0) {
        final match = RegExp(r'^\s+([a-zA-Z_][\w]*)\s*:').firstMatch(line);
        if (match != null && targets.contains(match.group(1))) {
          removed.add(match.group(1)!);
          skippingEntryIndent = indent;
          continue;
        }
      }
      kept.add(line);
    }

    final editor = PubspecEditor._(kept);
    final added = !editor.allPackages.contains(fombokPackageName);
    if (added) {
      editor._insertDependency(fombokPackageName, constraint);
    }
    return PubspecEditResult(editor.content, removed, added);
  }

  /// Whether [name] appears in a specific dependency section.
  bool hasIn(String sectionName, String name) =>
      packagesIn({sectionName}).contains(name);

  /// Ensures `dev_dependencies` carries [name] with [constraint].
  ///
  /// Returns the new content and whether the file changed. A package already
  /// present in `dev_dependencies` is kept as the developer wrote it; the
  /// method is idempotent.
  ({String content, bool changed}) ensureDevDependency(
    String name,
    String constraint,
  ) {
    if (hasIn('dev_dependencies', name)) {
      return (content: content, changed: false);
    }
    final lines = List<String>.from(_lines);
    final editor = PubspecEditor._(lines);
    editor._insertInSection('dev_dependencies', '  $name: $constraint');
    return (content: editor.content, changed: true);
  }

  void _insertInSection(String sectionName, String entry) {
    var sectionLine = -1;
    for (var i = 0; i < _lines.length; i++) {
      if (_sectionOf(_lines[i]) == sectionName) {
        sectionLine = i;
        break;
      }
    }
    if (sectionLine < 0) {
      if (_lines.isNotEmpty && _lines.last.isNotEmpty) {
        _lines.add('');
      }
      _lines
        ..add('$sectionName:')
        ..add(entry);
      return;
    }
    var insertAt = sectionLine + 1;
    for (var i = sectionLine + 1; i < _lines.length; i++) {
      final line = _lines[i];
      if (_sectionOf(line) != null) {
        break;
      }
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) {
        continue;
      }
      if (_indentOf(line) > 0) {
        insertAt = i + 1;
      }
    }
    _lines.insert(insertAt, entry);
  }

  void _insertDependency(String name, String constraint) {
    final entry = '  $name: $constraint';
    var sectionLine = -1;
    for (var i = 0; i < _lines.length; i++) {
      if (_sectionOf(_lines[i]) == 'dependencies') {
        sectionLine = i;
        break;
      }
    }
    if (sectionLine < 0) {
      if (_lines.isNotEmpty && _lines.last.isNotEmpty) {
        _lines.add('');
      }
      _lines
        ..add('dependencies:')
        ..add(entry);
      return;
    }
    var insertAt = sectionLine + 1;
    for (var i = sectionLine + 1; i < _lines.length; i++) {
      final line = _lines[i];
      if (_sectionOf(line) != null) {
        break;
      }
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) {
        continue;
      }
      if (_indentOf(line) > 0) {
        insertAt = i + 1;
      }
    }
    _lines.insert(insertAt, entry);
  }

  static int _indentOf(String line) {
    var count = 0;
    for (final rune in line.runes) {
      if (rune == 0x20) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }
}
