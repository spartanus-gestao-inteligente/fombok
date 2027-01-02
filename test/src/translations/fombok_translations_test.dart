/// Tests of the translation catalog, the generated Dart map and the runtime
/// lookup (decision 0094).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/src/builder/fombok_generation_exception.dart';
import 'package:fombok/src/builder/registry_code_generator.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/translations/fombok_translations_yaml.dart';

const String _validYaml = '''
en:
  "Email already in use": "Email already in use"
  "must be a date in the past": "must be a date in the past"
pt-BR:
  "Email already in use": "E-mail já está em uso"
  "must be a date in the past": "A data deve estar no passado"
es:
  "Email already in use": "El correo ya está en uso"
zh-Hans:
  "Email already in use": "邮箱已被使用"
fr:
  "Email already in use": "L'adresse e-mail est déjà utilisée"
  "empty translation": " "
  "dropped empty": ""
''';

void main() {
  group('FombokTranslations runtime lookup', () {
    setUp(FombokTranslations.clear);
    tearDown(FombokTranslations.clear);

    test('normalizes pt and zh tags and keeps en and es', () {
      expect(FombokTranslations.normalizeLanguageTag('pt'), 'pt-BR');
      expect(FombokTranslations.normalizeLanguageTag('pt_BR'), 'pt-BR');
      expect(FombokTranslations.normalizeLanguageTag('pt-BR'), 'pt-BR');
      expect(FombokTranslations.normalizeLanguageTag('zh'), 'zh-Hans');
      expect(FombokTranslations.normalizeLanguageTag('zh-CN'), 'zh-Hans');
      expect(FombokTranslations.normalizeLanguageTag('zh-Hans'), 'zh-Hans');
      expect(FombokTranslations.normalizeLanguageTag('en'), 'en');
      expect(FombokTranslations.normalizeLanguageTag('en-US'), 'en');
      expect(FombokTranslations.normalizeLanguageTag('es'), 'es');
      expect(FombokTranslations.normalizeLanguageTag('fr-FR'), 'fr-fr');
      expect(FombokTranslations.normalizeLanguageTag(''), '');
    });

    test('translates the four standard languages and extra blocks', () {
      final catalog = FombokTranslationsCatalog.parse(_validYaml);
      FombokTranslations.registerAll(catalog.translations);
      expect(
        FombokTranslations.translate('Email already in use', localeTag: 'en'),
        'Email already in use',
      );
      expect(
        FombokTranslations.translate(
          'Email already in use',
          localeTag: 'pt-BR',
        ),
        'E-mail já está em uso',
      );
      expect(
        FombokTranslations.translate('Email already in use', localeTag: 'pt'),
        'E-mail já está em uso',
      );
      expect(
        FombokTranslations.translate('Email already in use', localeTag: 'es'),
        'El correo ya está en uso',
      );
      expect(
        FombokTranslations.translate(
          'Email already in use',
          localeTag: 'zh-Hans',
        ),
        '邮箱已被使用',
      );
      expect(
        FombokTranslations.translate('Email already in use', localeTag: 'zh'),
        '邮箱已被使用',
      );
      expect(
        FombokTranslations.translate(
          'Email already in use',
          localeTag: 'fr-FR',
        ),
        "L'adresse e-mail est déjà utilisée",
      );
    });

    test(
      'falls back to the original message for a missing key or language',
      () {
        final catalog = FombokTranslationsCatalog.parse(_validYaml);
        FombokTranslations.registerAll(catalog.translations);
        expect(
          FombokTranslations.translate(
            'must be a date in the past',
            localeTag: 'es',
          ),
          'must be a date in the past',
        );
        expect(
          FombokTranslations.translate(
            'Unknown back end message',
            localeTag: 'pt-BR',
          ),
          'Unknown back end message',
        );
        // The pt-BR block does not fall back to another block, only to the
        // original English message.
        expect(
          FombokTranslations.translate('Email already in use', localeTag: 'ja'),
          'Email already in use',
        );
        // Empty translations were dropped and fall back too.
        expect(
          FombokTranslations.translate('dropped empty', localeTag: 'pt-BR'),
          'dropped empty',
        );
      },
    );

    test('returns the original message when no map is registered', () {
      expect(FombokTranslations.isEmpty, isTrue);
      expect(
        FombokTranslations.translate(
          'Email already in use',
          localeTag: 'pt-BR',
        ),
        'Email already in use',
      );
    });

    test('translates each line of a multi message field', () {
      FombokTranslations.registerAll(const <String, Map<String, String>>{
        'pt-BR': <String, String>{
          'Email already in use': 'E-mail já está em uso',
          'must be unique': 'deve ser único',
        },
      });
      expect(
        FombokTranslations.translate(
          'Email already in use\nmust be unique\nnot translated',
          localeTag: 'pt-BR',
        ),
        'E-mail já está em uso\ndeve ser único\nnot translated',
      );
    });
  });

  group('FombokTranslationsCatalog parser', () {
    test(
      'reads language blocks, preserves extra languages and drops blanks',
      () {
        final catalog = FombokTranslationsCatalog.parse(_validYaml);
        expect(
          catalog.translations.keys,
          containsAll(<String>['en', 'pt-BR', 'es', 'zh-Hans', 'fr']),
        );
        expect(
          catalog.translations['pt-BR']!['Email already in use'],
          'E-mail já está em uso',
        );
        expect(
          catalog.translations['zh-Hans']!['Email already in use'],
          '邮箱已被使用',
        );
        expect(
          catalog.translations['fr']!['Email already in use'],
          "L'adresse e-mail est déjà utilisée",
        );
        expect(
          catalog.translations['fr']!.containsKey('empty translation'),
          isFalse,
        );
        expect(
          catalog.translations['fr']!.containsKey('dropped empty'),
          isFalse,
        );
      },
    );

    test('accepts an empty language block', () {
      final catalog = FombokTranslationsCatalog.parse('pt-BR:\nes: {}\n');
      expect(catalog.translations['pt-BR'], isEmpty);
      expect(catalog.translations['es'], isEmpty);
    });

    test('invalid YAML names the file, the line and how to resolve', () {
      expect(
        () => FombokTranslationsCatalog.parse('en: [unclosed'),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('fombok_translations.yaml'),
              contains('line 1'),
              contains('not valid'),
              contains('Fix the syntax'),
            ),
          ),
        ),
      );
    });

    test('an empty file is a readable error', () {
      expect(
        () => FombokTranslationsCatalog.parse(''),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('fombok_translations.yaml is empty'),
              contains('language block'),
              contains('run again'),
            ),
          ),
        ),
      );
    });

    test('a root that is not a map is a readable error with the line', () {
      expect(
        () => FombokTranslationsCatalog.parse('- one\n- two\n'),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('fombok_translations.yaml: line 1'),
              contains('root must be a map of language tags'),
              contains('Fix the file'),
            ),
          ),
        ),
      );
    });

    test('a language value that is not a map names the line', () {
      expect(
        () => FombokTranslationsCatalog.parse('pt-BR: [a, b]\n'),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('fombok_translations.yaml: line 1'),
              contains('language "pt-BR" must be a map'),
              contains('Fix the block'),
            ),
          ),
        ),
      );
    });

    test('a non text message key is a readable error', () {
      expect(
        () => FombokTranslationsCatalog.parse('pt-BR:\n  1: oops\n'),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('line 2'),
              contains('message key inside "pt-BR" must be non-empty text'),
            ),
          ),
        ),
      );
    });

    test('a non text translation is a readable error with the line', () {
      expect(
        () => FombokTranslationsCatalog.parse(
          'pt-BR:\n  "Email already in use": [oops]\n',
        ),
        throwsA(
          isA<FombokGenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('line 2'),
              contains('translation of "Email already in use" inside "pt-BR"'),
              contains('must be text'),
            ),
          ),
        ),
      );
    });
  });

  group('generated translation map', () {
    test('emits the header, the sorted map and the register function', () {
      final catalog = FombokTranslationsCatalog.parse(_validYaml);
      final code = fombokTranslationsCode(catalog);
      expect(code, contains('GENERATED CODE - DO NOT MODIFY BY HAND'));
      expect(code, contains('Source: fombok_translations.yaml'));
      expect(
        code,
        contains("import 'package:fombok/src/field/fombok_translations.dart';"),
      );
      expect(
        code,
        contains(
          'const Map<String, Map<String, String>> fombokTranslationsMap',
        ),
      );
      expect(code, contains('"en": <String, String>{'));
      expect(code, contains('"pt-BR": <String, String>{'));
      expect(code, contains('"zh-Hans": <String, String>{'));
      expect(code, contains('"Email already in use": "E-mail já está em uso"'));
      expect(code, contains('void fombokRegisterTranslations()'));
      expect(
        code,
        contains('FombokTranslations.registerAll(fombokTranslationsMap);'),
      );
      // Keys and languages are sorted deterministically.
      expect(code.indexOf('"en":'), lessThan(code.indexOf('"es":')));
      expect(code.indexOf('"es":'), lessThan(code.indexOf('"fr":')));
      expect(code.indexOf('"fr":'), lessThan(code.indexOf('"pt-BR":')));
      expect(code.indexOf('"pt-BR":'), lessThan(code.indexOf('"zh-Hans":')));
    });

    test('escapes quotes, dollars and control characters in values', () {
      final catalog = FombokTranslationsCatalog.parse(r'''
pt-BR:
  "Say \"hi\" and $x": "Diga \"oi\" e $y\nline"
''');
      final code = fombokTranslationsCode(catalog);
      expect(
        code,
        contains(r'"Say \"hi\" and \$x": "Diga \"oi\" e \$y\nline"'),
      );
    });

    test('registry exports and registers the translations only when the '
        'option is on', () {
      const off = FombokConfig();
      final offCode = fombokRegistryCode(off);
      expect(offCode, isNot(contains('fombokTranslations')));
      expect(
        offCode,
        isNot(contains('translations/fombok_translations.generated.dart')),
      );

      const on = FombokConfig(
        generate: FombokGenerateSection(translations: true),
      );
      final onCode = fombokRegistryCode(on);
      expect(
        onCode,
        contains('export "translations/fombok_translations.generated.dart";'),
      );
      expect(
        onCode,
        contains(
          'import "translations/fombok_translations.generated.dart" '
          'as fombokTranslations;',
        ),
      );
      expect(
        onCode,
        contains('fombokTranslations.fombokRegisterTranslations();'),
      );
      expect(
        onCode,
        contains('"translations/fombok_translations.generated.dart"'),
      );
    });
  });

  group('@Translations annotation and config', () {
    test('the annotation is exported by the core entrypoint', () {
      const annotation = Translations();
      expect(annotation, isA<Translations>());
      expect(FombokTranslations.translate('x', localeTag: 'en'), 'x');
    });

    test('generate.translations defaults to false and accepts true', () {
      final fallback = FombokConfigParser.parse('version: 1\n');
      expect(fallback.generate.translations, isFalse);
      final off = FombokConfigParser.parse(
        'version: 1\ngenerate:\n  translations: false\n',
      );
      expect(off.generate.translations, isFalse);
      final on = FombokConfigParser.parse(
        'version: 1\ngenerate:\n  translations: true\n',
      );
      expect(on.generate.translations, isTrue);
      expect(fombokConfigTemplate, contains('translations: false'));
    });
  });
}
