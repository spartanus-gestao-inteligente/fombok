/// Reads `fombok.yaml` into [FombokConfig] (decisions 0043 and 0060).
///
/// The schema is closed and small. An unknown key, an unknown casing or a
/// path outside `lib/` is a readable error that names the file and the key,
/// never a silent default.
library;

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'fombok_config.dart';
import 'fombok_config_exception.dart';

/// Parses the text of `fombok.yaml`.
class FombokConfigParser {
  const FombokConfigParser._();

  static const _rootKeys = {
    'version',
    'classes',
    'exclude',
    'generate',
    'generated_files_visible',
  };
  static const _classKeys = {
    'path',
    'yes',
    'caseStyle',
    'override',
    'serializers',
  };
  static const _generateKeys = {'folder', 'mix', 'client', 'translations'};

  static FombokConfig parse(
    String source, {
    String sourceName = 'fombok.yaml',
  }) {
    final dynamic root;
    try {
      root = loadYaml(source);
    } on YamlException catch (error) {
      throw FombokConfigException('$sourceName: the YAML is not valid: $error');
    }
    if (root == null) {
      throw const FombokConfigException(
        'fombok.yaml is empty. It needs at least "version: 1". '
        'Run "fombok start -g" to recreate the template.',
      );
    }
    if (root is! Map) {
      throw FombokConfigException(
        '$sourceName: the root must be a map with the keys version, classes, '
        'exclude, generate and generated_files_visible.',
      );
    }
    _rejectUnknownKeys(root, _rootKeys, '$sourceName (root)');

    final rawVersion = root['version'];
    if (rawVersion == null) {
      throw FombokConfigException(
        '$sourceName: the key "version" is required. This Fombok understands '
        'version ${FombokConfig.supportedVersion}.',
      );
    }
    if (rawVersion is! int) {
      throw FombokConfigException(
        '$sourceName: "version" must be a whole number, found "$rawVersion".',
      );
    }
    if (rawVersion != FombokConfig.supportedVersion) {
      throw FombokConfigException(
        '$sourceName: version $rawVersion is not supported. This Fombok '
        'understands version ${FombokConfig.supportedVersion}.',
      );
    }

    final classes = _parseClasses(root['classes'], sourceName);
    final exclude = _parseExclude(root['exclude'], sourceName);
    final generate = _parseGenerate(root['generate'], sourceName);
    final visible = root['generated_files_visible'];

    return FombokConfig(
      version: rawVersion,
      classes: classes,
      exclude: exclude,
      generate: generate,
      generatedFilesVisible: _boolean(
        visible,
        'generated_files_visible',
        sourceName,
        fallback: false,
      ),
    );
  }

  static List<FombokClassEntry> _parseClasses(dynamic value, String name) {
    if (value == null) {
      return const [];
    }
    if (value is! List) {
      throw FombokConfigException(
        '$name: "classes" must be a list of entries.',
      );
    }
    final entries = <FombokClassEntry>[];
    final seen = <String>{};
    for (var i = 0; i < value.length; i++) {
      final raw = value[i];
      final where = '$name: classes[$i]';
      if (raw is! Map) {
        throw FombokConfigException('$where must be a map.');
      }
      _rejectUnknownKeys(raw, _classKeys, where);
      if (raw['yes'] != null && raw['yes'] is! bool) {
        throw FombokConfigException(
          '$name: "$where.yes" must be true or false, found "${raw['yes']}".',
        );
      }
      final path = _dartPath(raw['path'], '$where.path', name);
      if (!seen.add(path)) {
        throw FombokConfigException(
          '$name: "$path" is listed in classes more than once. Keep one entry '
          'per file.',
        );
      }
      entries.add(
        FombokClassEntry(
          path: path,
          // `yes` is accepted for compatibility with files written before
          // decision 0060 and ignored: generation is automatic now.
          caseStyle: _caseStyle(raw['caseStyle'], '$where.caseStyle', name),
          override: _stringMap(raw['override'], '$where.override', name),
          serializers: _serializers(
            raw['serializers'],
            '$where.serializers',
            name,
          ),
        ),
      );
    }
    return entries;
  }

  static List<String> _parseExclude(dynamic value, String name) {
    if (value == null) {
      return const [];
    }
    if (value is! List) {
      throw FombokConfigException(
        '$name: "exclude" must be a list of file or folder paths.',
      );
    }
    return [
      for (var i = 0; i < value.length; i++)
        _excludePath(value[i], '$name: exclude[$i]', name),
    ];
  }

  static FombokGenerateSection _parseGenerate(dynamic value, String name) {
    if (value == null) {
      return const FombokGenerateSection();
    }
    if (value is! Map) {
      throw FombokConfigException('$name: "generate" must be a map.');
    }
    _rejectUnknownKeys(value, _generateKeys, '$name: generate');
    final folder = _generateFolder(value['folder'], name);
    return FombokGenerateSection(
      folder: folder,
      mix: _boolean(value['mix'], '$name: generate.mix', name, fallback: false),
      client: _boolean(
        value['client'],
        '$name: generate.client',
        name,
        fallback: true,
      ),
      translations: _boolean(
        value['translations'],
        '$name: generate.translations',
        name,
        fallback: false,
      ),
    );
  }

  /// The output folder of `generate.folder`, validated with the same rule as
  /// the model paths of decision 0034: relative to the project root, no `..`
  /// segment, normalized, and inside `lib/`.
  static String _generateFolder(dynamic value, String name) {
    if (value == null) {
      return FombokGenerateSection.defaultFolder;
    }
    if (value is! String || value.trim().isEmpty) {
      throw FombokConfigException(
        '$name: generate.folder must be a path, found "$value".',
      );
    }
    final raw = value.replaceAll('\\', '/').trim();
    final folderPath = p.posix.normalize(FombokConfig.normalisePath(raw));
    if (raw.contains('..') ||
        folderPath.contains('..') ||
        folderPath.startsWith('/')) {
      throw FombokConfigException(
        '$name: generate.folder "$raw" must be relative to the project root '
        'and stay inside lib/.',
      );
    }
    if (!folderPath.startsWith('lib/')) {
      throw FombokConfigException(
        '$name: generate.folder "$folderPath" must live under lib/, so the '
        'generated code is importable with a package: URI.',
      );
    }
    if (!RegExp(r'^[A-Za-z0-9_./-]+$').hasMatch(folderPath)) {
      throw FombokConfigException(
        '$name: generate.folder "$folderPath" may only contain letters, '
        'digits, underscore, dot, slash and hyphen.',
      );
    }
    return folderPath;
  }

  /// A path of `exclude`: either a `.dart` file or a folder under `lib/`
  /// (decision 0060).
  static String _excludePath(dynamic value, String where, String name) {
    if (value is! String || value.trim().isEmpty) {
      throw FombokConfigException(
        '$where needs a file or folder path such as lib/widgets or '
        'lib/legacy_thing.dart.',
      );
    }
    final path = FombokConfig.normalisePath(value);
    if (path.startsWith('/') || path.contains('..')) {
      throw FombokConfigException(
        '$where "$path" must be relative to the project root and stay inside '
        'lib/.',
      );
    }
    if (!path.startsWith('lib/')) {
      throw FombokConfigException(
        '$where "$path" must be a file or folder under lib/.',
      );
    }
    return path;
  }

  static String _dartPath(dynamic value, String where, String name) {
    if (value is! String || value.trim().isEmpty) {
      throw FombokConfigException(
        '$where needs a file path such as lib/features/user_model.dart.',
      );
    }
    final path = FombokConfig.normalisePath(value);
    if (path.startsWith('/') || path.contains('..')) {
      throw FombokConfigException(
        '$where "$path" must be relative to the project root and stay inside '
        'lib/.',
      );
    }
    if (!path.startsWith('lib/') || !path.endsWith('.dart')) {
      throw FombokConfigException(
        '$where "$path" must be a .dart file under lib/.',
      );
    }
    return path;
  }

  static FombokCaseStyle _caseStyle(dynamic value, String where, String name) {
    if (value == null) {
      return FombokCaseStyle.camel;
    }
    if (value is! String) {
      throw FombokConfigException('$where must be a case style name.');
    }
    final style = FombokCaseStyle.parse(value);
    if (style == null) {
      final allowed = FombokCaseStyle.values
          .map((item) => item.wireName)
          .join(' | ');
      throw FombokConfigException(
        '$where "$value" is not a case style. Use $allowed.',
      );
    }
    return style;
  }

  static Map<String, String> _stringMap(
    dynamic value,
    String where,
    String name,
  ) {
    if (value == null) {
      return const {};
    }
    if (value is! Map) {
      throw FombokConfigException(
        '$where must map a Dart field name to its wire value.',
      );
    }
    final result = <String, String>{};
    for (final entry in value.entries) {
      if (entry.key is! String || entry.value is! String) {
        throw FombokConfigException(
          '$where entries must be text to text pairs; quote the value as text '
          'between quotes, for example "pendingPayment": "pending_payment".',
        );
      }
      final key = entry.key as String;
      final valueText = entry.value as String;
      if (_hasOverrideForbiddenChar(key) ||
          _hasOverrideForbiddenChar(valueText)) {
        throw FombokConfigException(
          '$where: override entries must not contain quotes (" or \') or '
          'control characters. Use plain text for the wire key and value.',
        );
      }
      result[key] = valueText;
    }
    return Map<String, String>.unmodifiable(result);
  }

  static bool _hasOverrideForbiddenChar(String value) {
    for (final rune in value.runes) {
      if (rune < 0x20 || rune == 0x7F || rune == 0x22 || rune == 0x27) {
        return true;
      }
    }
    return false;
  }

  static List<String> _stringList(dynamic value, String where, String name) {
    if (value == null) {
      return const [];
    }
    if (value is! List || value.any((item) => item is! String)) {
      throw FombokConfigException('$where must be a list of names.');
    }
    return List<String>.unmodifiable(value.cast<String>());
  }

  static List<String> _serializers(dynamic value, String where, String name) {
    final names = _stringList(value, where, name);
    for (final serializer in names) {
      if (!fombokKnownSerializers.contains(serializer)) {
        throw FombokConfigException(
          '$where contains "$serializer", which is not a serializer dataset. '
          'Use ${fombokKnownSerializers.join(' | ')}.',
        );
      }
    }
    return names;
  }

  static bool _boolean(
    dynamic value,
    String key,
    String name, {
    required bool fallback,
  }) {
    if (value == null) {
      return fallback;
    }
    if (value is! bool) {
      throw FombokConfigException(
        '$name: "$key" must be true or false, found "$value".',
      );
    }
    return value;
  }

  static void _rejectUnknownKeys(
    Map<dynamic, dynamic> map,
    Set<String> allowed,
    String where,
  ) {
    for (final key in map.keys) {
      if (!allowed.contains(key)) {
        throw FombokConfigException(
          '$where: unknown key "$key". Allowed keys: ${allowed.join(', ')}.',
        );
      }
    }
  }
}
