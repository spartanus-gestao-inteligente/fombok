/// Path sentinel of the generated output (decisions 0034, 0039 and 0051).
///
/// Decision 0051 asks for a guard that breaks on purpose when the output
/// location of the generated code moves: "a test asserts the `buildExtensions`
/// output folder is `lib/fombok_generated` and breaks on purpose if the folder
/// changes, so a relocation is noticed, not silently accepted".
///
/// So this file asserts the folder in every place it is decided (the default
/// constant, the real builders, the configuration template, the configuration
/// of this package and the files on disk) and it proves that the detector
/// itself is not vacuous: it reports a violation for any other folder.
///
/// If a relocation is ever intended, this test is the place that has to be
/// updated on purpose, which is exactly the point of the sentinel.
library;

import 'dart:io';

import 'package:build/build.dart';
import 'package:fombok/src/builder/fombok_builders.dart';
import 'package:fombok/src/builder/generated_file_header.dart';
import 'package:fombok/src/cli/build_yaml_merger.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:fombok/src/naming/fombok_generated_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/project_paths.dart';

/// The one folder the generated code is allowed to land in (decision 0034).
const String expectedOutputFolder = 'lib/fombok_generated';

/// The registry generated inside [expectedOutputFolder] (decision 0039).
const String expectedRegistryOutput =
    'lib/fombok_generated/fombok_registry.dart';

/// The category subfolders of the generated folder (decision 0067).
const List<String> expectedCategoryFolders = <String>[
  'models',
  'enums',
  'validations',
  'api',
  'translations',
];

/// Reports every output of [buildExtensions] that lands outside the expected
/// generated folder. An empty result means the path is still the decided one.
List<String> outputPathViolations(Map<String, List<String>> buildExtensions) {
  final violations = <String>[];
  if (buildExtensions.isEmpty) {
    violations.add('the builder declares no build extension at all');
  }
  for (final entry in buildExtensions.entries) {
    if (entry.value.isEmpty) {
      violations.add('the build extension of "${entry.key}" has no output');
    }
    for (final output in entry.value) {
      if (!output.startsWith('$expectedOutputFolder/')) {
        violations.add(
          'the build extension of "${entry.key}" writes "$output", which is '
          'outside $expectedOutputFolder',
        );
      }
      if (!output.endsWith('.dart')) {
        violations.add(
          'the build extension of "${entry.key}" writes "$output", '
          'which is not a Dart library',
        );
      }
    }
  }
  return violations;
}

/// The generated Dart libraries of this package that live outside the expected
/// folder. Build caches and the golden text files are not generated libraries
/// of the project, so they are not part of the scan.
List<String> generatedLibrariesOutside(String rootPath) {
  final violations = <String>[];
  final root = Directory(rootPath);
  if (!root.existsSync()) {
    return violations;
  }
  for (final entity in root.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) {
      continue;
    }
    final relative = entity.path
        .substring(rootPath.length + 1)
        .replaceAll(Platform.pathSeparator, '/');
    if (!relative.endsWith('.generated.dart')) {
      continue;
    }
    if (relative.startsWith('.dart_tool/') ||
        relative.startsWith('build/') ||
        relative.startsWith('example/')) {
      continue;
    }
    if (!relative.startsWith('$expectedOutputFolder/')) {
      violations.add(relative);
      continue;
    }
    final inCategory = expectedCategoryFolders.any(
      (category) => relative.startsWith('$expectedOutputFolder/$category/'),
    );
    if (!inCategory) {
      violations.add(relative);
    }
  }
  return violations;
}

void main() {
  group('generated output path sentinel (0051)', () {
    test('the default generated folder is the decided one', () {
      expect(
        FombokGenerateSection.defaultFolder,
        expectedOutputFolder,
        reason:
            'Decision 0034 fixes the generated folder. If the folder really '
            'has to move, this sentinel and decision 0034 must change together.',
      );
      expect(
        generatedFolder,
        expectedOutputFolder,
        reason:
            'The test suite and the package disagree about the generated '
            'folder.',
      );
    });

    test('the registry file name is the decided one', () {
      expect(fombokRegistryFileName, 'fombok_registry.dart');
      expect(
        '$expectedOutputFolder/$fombokRegistryFileName',
        expectedRegistryOutput,
      );
      expect(fombokRegistrySource, 'fombok.yaml');
      expect(fombokRegenerateCommand, 'dart run fombok start -g');
    });

    test('the registry builder writes into the decided folder', () {
      final Builder builder = fombokRegistryBuilderFromProject();
      final extensions = builder.buildExtensions;
      expect(
        extensions.keys,
        <String>['^$fombokConfigFileName'],
        reason:
            'The registry is generated from the configuration file of '
            'decision 0043, so its single input has to stay fombok.yaml.',
      );
      expect(
        extensions['^$fombokConfigFileName'],
        contains(expectedRegistryOutput),
        reason:
            'Decision 0051: this sentinel breaks on purpose when the '
            'buildExtensions output folder changes.',
      );
      expect(
        extensions['^$fombokConfigFileName']!.every(
          (output) => output.startsWith('$expectedOutputFolder/'),
        ),
        isTrue,
      );
      expect(outputPathViolations(extensions), isEmpty);
    });

    test('every source builder output lands in the decided folder', () {
      final Builder builder = fombokSourceBuilderFromProject();
      final extensions = builder.buildExtensions;
      expect(
        extensions,
        isNotEmpty,
        reason:
            'The fombok.yaml of this package enables example classes, so '
            'the source builder must declare one output per enabled entry.',
      );
      expect(
        outputPathViolations(extensions),
        isEmpty,
        reason:
            'Decision 0051: this sentinel breaks on purpose when the '
            'buildExtensions output folder changes.',
      );
      for (final entry in extensions.entries) {
        expect(
          entry.key,
          startsWith('^lib/'),
          reason: 'A source builder input has to be a file under lib/.',
        );
        final sourcePath = entry.key.substring(1);
        expect(entry.value, isNotEmpty);
        final expectedBaseName = FombokGeneratedNames.fileNameFor(sourcePath);
        for (final output in entry.value) {
          expect(output, endsWith('.generated.dart'));
          expect(output, startsWith('$expectedOutputFolder/'));
          expect(output, endsWith('/$expectedBaseName'));
          expect(
            expectedCategoryFolders.any(
              (category) =>
                  output.startsWith('$expectedOutputFolder/$category/'),
            ),
            isTrue,
            reason:
                'Decision 0067: every generated file lives in one of the '
                'category subfolders. The output was $output.',
          );
        }
      }
      final orderSource = 'lib/example/order_model.dart';
      final orderOutputs = extensions['^$orderSource']!;
      expect(
        orderOutputs,
        containsAll(<String>[
          '$expectedOutputFolder/models/example__order_model.generated.dart',
          '$expectedOutputFolder/enums/example__order_model.generated.dart',
          '$expectedOutputFolder/validations/example__order_model.generated.dart',
        ]),
      );
      expect(
        orderOutputs,
        isNot(
          contains(
            '$expectedOutputFolder/api/example__order_model.generated.dart',
          ),
        ),
      );
      final clientOutputs = extensions['^lib/example/user_client.dart']!;
      expect(clientOutputs, <String>[
        '$expectedOutputFolder/api/example__user_client.generated.dart',
      ]);
    });

    test('the builder extensions follow the configured folder', () {
      // The assertion above is only meaningful if it is really driven by the
      // configuration, so the same builders are built for another folder and
      // the sentinel has to complain about them.
      const otherFolder = 'lib/generated_elsewhere';
      final registryExtensions = FombokRegistryBuilder(otherFolder)
          .buildExtensions;
      expect(
        outputPathViolations(registryExtensions),
        isNotEmpty,
        reason: 'A registry generated in $otherFolder has to be reported.',
      );
      expect(registryExtensions['^$fombokConfigFileName'], <String>[
        '$otherFolder/fombok_registry.dart',
      ]);

      final sourceExtensions = FombokSourceBuilder(
        otherFolder,
        const <String, List<String>>{
          '^lib/example/user_model.dart': <String>[
            'lib/example/user_model.generated.dart',
          ],
        },
      ).buildExtensions;
      expect(outputPathViolations(sourceExtensions), isNotEmpty);
    });

    test('the sentinel detector reports every other folder', () {
      for (final folder in <String>[
        'lib/generated',
        'lib/fombok',
        'build/generated',
        'lib/src/generated',
        'generated',
      ]) {
        final violations = outputPathViolations(<String, List<String>>{
          '^$fombokConfigFileName': <String>['$folder/fombok_registry.dart'],
        });
        expect(
          violations,
          isNotEmpty,
          reason: 'The sentinel must report the folder "$folder".',
        );
      }
      expect(
        outputPathViolations(<String, List<String>>{
          '^$fombokConfigFileName': <String>[expectedRegistryOutput],
        }),
        isEmpty,
      );
      expect(outputPathViolations(const <String, List<String>>{}), isNotEmpty);
    });

    test('the configuration template of the CLI names the decided folder', () {
      expect(
        fombokConfigTemplate,
        contains('folder: $expectedOutputFolder'),
        reason:
            'The template written by "fombok start -g" (decision 0043) has '
            'to name the same folder as the default constant, otherwise a new '
            'project silently generates somewhere else.',
      );
      final parsed = FombokConfigParser.parse(fombokConfigTemplate);
      expect(parsed.generate.folder, expectedOutputFolder);
      expect(parsed.generate.mix, isFalse);
    });

    test('the configuration of this package names the decided folder', () {
      final config = FombokConfigParser.parse(
        readProjectFile(fombokConfigFileName),
      );
      expect(config.generate.folder, expectedOutputFolder);
      final resolved = FombokModelDiscovery.resolve(Directory.current, config);
      expect(
        resolved.enabledPaths,
        isNotEmpty,
        reason:
            'This package generates its own example, so discovery must find '
            'at least one model under lib/.',
      );
      for (final path in resolved.enabledPaths) {
        expect(
          FombokGeneratedNames.fileNameFor(path),
          endsWith('.generated.dart'),
        );
        expect(
          FombokGeneratedNames.fileNameFor(path),
          isNot(contains('/')),
          reason: 'Decision 0039: generated names are flat inside the folder.',
        );
      }
    });

    test('the build.yaml of this package declares the builders', () {
      final buildYaml = readProjectFile('build.yaml');
      expect(buildYaml, contains('builder_factories: ["fombokSourceBuilder"]'));
      expect(
        buildYaml,
        contains('builder_factories: ["fombokRegistryBuilder"]'),
      );
      expect(
        RegExp(r'build_to:\s*source').allMatches(buildYaml).length,
        2,
        reason:
            'Both builders write next to the sources, which is what makes '
            'the generated code importable through a package: URI (0034).',
      );
      expect(buildYaml, contains('fombok:fombok_source'));
      expect(buildYaml, contains('fombok:fombok_registry'));
      expect(
        buildYaml,
        contains('- fombok.yaml'),
        reason: 'The builders read the configuration as a build input (0043).',
      );
    });

    test('the CLI build.yaml template enables both builders', () {
      final template = FombokBuildYamlMerger.template();
      expect(template, contains('fombok:fombok_source:'));
      expect(template, contains('fombok:fombok_registry:'));
      expect(template, contains('- fombok.yaml'));
      expect(
        FombokBuildYamlMerger.alreadyMerged(template),
        isTrue,
        reason:
            'The template the installer writes has to be recognised as '
            'already merged, otherwise every run would rewrite the file.',
      );
    });

    test('no generated library of this package lives outside the folder', () {
      final violations = generatedLibrariesOutside(projectRoot.path);
      expect(
        violations,
        isEmpty,
        reason:
            'Every generated library has to be written in '
            '$expectedOutputFolder. These files were found elsewhere: '
            '$violations',
      );
    });

    test('the on disk scan notices a generated library outside the folder', () {
      // The scan above is only worth something if it can actually fail, so it
      // runs here against a scratch tree that carries a stray generated file.
      final scratch = Directory.systemTemp.createTempSync('fombok_sentinel');
      addTearDown(() => scratch.deleteSync(recursive: true));
      Directory('${scratch.path}/lib/generated_elsewhere')
          .createSync(recursive: true);
      File('${scratch.path}/lib/generated_elsewhere/user.generated.dart')
          .writeAsStringSync('// stray\n');
      Directory('${scratch.path}/$expectedOutputFolder/models')
          .createSync(recursive: true);
      File('${scratch.path}/$expectedOutputFolder/models/user.generated.dart')
          .writeAsStringSync('// in the right place\n');
      File('${scratch.path}/$expectedOutputFolder/user.generated.dart')
          .writeAsStringSync('// flat, outside the category folders\n');

      final violations = generatedLibrariesOutside(scratch.path);
      expect(
        violations,
        unorderedEquals(<String>[
          'lib/generated_elsewhere/user.generated.dart',
          '$expectedOutputFolder/user.generated.dart',
        ]),
      );
    });
  });
}
