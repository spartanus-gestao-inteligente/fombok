import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FombokConfigParser', () {
    test('the template parses with every switch off', () {
      final config = FombokConfigParser.parse(fombokConfigTemplate);
      expect(config.version, 1);
      expect(config.classes, isEmpty);
      expect(config.exclude, isEmpty);
      expect(config.generate.folder, 'lib/fombok_generated');
      expect(config.generate.mix, isFalse);
      expect(config.generatedFilesVisible, isFalse);
      expect(config.enabledEntries, isEmpty);
    });

    test('a full entry reads every key', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/features/user_model.dart
    yes: true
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
      expect(entry.yes, isTrue);
      expect(entry.caseStyle, FombokCaseStyle.lowerSnake);
      expect(entry.override, {'pendingPayment': 'pending_payment'});
      expect(entry.serializers, ['money', 'date', 'page']);
      expect(config.generate.folder, 'lib/gen');
      expect(config.generate.mix, isTrue);
      expect(config.generate.client, isTrue);
      expect(config.generatedFilesVisible, isTrue);
      expect(config.enabledPaths, ['lib/features/user_model.dart']);
    });

    test('caseStyle defaults to camel and yes defaults to false', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/a.dart
''');
      final entry = config.classes.single;
      expect(entry.caseStyle, FombokCaseStyle.camel);
      expect(entry.yes, isFalse);
      expect(config.enabledEntries, isEmpty);
    });

    test('exclude wins over classes and the conflict is reported', () {
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/legacy_thing.dart
    yes: true
  - path: lib/user.dart
    yes: true
exclude:
  - lib/legacy_thing.dart
''');
      expect(config.enabledPaths, ['lib/user.dart']);
      expect(config.excludedConflicts.single.path, 'lib/legacy_thing.dart');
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

    test('generate.client can be turned off and defaults to true', () {
      final off = FombokConfigParser.parse(
        'version: 1\ngenerate:\n  client: false\n',
      );
      final on = FombokConfigParser.parse('version: 1\n');
      expect(off.generate.client, isFalse);
      expect(on.generate.client, isTrue);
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
