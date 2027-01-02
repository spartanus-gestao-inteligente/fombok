/// Reads `fombok_translations.yaml` and generates the Dart translation map
/// (decision 0094).
///
/// The file at the project root is the developer's source: each top-level key
/// is a language tag and each entry maps the English back-end message to its
/// translation. Invalid YAML or a wrong shape stops with a readable error
/// naming the file, the line and how to resolve it. The generated library
/// lives under `lib/fombok_generated/translations/` and is exported by the
/// registry.
library;

import 'package:yaml/yaml.dart';

import '../builder/fombok_generation_exception.dart';
import '../builder/generated_file_header.dart';
import '../builder/generated_literal.dart';
import 'fombok_translations_names.dart';

/// Template of `fombok_translations.yaml` written by the CLI on start when the
/// option `generate.translations` is on and the file does not exist.
const String fombokTranslationsTemplate = '''
# fombok_translations.yaml: global back-end message translations.
#
# Used when fombok.yaml has "translations: true" under generate. Each top-level
# key is a language tag; inside a language, the key is the message exactly as
# the back end sends it in English and the value is the translation in that
# language. A message missing from a language falls back to the original
# English message. Empty translations also fall back to the original message.
#
# Example:
#   en:
#     "Email already in use": "Email already in use"
#   pt-BR:
#     "Email already in use": "E-mail já está em uso"
#   es:
#     "Email already in use": "El correo ya está en uso"
#   zh-Hans:
#     "Email already in use": "邮箱已被使用"

en: {}
pt-BR: {}
es: {}
zh-Hans: {}
''';

/// Parsed translation catalog: language tag to English message to translation.
class FombokTranslationsCatalog {
  const FombokTranslationsCatalog({required this.translations});

  /// Translation maps keyed by the language tag as written in the file.
  final Map<String, Map<String, String>> translations;

  /// Parses [source], throwing [FombokGenerationException] with the file, the
  /// line and the resolution when the YAML is invalid or has a wrong shape.
  static FombokTranslationsCatalog parse(
    String source, {
    String sourcePath = fombokTranslationsFileName,
  }) {
    final YamlNode root;
    try {
      root = loadYamlNode(source);
    } on YamlException catch (error) {
      final span = error.span;
      if (span == null) {
        throw FombokGenerationException(
          '$sourcePath: the YAML is not valid: ${error.message}. Fix the '
          'syntax in $sourcePath and run again.',
        );
      }
      final line = span.start.line + 1;
      final column = span.start.column + 1;
      throw FombokGenerationException(
        '$sourcePath: the YAML is not valid at line $line, column $column: '
        '${error.message}. Fix the syntax in $sourcePath and run again.',
      );
    }
    if (root is YamlScalar && root.value == null) {
      throw FombokGenerationException(
        '$sourcePath is empty. Add at least one language block with '
        '"English message": "translation" pairs, for example '
        '"pt-BR: {Email already in use: E-mail já está em uso}", and run '
        'again.',
      );
    }
    if (root is! YamlMap) {
      final line = root.span.start.line + 1;
      throw FombokGenerationException(
        '$sourcePath: line $line: the root must be a map of language tags to '
        'message maps, for example "pt-BR:" followed by '
        '"Email already in use": "E-mail já está em uso". Fix the file and run '
        'again.',
      );
    }
    final translations = <String, Map<String, String>>{};
    for (final entry in root.nodes.entries) {
      final keyNode = entry.key as YamlNode;
      final language = keyNode.value;
      final keyLine = keyNode.span.start.line + 1;
      if (language is! String || language.trim().isEmpty) {
        throw FombokGenerationException(
          '$sourcePath: line $keyLine: a language tag must be non-empty text, '
          'for example pt-BR or en. Fix the key and run again.',
        );
      }
      final trimmedLanguage = language.trim();
      final valueNode = entry.value;
      final messages = <String, String>{};
      if (valueNode is YamlScalar && valueNode.value == null) {
        translations[trimmedLanguage] = Map<String, String>.unmodifiable(
          messages,
        );
        continue;
      }
      if (valueNode is! YamlMap) {
        final line = valueNode.span.start.line + 1;
        throw FombokGenerationException(
          '$sourcePath: line $line: language "$trimmedLanguage" must be a map '
          'of English messages to translations. Fix the block and run again.',
        );
      }
      for (final pair in valueNode.nodes.entries) {
        final messageNode = pair.key as YamlNode;
        final message = messageNode.value;
        final messageLine = messageNode.span.start.line + 1;
        if (message is! String || message.trim().isEmpty) {
          throw FombokGenerationException(
            '$sourcePath: line $messageLine: a message key inside '
            '"$trimmedLanguage" must be non-empty text, the English message '
            'from the back end. Fix the key and run again.',
          );
        }
        final translationNode = pair.value;
        final translation = translationNode.value;
        if (translation is! String) {
          final line = translationNode.span.start.line + 1;
          throw FombokGenerationException(
            '$sourcePath: line $line: the translation of "$message" inside '
            '"$trimmedLanguage" must be text. Fix the value and run again.',
          );
        }
        if (translation.trim().isEmpty) {
          continue;
        }
        messages[message] = translation;
      }
      translations[trimmedLanguage] = Map<String, String>.unmodifiable(
        messages,
      );
    }
    return FombokTranslationsCatalog(
      translations: Map<String, Map<String, String>>.unmodifiable(translations),
    );
  }
}

/// Generates the Dart library with the translation map and its registration
/// function (decision 0094).
String fombokTranslationsCode(FombokTranslationsCatalog catalog) {
  final languages = catalog.translations.keys.toList()..sort();
  final buffer = StringBuffer()
    ..write(generatedFileHeader(fombokTranslationsFileName))
    ..write('//\n')
    ..write(
      '// Global back-end message translations read from '
      '$fombokTranslationsFileName.\n',
    )
    ..write(
      '// Each language tag maps the English message to its translation.\n',
    )
    ..write('\n')
    ..write("import 'package:fombok/src/field/fombok_translations.dart';\n\n")
    ..write(
      '/// Back-end message translations by language tag and English message.\n',
    )
    ..write(
      'const Map<String, Map<String, String>> fombokTranslationsMap =\n'
      '    <String, Map<String, String>>{\n',
    );
  for (final language in languages) {
    final messages = catalog.translations[language]!;
    final keys = messages.keys.toList()..sort();
    if (keys.isEmpty) {
      buffer.write('  ${dartStringLiteral(language)}: <String, String>{},\n');
      continue;
    }
    buffer.write('  ${dartStringLiteral(language)}: <String, String>{\n');
    for (final key in keys) {
      buffer.write(
        '    ${dartStringLiteral(key)}: '
        '${dartStringLiteral(messages[key]!)},\n',
      );
    }
    buffer.write('  },\n');
  }
  buffer
    ..write('};\n\n')
    ..write('/// Registers the translation map in [FombokTranslations].\n')
    ..write('void fombokRegisterTranslations() {\n')
    ..write('  FombokTranslations.registerAll(fombokTranslationsMap);\n')
    ..write('}\n');
  return buffer.toString();
}
