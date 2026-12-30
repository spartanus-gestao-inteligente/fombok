/// Configuration of Fombok, read from `fombok.yaml` (decision 0043).
///
/// The file is the single source of truth (decision 0018): a class is
/// generated only when the file authorises it. Everything is off by default.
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

/// One entry of the `classes` list: a file Fombok is authorised to generate.
class FombokClassEntry {
  const FombokClassEntry({
    required this.path,
    this.yes = false,
    this.caseStyle = FombokCaseStyle.camel,
    this.override = const {},
    this.serializers = const [],
  });

  /// Path relative to the project root, under `lib/`, with the `.dart`
  /// extension, for example `lib/features/user_model.dart`.
  final String path;

  /// Yes / No switch of this entry. Off by default (decision 0018).
  final bool yes;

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
  });

  /// Folder of the generated code (decision 0034).
  static const String defaultFolder = 'lib/fombok_generated';

  final String folder;

  /// Generator family switch for Mix and chaining (decision 0055).
  final bool mix;

  /// API client generator switch (decision 0052). When false the source
  /// builder emits no @RestApi implementation, so a project that keeps its
  /// own dio still uses the mapper, the enum codec and the value objects.
  final bool client;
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
  final List<FombokClassEntry> classes;

  /// Files named with extension; never generated, never modified.
  final List<String> exclude;
  final FombokGenerateSection generate;

  /// Editor hiding only, never generation (decision 0034).
  final bool generatedFilesVisible;

  /// Entries authorised for generation: `yes` is true and the file is not in
  /// `exclude`. Exclude wins over classes (decision 0043).
  List<FombokClassEntry> get enabledEntries => classes
      .where((entry) => entry.yes && !isExcluded(entry.path))
      .toList(growable: false);

  /// Entries that say `yes` and are also in `exclude`. The conflict is
  /// reported instead of silently generated (decision 0043).
  List<FombokClassEntry> get excludedConflicts => classes
      .where((entry) => entry.yes && isExcluded(entry.path))
      .toList(growable: false);

  /// Whether [path] is listed in `exclude`, comparing normalised paths.
  bool isExcluded(String path) {
    final wanted = normalisePath(path);
    return exclude.any((item) => normalisePath(item) == wanted);
  }

  /// The file names that wait for generation, in configuration order.
  List<String> get enabledPaths =>
      enabledEntries.map((entry) => entry.path).toList(growable: false);

  /// Normalises a project relative path to posix form without a leading `./`.
  static String normalisePath(String path) {
    var value = path.replaceAll('\\', '/').trim();
    while (value.startsWith('./')) {
      value = value.substring(2);
    }
    return value;
  }
}
