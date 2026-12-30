/// Behaviour of the configuration switch `generate.mix` (decision 0055) where it
/// has an effect, or should have: in a real build.
///
/// Run with `flutter test test/platform/generate_mix_switch_test.dart`. The
/// two real builds take about a minute together, which is why this suite needs
/// the ten minute default timeout of flutter test.
///
/// Decision 0055 says: "Configuration (0043) adds the UI switch:
/// `generate.mix: false` by default, so the chainable extensions are
/// generated only when enabled. When the section is absent, Mix is off."
///
/// The first group proves what the configuration reader and the code
/// generator do with the switch. The second group runs the real
/// `build_runner` in an isolated copy of the package twice, once with the
/// switch on and once off, and compares the two generated trees. It is the
/// acceptance test of the switch reaching the build: with the switch on the
/// registry builder writes the chaining library of the project next to the
/// registry.
@Tags(['entrypoint-boundary'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/builder/registry_code_generator.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/ui/chaining/fombok_chaining_generator.dart';

import '../support/isolated_fombok_project.dart';
import '../support/project_paths.dart';

/// The `fombok.yaml` of a project with one model enabled and the switch
/// [mix].
String _configWith({required bool mix}) =>
    '''
version: 1

classes:
  - path: lib/example/user_model.dart

exclude:
  - lib/src

generate:
  folder: $generatedFolder
  mix: $mix

generated_files_visible: false
''';

/// Every file of the generated folder of [project], name to text.
Map<String, String> _generatedTree(IsolatedFombokProject project) {
  final folder = Directory(project.path(generatedFolder));
  if (!folder.existsSync()) {
    return const {};
  }
  final files =
      folder
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return {
    for (final file in files)
      file.path
          .substring(folder.path.length + 1)
          .replaceAll(Platform.pathSeparator, '/'): file
          .readAsStringSync(),
  };
}

void main() {
  // Two real builds of about half a minute each, so the default thirty
  // second timeout of a test is not enough anywhere in this file.
  const timeout = Timeout(Duration(minutes: 12));

  group('the switch generate.mix in the configuration', () {
    test('is off in the template that fombok start -g writes', () {
      final config = FombokConfigParser.parse(fombokConfigTemplate);

      expect(fombokConfigTemplate, contains('mix: false'));
      expect(config.generate.mix, isFalse);
    });

    test(
      'is off when the generate section is absent, as decision 0055 says',
      () {
        final config = FombokConfigParser.parse('version: 1\n');

        expect(config.generate.folder, FombokGenerateSection.defaultFolder);
        expect(config.generate.mix, isFalse);
      },
    );

    test('is off when the generate section has only the folder', () {
      final config = FombokConfigParser.parse(
        'version: 1\ngenerate:\n  folder: lib/gen\n',
      );

      expect(config.generate.folder, 'lib/gen');
      expect(config.generate.mix, isFalse);
    });

    test('is on when the file says mix: true', () {
      final config = FombokConfigParser.parse(_configWith(mix: true));

      expect(config.generate.mix, isTrue);
      expect(config.entryFor('lib/example/user_model.dart'), isNotNull);
    });

    test('is off when the file says mix: false', () {
      final config = FombokConfigParser.parse(_configWith(mix: false));

      expect(config.generate.mix, isFalse);
    });

    test('is refused when it is not a boolean', () {
      expect(
        () => FombokConfigParser.parse('version: 1\ngenerate:\n  mix: maybe\n'),
        throwsA(isA<FombokConfigException>()),
      );
      expect(
        () => FombokConfigParser.parse('version: 1\ngenerate:\n  mix: 1\n'),
        throwsA(isA<FombokConfigException>()),
      );
    });

    test('exports the chaining library from the registry only when on', () {
      final off = FombokConfigParser.parse(_configWith(mix: false));
      final on = FombokConfigParser.parse(_configWith(mix: true));

      expect(
        fombokRegistryCode(off, enabledPaths: const ['lib/a.dart']),
        isNot(contains('fombok_chaining')),
      );
      expect(
        fombokRegistryCode(on, enabledPaths: const ['lib/a.dart']),
        contains("export 'fombok_chaining.dart';"),
      );
      expect(
        fombokRegistryCode(on, enabledPaths: const ['lib/a.dart']),
        isNot(contains('ui.dart')),
      );
    });

    test('decides alone whether the chaining library source is produced', () {
      expect(fombokChainingLibrary(mixEnabled: false), isNull);
      expect(
        fombokChainingLibrary(mixEnabled: true),
        contains('extension FombokWidgetChaining on Widget'),
      );

      // The whole round trip: from the text of fombok.yaml to the source of
      // the chaining library, with nothing else in between.
      final off = FombokConfigParser.parse(_configWith(mix: false));
      final on = FombokConfigParser.parse(_configWith(mix: true));
      expect(fombokChainingLibrary(mixEnabled: off.generate.mix), isNull);
      expect(
        fombokChainingLibrary(mixEnabled: on.generate.mix),
        fombokChainingCode(),
      );
    });
  });

  group('the switch generate.mix in a real build', () {
    // The two builds happen in setUpAll, which has its own timeout.
    late IsolatedFombokProject offProject;
    late IsolatedFombokProject onProject;
    late GenerationResult offResult;
    late GenerationResult onResult;

    setUpAll(() async {
      offProject = await IsolatedFombokProject.create(label: 'mix_off');
      offProject.write('fombok.yaml', _configWith(mix: false));
      offResult = await offProject.generate();

      onProject = await IsolatedFombokProject.create(label: 'mix_on');
      onProject.write('fombok.yaml', _configWith(mix: true));
      onResult = await onProject.generate();
    });

    tearDownAll(() async {
      await offProject.dispose();
      await onProject.dispose();
    });

    test('the build succeeds with the switch off', () {
      expect(offResult.succeeded, isTrue, reason: offResult.describe);
      expect(
        offProject.hasGenerated('models/example__user_model.generated.dart'),
        isTrue,
      );
      expect(offProject.hasGenerated('fombok_registry.dart'), isTrue);
    }, timeout: timeout);

    test('the build succeeds with the switch on', () {
      expect(onResult.succeeded, isTrue, reason: onResult.describe);
      expect(
        onProject.hasGenerated('models/example__user_model.generated.dart'),
        isTrue,
      );
      expect(onProject.hasGenerated('fombok_registry.dart'), isTrue);
    }, timeout: timeout);

    test('with the switch off no chaining library is generated', () {
      final tree = _generatedTree(offProject);

      expect(tree, isNotEmpty);
      for (final entry in tree.entries) {
        expect(
          entry.key.toLowerCase(),
          isNot(contains('chain')),
          reason: 'generate.mix is false, nothing about chaining may exist',
        );
        expect(entry.value, isNot(contains('FombokWidgetChaining')));
        expect(entry.value, isNot(contains('package:fombok/ui.dart')));
        expect(entry.value, isNot(contains('package:flutter/')));
      }
    }, timeout: timeout);

    // Defect: the switch never reaches a builder.
    //
    // lib/src/config/fombok_config_parser.dart:586 parses generate.mix into
    // FombokConfig.generate.mix, and the only reader in the whole package is
    // fombokChainingLibrary in lib/src/ui/chaining/fombok_chaining_generator.dart
    // line 173, which has no caller under lib/src/builder or lib/src/cli. The
    // chaining library of a consumer is therefore never generated, and
    // decision 0055 ("the chainable extensions are generated only when
    // enabled") is not implemented. Expected: with generate.mix true the
    // generated folder contains the chaining library of the project, and
    // with generate.mix false it does not, so the two trees differ.
    test('with the switch on the chaining library of the project is generated, '
        'and the two generated trees differ', () {
      final off = _generatedTree(offProject);
      final on = _generatedTree(onProject);

      final chainingFiles = on.entries
          .where((entry) => entry.value.contains('FombokWidgetChaining'))
          .map((entry) => entry.key)
          .toList();
      expect(
        chainingFiles,
        isNotEmpty,
        reason:
            'generate.mix is true, so the chaining library of decision 0027 '
            'must be generated in $generatedFolder. The generated tree with '
            'the switch on was: ${on.keys.toList()}',
      );
      expect(on.keys.toSet(), isNot(off.keys.toSet()));
      expect(
        off.values.any((text) => text.contains('FombokWidgetChaining')),
        isFalse,
      );
    }, timeout: timeout);
  });
}
