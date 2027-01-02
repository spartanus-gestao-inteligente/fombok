import 'package:fombok/src/cli/pubspec_editor.dart';
import 'package:flutter_test/flutter_test.dart';

const _sample = '''
name: my_app
description: A sample project.
version: 1.0.0

environment:
  sdk: '>=3.13.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  dart_mappable: ^4.11.0
  dio: 5.11.1 # pinned for now
  provider: ^6.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  retrofit: ^4.10.0
  lints: ^6.0.0
  dart_mappable_builder: ^4.11.0
  retrofit_generator: ^10.2.6
  build_runner: ^2.17.1
''';

void main() {
  group('PubspecEditor', () {
    test('finds the replaced packages in every dependency section', () {
      final editor = PubspecEditor.parse(_sample);
      expect(
        editor.allPackages,
        containsAll(['dart_mappable', 'dio', 'retrofit']),
      );
      expect(editor.allPackages, contains('provider'));
      expect(editor.allPackages, contains('flutter'));
      expect(editor.allPackages, isNot(contains('sdk')));
    });

    test('replaceWithFombok removes the five and adds fombok', () {
      final editor = PubspecEditor.parse(_sample);
      final edit = editor.replaceWithFombok(
        names: fombokReplacedAllPackages,
        constraint: '^$fombokPackageVersion',
      );
      expect(
        edit.removed,
        containsAll([
          'dart_mappable',
          'dio',
          'retrofit',
          'dart_mappable_builder',
          'retrofit_generator',
        ]),
      );
      expect(edit.added, isTrue);
      expect(edit.content, isNot(contains('dart_mappable')));
      expect(edit.content, isNot(contains('  dio:')));
      expect(edit.content, isNot(contains('  retrofit:')));
      expect(edit.content, isNot(contains('retrofit_generator')));
      expect(edit.content, contains('  fombok: ^1.0.0'));
      // build_runner stays, Fombok uses it (decision 0060).
      expect(edit.content, contains('  build_runner: ^2.17.1'));
      // The rest of the file, comments included, is untouched.
      expect(edit.content, contains('  provider: ^6.0.0'));
      expect(edit.content, contains('  lints: ^6.0.0'));
      expect(edit.content, contains('  flutter:\n    sdk: flutter'));
    });

    test('a second run changes nothing', () {
      final first = PubspecEditor.parse(_sample).replaceWithFombok(
        names: fombokReplacedAllPackages,
        constraint: '^$fombokPackageVersion',
      );
      final second = PubspecEditor.parse(first.content).replaceWithFombok(
        names: fombokReplacedAllPackages,
        constraint: '^$fombokPackageVersion',
      );
      expect(second.content, first.content);
      expect(second.removed, isEmpty);
      expect(second.added, isFalse);
    });

    test('adds the dependencies section when the pubspec has none', () {
      final editor = PubspecEditor.parse('name: bare\nversion: 1.0.0\n');
      final edit = editor.replaceWithFombok(
        names: const [],
        constraint: '^$fombokPackageVersion',
      );
      expect(edit.content, contains('dependencies:\n  fombok: ^1.0.0'));
    });

    test('removes a dependency written as a nested map', () {
      final editor = PubspecEditor.parse('''
name: nested
dependencies:
  dio:
    hosted: https://pub.dev
    version: ^5.0.0
  provider: ^6.0.0
''');
      final edit = editor.replaceWithFombok(
        names: fombokReplacedAllPackages,
        constraint: '^$fombokPackageVersion',
      );
      expect(edit.content, isNot(contains('hosted:')));
      expect(edit.content, isNot(contains('version: ^5.0.0')));
      expect(edit.content, contains('  provider: ^6.0.0'));
      expect(edit.content, contains('  fombok: ^1.0.0'));
    });

    test('ensureDevDependency adds build_runner once', () {
      const withoutBuildRunner = '''
name: my_app
dependencies:
  flutter:
    sdk: flutter
''';
      final first = PubspecEditor.parse(withoutBuildRunner)
          .ensureDevDependency('build_runner', '^2.17.1');
      expect(first.changed, isTrue);
      expect(first.content, contains('  build_runner: ^2.17.1'));
      final second = PubspecEditor.parse(first.content)
          .ensureDevDependency('build_runner', '^2.17.1');
      expect(second.changed, isFalse);
      expect(second.content, first.content);
    });
  });
}
