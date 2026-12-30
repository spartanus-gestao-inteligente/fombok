/// The template `fombok.yaml` written by `fombok start -g` (decision 0043).
///
/// Every switch starts off and the file carries its own guidance block: a new
/// project is told to enable everything and keep `exclude` empty; an existing
/// project is told to list the files that must not be touched.
library;

/// Name of the configuration file, next to `pubspec.yaml` (decision 0043).
const String fombokConfigFileName = 'fombok.yaml';

/// Template text, one guidance line per setting.
const String fombokConfigTemplate = '''
# fombok.yaml: Fombok configuration.
#
# Fombok generates code only for what this file authorises. Every switch
# starts off, so nothing is generated until you enable something here.
#
# Guidance:
#   New project: enable every class you want generated and keep exclude empty.
#   Existing project: list in exclude every file Fombok must not touch.
#
# Paths are relative to the project root, the same folder as pubspec.yaml.

version: 1

classes:
  # One entry per file that Fombok is authorised to generate.
  # Example:
  #   - path: lib/features/user_model.dart
  #     yes: true              # Yes / No: generation for this class
  #     caseStyle: camel       # upperSnake | lowerSnake | camel | asIs (class fields)
  #     override: {}           # Dart enum member or field name -> wire value
  #     serializers: [money, date, page]   # Spring contracts used by the file

exclude:
  # File names with extension. Never generated, never modified.
  # Example:
  #   - lib/legacy_thing.dart

generate:
  folder: lib/fombok_generated   # where the generated code lives
  mix: false                     # Mix and chaining generator family
  client: true                   # API client generator (false keeps your own dio)

generated_files_visible: false   # editor hiding only, never generation
''';
