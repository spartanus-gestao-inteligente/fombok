import 'dart:convert';

import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokConfigParser', () {
    test('the template parses with no exclusions and no overrides', () {
      final config = FombokConfigParser.parse(fombokConfigTemplate);
      expect(config.version, 1);
      expect(config.classes, isEmpty);
      expect(config.exclude, isEmpty);
      expect(config.generate.folder, 'lib/fombok_generated');
      expect(config.generate.mix, isFalse);
      expect(config.generate.translations, isFalse);
      expect(config.generatedFilesVisible, isFalse);
    });

    test('a full entry reads every key', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/features/user_model.dart
    caseStyle: lowerSnake
    override: {pendingPayment: pending_payment}
    serializers: [money, date, page]
exclude:
  - lib/legacy_thing.dart
generate:
  folder: lib/gen
  mix: true
generated_files_visible: true
''');
      final entry = config.classes.single;
      expect(entry.path, 'lib/features/user_model.dart');
      expect(entry.caseStyle, FombokCaseStyle.lowerSnake);
      expect(entry.override, {'pendingPayment': 'pending_payment'});
      expect(entry.serializers, ['money', 'date', 'page']);
      expect(config.generate.folder, 'lib/gen');
      expect(config.generate.mix, isTrue);
      expect(config.generate.client, isTrue);
      expect(config.generate.translations, isFalse);
      expect(config.generatedFilesVisible, isTrue);
      expect(config.exclude, ['lib/legacy_thing.dart']);
    });

    test('caseStyle defaults to camel and classes is optional', () {
      final config = FombokConfigParser.parse('''version: 1
classes:
  - path: lib/a.dart
''');
      final entry = config.classes.single;
      expect(entry.caseStyle, FombokCaseStyle.camel);
      final bare = FombokConfigParser.parse('version: 1\n');
      expect(bare.classes, isEmpty);
      expect(bare.exclude, isEmpty);
    });

    test('yes is accepted for compatibility and does not gate anything', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
    yes: false
''');
      expect(config.entryFor('lib/a.dart'), isNotNull);
      expect(config.entryFor('lib/a.dart')!.caseStyle, FombokCaseStyle.camel);
    });

    test('exclude wins over classes', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/legacy_thing.dart
  - path: lib/user.dart
exclude:
  - lib/legacy_thing.dart
''');
      expect(config.isExcluded('lib/legacy_thing.dart'), isTrue);
      expect(config.isExcluded('lib/user.dart'), isFalse);
    });

    test('an exclude folder matches every file below it', () {
      final config = FombokConfigParser.parse('''
version: 1
exclude:
  - lib/widgets
  - lib/example/legacy/
''');
      expect(config.isExcluded('lib/widgets/card.dart'), isTrue);
      expect(config.isExcluded('lib/widgets/sub/button.dart'), isTrue);
      expect(config.isExcluded('lib/example/legacy/old.dart'), isTrue);
      expect(config.isExcluded('lib/widgets_extra/card.dart'), isFalse);
      expect(config.isExcluded('lib/models/user.dart'), isFalse);
      expect(config.exclude, ['lib/widgets', 'lib/example/legacy']);
    });

    test('an unknown version is a readable error', () {
      expect(
        () => FombokConfigParser.parse('version: 2'),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('version 2'),
          ),
        ),
      );
    });

    test('an unknown key is a readable error', () {
      expect(
        () => FombokConfigParser.parse('version: 1\nclasses: []\nfoo: 1'),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('unknown key "foo"'),
          ),
        ),
      );
    });

    test('a path outside lib is refused', () {
      expect(
        () => FombokConfigParser.parse('''
version: 1
classes:
  - path: test/user.dart
'''),
        throwsA(isA<FombokConfigException>()),
      );
      expect(
        () => FombokConfigParser.parse('''
version: 1
exclude:
  - test/fixtures
'''),
        throwsA(isA<FombokConfigException>()),
      );
    });

    test('an unknown caseStyle is refused', () {
      expect(
        () => FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
    caseStyle: screaming
'''),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('screaming'),
          ),
        ),
      );
    });

    test('the same file listed twice is refused', () {
      expect(
        () => FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
  - path: lib/a.dart
'''),
        throwsA(isA<FombokConfigException>()),
      );
    });

    test('a generate.folder that escapes lib is refused', () {
      for (final folder in <String>[
        'lib/../test',
        '../lib/gen',
        'lib/gen/../../outside',
        '/lib/gen',
        'test/gen',
      ]) {
        expect(
          () => FombokConfigParser.parse('''
version: 1
generate:
  folder: $folder
'''),
          throwsA(
            isA<FombokConfigException>().having(
              (error) => error.message,
              'message',
              contains('generate.folder'),
            ),
          ),
          reason: 'generate.folder "$folder" must be refused',
        );
      }
    });

    test(
      'a generate.folder with characters outside the allow list is refused',
      () {
        for (final folder in <String>[
          'lib/gen dir',
          'lib/gen<&>',
          'lib/gen"x',
          "lib/gen'x",
          'lib/gen;rm',
        ]) {
          expect(
            () => FombokConfigParser.parse('''
version: 1
generate:
  folder: ${jsonEncode(folder)}
'''),
            throwsA(
              isA<FombokConfigException>().having(
                (error) => error.message,
                'message',
                contains('generate.folder'),
              ),
            ),
            reason: 'generate.folder "$folder" must be refused (decision 0069)',
          );
        }
      },
    );

    test('a generate.folder inside lib is normalized', () {
      final config = FombokConfigParser.parse('''
version: 1
generate:
  folder: ./lib/gen/./sub
''');
      expect(config.generate.folder, 'lib/gen/sub');
    });

    test('an override value that is not quoted text says to quote it', () {
      expect(
        () => FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
    override:
      pendingPayment: 123
'''),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            allOf(contains('quotes'), contains('text')),
          ),
        ),
      );
    });

    test('an override with quotes or control characters is refused', () {
      for (final value in <String>[
        r"x', <code> //",
        'x"y',
        'line\nnext',
        'tab\tvalue',
      ]) {
        final yamlValue = value
            .replaceAll('\\', '\\\\')
            .replaceAll('"', '\\"')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r')
            .replaceAll('\t', '\\t');
        expect(
          () => FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
    override:
      name: "$yamlValue"
'''),
          throwsA(
            isA<FombokConfigException>().having(
              (error) => error.message,
              'message',
              allOf(
                contains('override'),
                contains('control'),
                contains('plain text'),
              ),
            ),
          ),
          reason: 'override value "$value" must be refused',
        );
      }
    });

    test('generate.client can be turned off and defaults to true', () {
      final off = FombokConfigParser.parse(
        'version: 1\ngenerate:\n  client: false\n',
      );
      final on = FombokConfigParser.parse('version: 1\n');
      expect(off.generate.client, isFalse);
      expect(on.generate.client, isTrue);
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
      expect(
        () => FombokConfigParser.parse(
          'version: 1\ngenerate:\n  translations: 1\n',
        ),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('generate.translations'),
          ),
        ),
      );
    });

    test('an unknown serializer dataset is refused', () {
      expect(
        () => FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
    serializers: [money, bogus]
'''),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('bogus'),
          ),
        ),
      );
    });

    test('an empty file explains what to do', () {
      expect(
        () => FombokConfigParser.parse(''),
        throwsA(
          isA<FombokConfigException>().having(
            (error) => error.message,
            'message',
            contains('fombok start -g'),
          ),
        ),
      );
    });
  });
}
