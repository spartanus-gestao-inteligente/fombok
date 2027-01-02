/// Configuration of Fombok, read from `fombok.yaml` (decisions 0043 and 0060).
///
/// The file is the single source of truth (decision 0018): generation is
/// authorised by the configuration, never by annotations. Under decision 0060
/// every eligible model under `lib/` is discovered and generated
/// automatically, so this file only lists exclusions, optional per file
/// overrides and the generator switches.
library;

/// Wire casing of a mapped field, per class entry (decision 0008).
enum FombokCaseStyle {
  upperSnake('upperSnake'),
  lowerSnake('lowerSnake'),
  camel('camel'),
  asIs('asIs');

  const FombokCaseStyle(this.wireName);

  final String wireName;

  /// The style named in the file, or null when the value is unknown.
  static FombokCaseStyle? parse(String value) {
    for (final style in values) {
      if (style.wireName == value) {
        return style;
      }
    }
    return null;
  }
}

/// One optional entry of the `classes` list: per file overrides (decision
/// 0060). Enum-only files are discovered automatically now, so an entry here
/// only changes caseStyle, override or serializers for a file.
class FombokClassEntry {
  const FombokClassEntry({
    required this.path,
    this.caseStyle = FombokCaseStyle.camel,
    this.override = const {},
    this.serializers = const [],
  });

  /// Path relative to the project root, under `lib/`, with the `.dart`
  /// extension, for example `lib/features/user_model.dart`.
  final String path;

  final FombokCaseStyle caseStyle;

  /// Dart field name to wire value, the escape hatch for the Jackson
  /// `@JsonProperty` case (decision 0041).
  final Map<String, String> override;

  /// Datasets for the Spring contract (decision 0042).
  final List<String> serializers;
}

/// The `generate` section.
class FombokGenerateSection {
  const FombokGenerateSection({
    this.folder = defaultFolder,
    this.mix = false,
    this.client = true,
    this.translations = false,
  });

  /// Folder of the generated code (decision 0034).
  static const String defaultFolder = 'lib/fombok_generated';

  final String folder;

  /// Generator family switch for Mix and chaining (decision 0055).
  final bool mix;

  /// API client generator switch (decision 0052). When false the source
  /// builder emits no @FombokApi implementation, so a project that keeps its
  /// own dio still uses the mapper, the enum codec and the value objects.
  final bool client;

  /// Global translation map switch (decision 0094). When true the CLI creates
  /// `fombok_translations.yaml` at the project root and the builder generates
  /// the Dart translation map in `lib/fombok_generated/translations/`. False
  /// keeps the default flow, with no extra file and no translation code.
  final bool translations;
}

/// Serializer datasets the configuration accepts on a class entry
/// (decision 0043): the Spring contracts of decision 0042.
const Set<String> fombokKnownSerializers = {'money', 'date', 'page'};

/// The whole file.
class FombokConfig {
  const FombokConfig({
    this.version = supportedVersion,
    this.classes = const [],
    this.exclude = const [],
    this.generate = const FombokGenerateSection(),
    this.generatedFilesVisible = false,
  });

  /// The schema version this build understands (decision 0043).
  static const int supportedVersion = 1;

  final int version;

  /// Optional per file overrides (decision 0060). Empty by default: automatic
  /// discovery generates every eligible model without a line here.
  final List<FombokClassEntry> classes;

  /// File and folder paths under `lib/`; never generated, never modified.
  final List<String> exclude;
  final FombokGenerateSection generate;

  /// Editor hiding only, never generation (decision 0034).
  final bool generatedFilesVisible;

  /// Whether [path] is listed in `exclude`. A folder entry excludes every
  /// file below it (decision 0060).
  bool isExcluded(String path) {
    final wanted = normalisePath(path);
    for (final item in exclude) {
      final rule = normalisePath(item);
      if (wanted == rule || wanted.startsWith('$rule/')) {
        return true;
      }
    }
    return false;
  }

  /// The per file entry of [path], when the file has one in `classes`.
  FombokClassEntry? entryFor(String path) {
    final wanted = normalisePath(path);
    for (final entry in classes) {
      if (normalisePath(entry.path) == wanted) {
        return entry;
      }
    }
    return null;
  }

  /// Normalises a project relative path to posix form without a leading `./`
  /// and without a trailing slash.
  static String normalisePath(String path) {
    var value = path.replaceAll('\\', '/').trim();
    while (value.startsWith('./')) {
      value = value.substring(2);
    }
    while (value.length > 1 && value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
