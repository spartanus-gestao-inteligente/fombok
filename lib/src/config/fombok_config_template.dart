/// The template `fombok.yaml` written by `fombok start -g` (decisions 0043
/// and 0060).
///
/// Fombok discovers every eligible model under `lib/` automatically. The file
/// only carries what must be excluded and the optional per file adjustments.
library;

/// Name of the configuration file, next to `pubspec.yaml` (decision 0043).
const String fombokConfigFileName = 'fombok.yaml';

/// Template text, one guidance line per setting.
const String fombokConfigTemplate = '''
# fombok.yaml: Fombok configuration.
#
# Fombok generates code automatically for every eligible model under lib/:
# a public concrete class with a public constructor and public fields, a public
# enum (including a file that holds only enums), or a file that declares a
# public class marked with @FombokApi. Widgets, States, ChangeNotifiers, mixins,
# extensions and private declarations are skipped.
#
# Generated folders and generated files (*.g.dart, *.freezed.dart,
# *.generated.dart, *.mocks.dart) are skipped.
#
# This file only needs what you want to EXCLUDE and the optional per file
# adjustments. Paths are relative to the project root.

version: 1

exclude:
  # Files and folders that are never generated and never modified.
  # Example:
  #   - lib/legacy_thing.dart
  #   - lib/widgets

classes:
  # Optional per file overrides. Enum files are discovered automatically, so
  # an entry here is only needed to change caseStyle, override or serializers.
  # Example:
  #   - path: lib/features/user_model.dart
  #     caseStyle: camel       # upperSnake | lowerSnake | camel | asIs
  #     override: {}           # Dart field or enum member -> wire value
  #     serializers: [money, date, page]   # Spring contracts used by the file

generate:
  folder: lib/fombok_generated   # where the generated code lives
  mix: false                     # Mix and chaining generator family
  client: true                   # API client generator (false keeps your own dio)
  translations: false            # global translation map (fombok_translations.yaml)

generated_files_visible: false   # editor hiding only, never generation
''';
