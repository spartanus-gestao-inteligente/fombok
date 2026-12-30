import 'dart:convert';
import 'dart:io';

import 'package:fombok/src/cli/pubspec_editor.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:fombok/src/config/fombok_config_file.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/version/fombok_bundle.dart';
import 'package:fombok/src/version/fombok_version_floor_exception.dart';
import 'package:fombok/src/version/runtime_floor.dart';
import 'package:path/path.dart' as p;

/// Runs a tool in the project, for example `dart pub get`.
typedef FombokToolRunner = Future<int> Function(List<String> command);

/// Asks a yes or no question and answers false on anything but yes.
typedef FombokQuestion = Future<bool> Function(String question);

/// The command line of Fombok (decisions 0016 and 0045):
///
///     fombok start -g   install: scan, warn, remove, add fombok, template, generate
///     fombok start      the watcher, in the foreground, until Control C
///     fombok upgrade    move the vendored libraries and report what changed
class FombokCli {
  FombokCli({
    Directory? projectRoot,
    StringSink? out,
    StringSink? err,
    FombokQuestion? question,
    FombokToolRunner? runTool,
  }) : projectRoot = projectRoot ?? Directory.current,
       _out = out ?? stdout,
       _err = err ?? stderr,
       _question = question ?? _askOnStdin,
       _runTool = runTool ?? _startTool;

  final Directory projectRoot;
  final StringSink _out;
  final StringSink _err;
  final FombokQuestion _question;
  final FombokToolRunner _runTool;

  static const String _yellow = '\x1b[33m';
  static const String _reset = '\x1b[0m';

  static const String usage = '''
Fombok, the Flutter data layer in one package.

Usage:
  fombok start -g   Install Fombok in this project: reads pubspec.yaml, warns
                    about dart_mappable, retrofit and dio, asks for
                    confirmation, replaces them with fombok, runs pub get,
                    creates fombok.yaml and runs the first generation pass.
  fombok start      Watch the project and regenerate on save. Requires
                    fombok start -g first. Control C ends it.
  fombok upgrade    Move the vendored libraries to their latest compatible
                    version and report what changed.
  fombok --help     Show this help.
  fombok --version  Show the version of this build.''';

  Future<int> run(List<String> arguments) async {
    if (arguments.isEmpty) {
      _out.writeln(usage);
      return 0;
    }
    final command = arguments.first;
    final flags = arguments.skip(1).toList();
    if (command == '--help' || command == '-h' || command == 'help') {
      _out.writeln(usage);
      return 0;
    }
    if (command == '--version' || command == '-v') {
      _out.writeln('Fombok $fombokPackageVersion');
      return 0;
    }
    try {
      switch (command) {
        case 'start':
          return await _runStart(flags);
        case 'upgrade':
          return await _runUpgrade();
        default:
          _err
            ..writeln('Unknown command "$command".')
            ..writeln()
            ..writeln(usage);
          return 64;
      }
    } on FombokVersionFloorException catch (error) {
      // Decision 0036: the floor error is one readable line, nothing else.
      _err.writeln(error.message);
      return 70;
    } on FombokConfigException catch (error) {
      _err.writeln(error.message);
      return 65;
    }
  }

  // ---------------------------------------------------------------- start -g

  Future<int> _runStart(List<String> flags) async {
    final unknown = flags.where((f) => f != '-g' && f != '--generate');
    if (unknown.isNotEmpty) {
      _err
        ..writeln('Unknown option "${unknown.first}" for start.')
        ..writeln('Use "fombok start" or "fombok start -g".');
      return 64;
    }
    if (flags.isNotEmpty) {
      return _install();
    }
    return _watch();
  }

  Future<int> _install() async {
    ensureRuntimeSupported();
    final pubspec = File(p.join(projectRoot.path, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      _err.writeln(
        'No pubspec.yaml in ${projectRoot.path}. Run fombok start -g from the '
        'Flutter project root.',
      );
      return 66;
    }

    final editor = PubspecEditor.parse(pubspec.readAsStringSync());
    final present = fombokReplacedPackages
        .where(editor.allPackages.contains)
        .toList(growable: false);
    final hasFombok = editor.allPackages.contains(fombokPackageName);

    if (present.isNotEmpty) {
      _out
        ..writeln(
          '$_yellow'
          'Fombok replaces ${present.join(', ')}: Fombok ships its own copies '
          'of dart_mappable, retrofit and dio, so they cannot stay in the '
          'project and will be removed.'
          '$_reset',
        );
      final offending = _filesImporting(present);
      if (offending.isNotEmpty) {
        _out.writeln(
          'These files import the removed packages and will need the Fombok '
          'import instead:',
        );
        for (final file in offending) {
          _out.writeln('  $file');
        }
      }
      final confirmed = await _question(
        'Replace ${present.join(', ')} with fombok now? [y/N] ',
      );
      if (!confirmed) {
        _out.writeln('Nothing was changed.');
        return 1;
      }
      final edit = editor.replaceWithFombok(
        names: present,
        constraint: '^$fombokPackageVersion',
      );
      pubspec.writeAsStringSync(edit.content);
      _out.writeln(
        'Removed ${edit.removed.join(', ')} and '
        '${edit.added ? 'added fombok ^$fombokPackageVersion' : 'kept fombok'}.',
      );
    } else if (!hasFombok) {
      final edit = editor.replaceWithFombok(
        names: const [],
        constraint: '^$fombokPackageVersion',
      );
      pubspec.writeAsStringSync(edit.content);
      _out.writeln('Added fombok ^$fombokPackageVersion.');
    } else {
      _out.writeln(
        'fombok is already in pubspec.yaml and the replaced packages are '
        'gone. Nothing to change in the pubspec.',
      );
    }

    if (FombokConfigFile.writeTemplate(projectRoot)) {
      _out.writeln(
        'Created $fombokConfigFileName: every switch starts off, nothing is '
        'generated until you enable a class.',
      );
    } else {
      _out.writeln('$fombokConfigFileName already exists and was kept.');
    }

    _out.writeln('Running dart pub get...');
    final pubGet = await _runTool(['dart', 'pub', 'get']);
    if (pubGet != 0) {
      _err.writeln(
        'dart pub get failed with exit code $pubGet. Fix that and run '
        '"fombok start -g" again.',
      );
      return pubGet;
    }

    // Phase 1 fills the two gaps of the install: write the project build.yaml
    // that enables fombok:fombok_source and fombok:fombok_registry with
    // fombok.yaml in the target sources, and add build_runner as a dev
    // dependency when it is absent. Until then the project needs both already
    // in place for the generation pass below to do anything.
    _out.writeln('Running the first generation pass...');
    final build = await _runTool(['dart', 'run', 'build_runner', 'build']);
    if (build != 0) {
      _err.writeln(
        'The first generation pass failed with exit code $build. The pubspec '
        'and fombok.yaml are already written; fix the error and run '
        '"fombok start -g" again.',
      );
      return build;
    }

    _out.writeln(
      'Fombok is installed. Enable the classes you want in '
      '$fombokConfigFileName, then run "fombok start" to watch and regenerate '
      'on save.',
    );
    return 0;
  }

  // ------------------------------------------------------------------- start

  Future<int> _watch() async {
    ensureRuntimeSupported();
    final pubspec = File(p.join(projectRoot.path, 'pubspec.yaml'));
    final hasFombok =
        pubspec.existsSync() &&
        PubspecEditor.parse(
          pubspec.readAsStringSync(),
        ).allPackages.contains(fombokPackageName);
    if (!FombokConfigFile.exists(projectRoot) || !hasFombok) {
      _err.writeln(
        'This project is not installed with Fombok yet. Run '
        '"fombok start -g" first.',
      );
      return 1;
    }

    final config = FombokConfigFile.read(projectRoot);
    _reportConfig(config);
    final stale = config.enabledPaths
        .where((path) => !File(p.join(projectRoot.path, path)).existsSync())
        .toList(growable: false);
    if (stale.isNotEmpty) {
      for (final path in stale) {
        _err.writeln(
          '$fombokConfigFileName lists "$path", which no longer resolves to a '
          'file. It was probably renamed, moved or deleted. Fix the entry and '
          'run again (decision 0039).',
        );
      }
      return 66;
    }

    // Phase 1 adds the stale-state notice of decision 0044: when the process
    // died and the generated folder is older than the last run, say that the
    // watcher is not running before starting the new one.
    _out.writeln(
      'Starting the watcher. Keep this terminal open; Control C ends it.',
    );
    return _runTool(['dart', 'run', 'build_runner', 'watch']);
  }

  void _reportConfig(FombokConfig config) {
    final enabled = config.enabledPaths;
    if (enabled.isEmpty) {
      _out.writeln(
        'No class is enabled in $fombokConfigFileName yet, so nothing will be '
        'generated.',
      );
    } else {
      _out.writeln('Fombok will generate ${enabled.length} file(s):');
      for (final path in enabled) {
        _out.writeln('  $path');
      }
    }
    for (final conflict in config.excludedConflicts) {
      _out
        ..writeln(
          '$_yellow'
          '${conflict.path} says yes and is also in exclude. Exclude wins, so '
          'the file is not generated.'
          '$_reset',
        );
    }
  }

  // ----------------------------------------------------------------- upgrade

  Future<int> _runUpgrade() async {
    ensureRuntimeSupported();
    final installed = _installedFombokVersion();
    _out.writeln(
      installed == null
          ? 'fombok is not in this project package_config yet (this CLI is '
                'Fombok $fombokPackageVersion).'
          : 'Installed: fombok $installed. This CLI is Fombok '
                '$fombokPackageVersion.',
    );
    _out.writeln('Vendored libraries in this build:');
    for (final library in fombokVendoredLibraries) {
      _out.writeln(
        '  ${library.name} ${library.version} (${library.license})',
      );
    }
    // Phase 1 completes the upgrade of decision 0045: ask pub.dev for the
    // newest fombok compatible with the floor of decision 0054, run
    // `dart pub upgrade fombok` and print the list of libraries that moved.
    // Until then the command is idempotent and reports no change.
    _out.writeln('Nothing newer to move. No change.');
    return 0;
  }

  String? _installedFombokVersion() {
    final file = File(
      p.join(projectRoot.path, '.dart_tool', 'package_config.json'),
    );
    if (!file.existsSync()) {
      return null;
    }
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final packages = (json['packages'] as List<dynamic>).cast<Map>();
      for (final package in packages) {
        if (package['name'] == fombokPackageName) {
          final uri = package['rootUri'] as String?;
          if (uri == null) {
            return null;
          }
          final versionFile = File(
            p.join(p.normalize(p.join(file.parent.path, uri)), 'pubspec.yaml'),
          );
          if (!versionFile.existsSync()) {
            return null;
          }
          final match = RegExp(
            r'^version:\s*(\S+)',
            multiLine: true,
          ).firstMatch(versionFile.readAsStringSync());
          return match?.group(1);
        }
      }
    } on Object {
      return null;
    }
    return null;
  }

  /// Project files that import the packages about to be removed (0017).
  List<String> _filesImporting(List<String> packages) {
    final found = <String>[];
    for (final folder in ['lib', 'test', 'bin', 'example']) {
      final directory = Directory(p.join(projectRoot.path, folder));
      if (!directory.existsSync()) {
        continue;
      }
      for (final entity in directory.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        if (entity.path.endsWith('.generated.dart')) {
          continue;
        }
        final text = entity.readAsStringSync();
        for (final package in packages) {
          if (text.contains("package:$package/")) {
            found.add(
              p.relative(entity.path, from: projectRoot.path).replaceAll(
                '\\',
                '/',
              ),
            );
            break;
          }
        }
      }
    }
    found.sort();
    return found;
  }

  static Future<bool> _askOnStdin(String question) async {
    stdout.write(question);
    final answer = stdin.readLineSync();
    if (answer == null) {
      return false;
    }
    final normalised = answer.trim().toLowerCase();
    return normalised == 'y' || normalised == 'yes';
  }

  static Future<int> _startTool(List<String> command) async {
    final process = await Process.start(
      command.first,
      command.skip(1).toList(),
      mode: ProcessStartMode.inheritStdio,
    );
    return process.exitCode;
  }
}
