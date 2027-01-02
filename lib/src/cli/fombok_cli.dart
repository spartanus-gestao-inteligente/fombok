import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fombok/src/builder/fombok_generation_exception.dart';
import 'package:fombok/src/cli/ansi_colors.dart';
import 'package:fombok/src/cli/build_yaml_merger.dart';
import 'package:fombok/src/cli/constructor_syncer.dart';
import 'package:fombok/src/cli/editor_visibility.dart';
import 'package:fombok/src/cli/fombok_watch_loop.dart';
import 'package:fombok/src/cli/generated_artifact_cleaner.dart';
import 'package:fombok/src/cli/pubspec_editor.dart';
import 'package:fombok/src/cli/source_reference_cleaner.dart';
import 'package:fombok/src/cli/watch_formatter.dart';
import 'package:fombok/src/cli/watch_signature.dart';
import 'package:fombok/src/config/fombok_build_diary.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:fombok/src/config/fombok_config_file.dart';
import 'package:fombok/src/config/fombok_config_resolver.dart';
import 'package:fombok/src/config/fombok_config_template.dart';
import 'package:fombok/src/config/fombok_project_config.dart';
import 'package:fombok/src/config/fombok_translations_file.dart';
import 'package:fombok/src/translations/fombok_translations_names.dart';
import 'package:fombok/src/util/safe_file_writer.dart';
import 'package:fombok/src/version/dart_executable.dart';
import 'package:fombok/src/version/fombok_bundle.dart';
import 'package:fombok/src/version/fombok_version_floor_exception.dart';
import 'package:fombok/src/version/fombok_versions.dart';
import 'package:fombok/src/version/runtime_floor.dart';
import 'package:path/path.dart' as p;

/// Runs a tool in the project, for example `dart pub get`.
///
/// [command] is the executable followed by its arguments; the future
/// completes with the exit code of the process.
typedef FombokToolRunner = Future<int> Function(List<String> command);

/// Runs one build tool in the project, draining its standard output and
/// standard error through the callbacks while the process runs.
///
/// [command] is the executable followed by its arguments; the future completes
/// with the exit code of the process. The watcher passes discard callbacks
/// (decision 0084).
typedef FombokWatchRunner = Future<int> Function(
  List<String> command,
  void Function(String line) onStdoutLine,
  void Function(String line) onStderrLine,
);

/// Asks a yes or no question and answers false on anything but yes.
///
/// [question] is the prompt written before reading the answer.
typedef FombokQuestion = Future<bool> Function(String question);

/// The command line of Fombok (decisions 0016 and 0045):
///
///     fombok start -g   install: scan, warn, remove, add fombok, template, generate
///     fombok start      the watcher, in the foreground, until Control C
///     fombok upgrade    move the vendored libraries and report what changed
///
/// The CLI reads `pubspec.yaml`, `fombok.yaml` and the project state under
/// [projectRoot], writes only after explicit confirmation where the install
/// replaces packages, runs every tool through [FombokToolRunner] (defaulting
/// to the Dart executable of the running Flutter SDK) and checks the version
/// floor before any command (decisions 0054 and 0036). It never changes
/// generation behavior; the builders do.
class FombokCli {
  /// Creates the CLI bound to [projectRoot] and the injectable seams.
  ///
  /// [projectRoot] defaults to the current directory. [out] and [err] are the
  /// output sinks (stdout and stderr by default), [question] asks for
  /// confirmation (stdin by default), [runTool] runs external commands
  /// ([FombokToolRunner]), [watchRunner] runs one watcher build and drains
  /// its output ([FombokWatchRunner]) and [flutterVersion] and
  /// [dartExecutable] inject the version and the Dart binary for tests.
  /// [watchPollInterval], [watchDebounce] and [watchStop] are the watcher
  /// seams of decision 0084. [useColors] forces or disables ANSI colours;
  /// when omitted the terminal and `NO_COLOR` decide. All seams are optional.
  FombokCli({
    Directory? projectRoot,
    StringSink? out,
    StringSink? err,
    FombokQuestion? question,
    FombokToolRunner? runTool,
    FombokWatchRunner? watchRunner,
    Duration? watchPollInterval,
    Duration? watchDebounce,
    Future<void>? watchStop,
    String? flutterVersion,
    String? dartExecutable,
    bool? useColors,
  }) : projectRoot = projectRoot ?? Directory.current,
       _flutterVersion = flutterVersion,
       _dartExecutable = dartExecutable ?? fombokDartExecutable(),
       _out = out ?? stdout,
       _err = err ?? stderr,
       _question = question ?? _askOnStdin,
       _runTool = runTool ?? _startTool,
       _watchPollInterval =
           watchPollInterval ?? const Duration(milliseconds: 400),
       _watchDebounce = watchDebounce ?? const Duration(milliseconds: 150),
       _watchStop = watchStop,
       _useColors = useColors {
    _runWatch = watchRunner ?? _startWatchTool;
  }

  /// Root folder of the project the CLI operates on.
  final Directory projectRoot;

  final StringSink _out;
  final StringSink _err;
  final FombokQuestion _question;
  final FombokToolRunner _runTool;
  late final FombokWatchRunner _runWatch;
  final Duration _watchPollInterval;
  final Duration _watchDebounce;
  final Future<void>? _watchStop;
  final bool? _useColors;
  Process? _activeWatchProcess;

  /// Injectable Flutter version of the floor check (decisions 0054 and 0036).
  final String? _flutterVersion;

  /// Absolute path of the Dart executable of the running SDK (decision 0069).
  final String _dartExecutable;

  static const String _yellow = '\x1b[33m';
  static const String _reset = '\x1b[0m';

  /// Help text printed for `fombok --help` and for a missing or unknown
  /// command.
  static const String usage = '''
Fombok, the Flutter data layer in one package.

Usage:
  fombok start -g   Install Fombok in this project: reads pubspec.yaml, warns
                    about dart_mappable, retrofit and dio, asks for
                    confirmation, replaces them with fombok, runs pub get,
                    creates fombok.yaml and runs the first generation pass.
                    Every eligible model under lib/ is discovered and
                    generated automatically; fombok.yaml only lists what to
                    exclude, per file overrides and the generator switches.
  fombok start      Watch the project and regenerate on save. Requires
                    fombok start -g first. Control C ends it.
  fombok upgrade    Move the vendored libraries to their latest compatible
                    version and report what changed.
  fombok --help     Show this help.
  fombok --version  Show the version of this build.''';

  /// Runs the command line with [arguments] and returns the process exit
  /// code.
  ///
  /// Arguments are the command (`start`, `start -g`, `upgrade`, `--help`,
  /// `--version`) followed by its flags. Returns 0 on success, 64 on a bad
  /// command or option, 65 on a configuration error, 66 on a missing project
  /// file, 70 on the version floor and the failing tool code when an external
  /// tool fails.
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
    ensureRuntimeSupported(flutterVersion: _flutterVersion);
    final pubspec = File(p.join(projectRoot.path, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      _err.writeln(
        'No pubspec.yaml in ${projectRoot.path}. Run fombok start -g from the '
        'Flutter project root.',
      );
      return 66;
    }

    final editor = PubspecEditor.parse(pubspec.readAsStringSync());
    final present = fombokReplacedAllPackages
        .where(editor.allPackages.contains)
        .toList(growable: false);
    final hasFombok = editor.allPackages.contains(fombokPackageName);

    if (present.isNotEmpty) {
      _out..writeln(
        '$_yellow'
        'Fombok replaces ${present.join(', ')}: Fombok ships its own copies '
        'of dart_mappable, retrofit and dio plus their builders, so they '
        'cannot stay in the project and will be removed.'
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
      FombokSafeFileWriter.writeString(
        projectRoot.path,
        pubspec.path,
        edit.content,
      );
      _out.writeln(
        'Removed ${edit.removed.join(', ')} and '
        '${edit.added ? 'added fombok ^$fombokPackageVersion' : 'kept fombok'}.',
      );
      final cleanup = FombokGeneratedCleaner.clean(projectRoot);
      _out.writeln(
        'Removed ${cleanup.removedFiles.length} generated file(s) left by the '
        'replaced libraries.',
      );
      for (final path in cleanup.removedFiles) {
        _out.writeln('  $path');
      }
      if (cleanup.cleanedSources.isNotEmpty) {
        _out.writeln(
          'Cleaned part directives from '
          '${cleanup.cleanedSources.length} source file(s):',
        );
        for (final entry in cleanup.cleanedSources.entries) {
          _out.writeln('  ${entry.key}: ${entry.value.join(', ')}');
        }
      } else {
        _out.writeln('No part directive had to be cleaned.');
      }
      final sourceCleanup = FombokSourceCleaner.clean(
        projectRoot,
        removedPackages: present.toSet(),
      );
      if (sourceCleanup.cleanedFiles.isNotEmpty) {
        _out.writeln(
          'Cleaned source references in '
          '${sourceCleanup.cleanedFiles.length} file(s):',
        );
        for (final entry in sourceCleanup.cleanedFiles.entries) {
          _out.writeln('  ${entry.key}: ${entry.value.join(', ')}');
        }
      } else {
        _out.writeln(
          'No source references to the removed libraries needed cleanup.',
        );
      }
      if (sourceCleanup.manualDioFiles.isNotEmpty) {
        _out.writeln(
          'Manual migration needed (files that still import package:dio):',
        );
        for (final path in sourceCleanup.manualDioFiles) {
          _out.writeln('  $path');
        }
      } else {
        _out.writeln('No file needs manual migration.');
      }
    } else if (!hasFombok) {
      final confirmed = await _question(
        'Install fombok ^$fombokPackageVersion in this project? [y/N] ',
      );
      if (!confirmed) {
        _out.writeln('Nothing was changed.');
        return 1;
      }
      final edit = editor.replaceWithFombok(
        names: const [],
        constraint: '^$fombokPackageVersion',
      );
      FombokSafeFileWriter.writeString(
        projectRoot.path,
        pubspec.path,
        edit.content,
      );
      _out.writeln('Added fombok ^$fombokPackageVersion.');
    } else {
      _out.writeln(
        'fombok is already in pubspec.yaml and the replaced packages are '
        'gone. Nothing to change in the pubspec.',
      );
    }

    if (FombokConfigFile.writeTemplate(projectRoot)) {
      _out.writeln(
        'Created $fombokConfigFileName: every eligible model under lib/ is '
        'generated automatically; list what to exclude there.',
      );
    } else {
      _out.writeln('$fombokConfigFileName already exists and was kept.');
    }

    final installedConfig = FombokConfigFile.read(projectRoot);
    if (fombokEnsureTranslationsTemplate(projectRoot, installedConfig)) {
      _out.writeln(
        'Created $fombokTranslationsFileName with the language template. '
        'Fill the translations; the map is generated on the next pass.',
      );
    }
    final visibility = FombokEditorVisibility.apply(
      projectRoot.path,
      installedConfig,
    );
    if (visibility.changed) {
      _out.writeln(
        installedConfig.generatedFilesVisible
            ? 'Revealed ${installedConfig.generate.folder} in the editor '
                  'settings.'
            : 'Hid ${installedConfig.generate.folder} in the editor settings.',
      );
    }

    // build_runner is the driver of the generation pass (decision 0045), so
    // the install guarantees it in dev_dependencies without touching the
    // entries the developer already wrote.
    final pubspecText = pubspec.readAsStringSync();
    final withBuildRunner = PubspecEditor.parse(pubspecText)
        .ensureDevDependency('build_runner', '^2.17.1');
    if (withBuildRunner.changed) {
      FombokSafeFileWriter.writeString(
        projectRoot.path,
        pubspec.path,
        withBuildRunner.content,
      );
      _out.writeln('Added build_runner to dev_dependencies.');
    }

    // build.yaml enables fombok:fombok_source and fombok:fombok_registry on
    // the default target and lists fombok.yaml among the target sources
    // (decision 0039). The merge is idempotent.
    final buildYamlFile = File(p.join(projectRoot.path, 'build.yaml'));
    final existingBuild = buildYamlFile.existsSync()
        ? buildYamlFile.readAsStringSync()
        : null;
    if (FombokBuildYamlMerger.alreadyMerged(
      existingBuild,
      translations: installedConfig.generate.translations,
    )) {
      _out.writeln('build.yaml already enables the Fombok builders.');
    } else {
      FombokSafeFileWriter.writeString(
        projectRoot.path,
        buildYamlFile.path,
        FombokBuildYamlMerger.merge(
          existingBuild,
          translations: installedConfig.generate.translations,
        ),
      );
      _out.writeln(
        existingBuild == null
            ? 'Created build.yaml with the Fombok builders and fombok.yaml '
                  'in the target sources.'
            : 'Merged the Fombok builders and fombok.yaml into build.yaml.',
      );
    }

    _out.writeln('Running dart pub get...');
    final pubGet = await _runTool([_dartExecutable, 'pub', 'get']);
    if (pubGet != 0) {
      _err.writeln(
        'dart pub get failed with exit code $pubGet. Fix that and run '
        '"fombok start -g" again.',
      );
      return pubGet;
    }

    try {
      final constructorSync = FombokConstructorSyncer.sync(
        projectRoot: projectRoot,
        config: installedConfig,
      );
      if (constructorSync.updatedFiles.isNotEmpty) {
        _out.writeln(
          'Updated constructors in ${constructorSync.updatedFiles.length} '
          'model file(s).',
        );
      }
    } on FombokGenerationException catch (error) {
      _err.writeln(error.message);
      _err.writeln('Fix the model and run "fombok start -g" again.');
      return 65;
    }

    _out.writeln('Running the first generation pass...');
    final build = await _runTool([
      _dartExecutable,
      'run',
      'build_runner',
      'build',
    ]);
    if (build != 0) {
      _err.writeln(
        'The first generation pass failed with exit code $build. The pubspec '
        'and fombok.yaml are already written; fix the error and run '
        '"fombok start -g" again.',
      );
      return build;
    }

    _out.writeln(
      'Fombok is installed. Review $fombokConfigFileName if you need to '
      'exclude something or adjust a file, then run "fombok start" to watch '
      'and regenerate on save.',
    );
    return 0;
  }

  // ------------------------------------------------------------------- start

  Future<int> _watch() async {
    ensureRuntimeSupported(flutterVersion: _flutterVersion);
    final pubspec = File(p.join(projectRoot.path, 'pubspec.yaml'));
    final hasFombok =
        pubspec.existsSync() &&
        PubspecEditor.parse(pubspec.readAsStringSync()).allPackages
            .contains(fombokPackageName);
    if (!FombokConfigFile.exists(projectRoot) || !hasFombok) {
      _err.writeln(
        'This project is not installed with Fombok yet. Run '
        '"fombok start -g" first.',
      );
      return 1;
    }

    final config = FombokConfigFile.read(projectRoot);
    if (config.generate.translations) {
      _ensureTranslationsSetup(config);
    }
    // Decision 0083: the builder manifest keeps the analyzer out of the
    // watcher wrapper. Without a manifest yet, a light text scanner runs.
    final resolved = FombokConfigResolver.resolve(projectRoot, config);
    FombokEditorVisibility.apply(projectRoot.path, config);
    _reportConfig(resolved);
    if (resolved.missingEntries.isNotEmpty) {
      for (final path in resolved.missingEntries) {
        _err.writeln(
          '$fombokConfigFileName lists "$path" in classes, and it no longer '
          'resolves to a file. It was probably renamed, moved or deleted. '
          'Fix the entry and run again.',
        );
      }
      return 66;
    }

    // Decision 0044: when the process died and the generated folder is older
    // than the last source change, say that the watcher was not running
    // before starting the new one.
    if (_generatedIsStale(resolved)) {
      _out.writeln(
        'The generated folder is older than fombok.yaml or an eligible model. '
        'The watcher was not running, so the generated code is stale; the '
        'watch below regenerates it now.',
      );
    }
    _out.writeln(
      'Starting the watcher. Keep this terminal open; Control C ends it.',
    );
    final colors = _useColors != null
        ? FombokAnsi(enabled: _useColors)
        : FombokAnsi.resolve(
            isTerminal:
                identical(_out, stdout) &&
                stdout.hasTerminal &&
                stdout.supportsAnsiEscapes,
          );
    final formatter = FombokWatchFormatter(
      out: _out,
      err: _err,
      colors: colors,
      snapshot: () => fombokSnapshotGeneratedFiles(
        projectRoot: projectRoot.path,
        generatedFolder: config.generate.folder,
      ),
    );
    final stop = Completer<void>();
    StreamSubscription<ProcessSignal>? signalSubscription;
    final injectedStop = _watchStop;
    if (injectedStop != null) {
      unawaited(
        injectedStop.then((_) {
          if (!stop.isCompleted) {
            stop.complete();
          }
        }),
      );
    } else {
      try {
        signalSubscription = ProcessSignal.sigint.watch().listen((_) {
          if (!stop.isCompleted) {
            stop.complete();
          }
          _activeWatchProcess?.kill();
        });
      } on UnsupportedError {
        // The platform cannot watch SIGINT; the loop still ends with the
        // process.
      }
    }
    final loop = FombokWatchLoop(
      signature: () =>
          fombokWatchSignature(projectRoot: projectRoot, config: config),
      runBuild: () async {
        FombokBuildDiary.clear(projectRoot);
        final FombokConfig currentConfig;
        try {
          currentConfig = FombokConfigFile.read(projectRoot);
          if (currentConfig.generate.translations) {
            _ensureTranslationsSetup(currentConfig);
          }
          FombokConstructorSyncer.sync(
            projectRoot: projectRoot,
            config: currentConfig,
          );
        } on FombokConfigException catch (error) {
          _writeBuildFailure(projectRoot, error.message);
          return 1;
        } on FombokGenerationException catch (error) {
          _writeBuildFailure(projectRoot, error.message);
          return 1;
        }
        return _runWatch(
          [_dartExecutable, 'run', 'build_runner', 'build'],
          (line) {},
          (line) {},
        );
      },
      onBuildStarted: formatter.beginBuild,
      onBuildFinished: (exitCode) {
        formatter.finishBuild(
          exitCode: exitCode,
          diary: exitCode == 0 ? null : FombokBuildDiary.read(projectRoot),
        );
      },
      stop: stop.future,
      pollInterval: _watchPollInterval,
      debounce: _watchDebounce,
    );
    try {
      return await loop.run();
    } finally {
      await signalSubscription?.cancel();
      _activeWatchProcess?.kill();
    }
  }

  void _reportConfig(FombokProjectConfig resolved) {
    final enabled = resolved.enabledPaths;
    if (enabled.isEmpty) {
      _out.writeln(
        'No eligible model was found under lib/, so nothing will be '
        'generated.',
      );
    } else {
      _out.writeln('Fombok will generate ${enabled.length} file(s):');
      for (final path in enabled) {
        _out.writeln('  $path');
      }
    }
    for (final conflict in resolved.excludedConflicts) {
      _out..writeln(
        '$_yellow'
        '$conflict is listed in classes and also in exclude. Exclude wins, '
        'so the file is not generated.'
        '$_reset',
      );
    }
  }

  // ----------------------------------------------------------------- upgrade

  Future<int> _runUpgrade() async {
    ensureRuntimeSupported(flutterVersion: _flutterVersion);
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
      _out.writeln('  ${library.name} ${library.version} (${library.license})');
    }
    // Decision 0045: move fombok to the newest compatible version and report
    // what moved. Idempotent: with nothing newer it reports no change.
    if (installed == null || !_pubspecHasFombok()) {
      _out.writeln('Nothing newer to move. No change.');
      return 0;
    }
    _out.writeln('Running dart pub upgrade fombok...');
    final code = await _runTool([_dartExecutable, 'pub', 'upgrade', 'fombok']);
    if (code != 0) {
      _err.writeln(
        'dart pub upgrade fombok failed with exit code $code. Nothing was '
        'changed.',
      );
      return code;
    }
    final updated = _installedFombokVersion();
    if (updated == null) {
      _out.writeln('Nothing newer to move. No change.');
      return 0;
    }
    final order = _compareVersions(updated, installed);
    if (order > 0) {
      _out.writeln('Moved fombok from $installed to $updated.');
    } else if (order == 0) {
      _out.writeln('fombok $updated is already installed. No change.');
    } else {
      _out.writeln(
        'The resolved version $updated is older than $installed; keeping '
        'fombok $installed. No change.',
      );
    }
    return 0;
  }

  /// Compares two dotted version strings numerically. Returns a positive
  /// number when [left] is newer than [right], zero when equal and a negative
  /// number when older.
  static int _compareVersions(String left, String right) {
    List<int> numbers(String value) =>
        FombokVersions.numberIn(value)
            .split('.')
            .map((part) => int.tryParse(part) ?? 0)
            .toList(growable: false);
    final a = numbers(left);
    final b = numbers(right);
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) {
        return x.compareTo(y);
      }
    }
    return 0;
  }

  bool _pubspecHasFombok() {
    final pubspec = File(p.join(projectRoot.path, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      return false;
    }
    return PubspecEditor.parse(pubspec.readAsStringSync()).allPackages
        .contains(fombokPackageName);
  }

  /// Whether the generated folder is missing or older than fombok.yaml or an
  /// enabled model (decision 0044).
  bool _generatedIsStale(FombokProjectConfig resolved) {
    final config = resolved.config;
    if (resolved.enabledPaths.isEmpty) {
      return false;
    }
    final generatedFolder = Directory(
      p.join(projectRoot.path, config.generate.folder),
    );
    if (!generatedFolder.existsSync()) {
      return true;
    }
    DateTime? newestSource;
    DateTime? newestGenerated;
    final configFile = FombokConfigFile.fileIn(projectRoot);
    if (configFile.existsSync()) {
      newestSource = configFile.lastModifiedSync();
    }
    for (final path in resolved.enabledPaths) {
      final file = File(p.join(projectRoot.path, path));
      if (file.existsSync()) {
        final modified = file.lastModifiedSync();
        if (newestSource == null || modified.isAfter(newestSource)) {
          newestSource = modified;
        }
      }
    }
    for (final entity in generatedFolder.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final modified = entity.lastModifiedSync();
      if (newestGenerated == null || modified.isAfter(newestGenerated)) {
        newestGenerated = modified;
      }
    }
    if (newestGenerated == null) {
      return true;
    }
    if (newestSource == null) {
      return false;
    }
    return newestGenerated.isBefore(newestSource);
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
      final packages = (json['packages'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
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
              p
                  .relative(entity.path, from: projectRoot.path)
                  .replaceAll('\\', '/'),
            );
            break;
          }
        }
      }
    }
    found.sort();
    return found;
  }

  void _ensureTranslationsSetup(FombokConfig config) {
    if (fombokEnsureTranslationsTemplate(projectRoot, config)) {
      _out.writeln(
        'Created $fombokTranslationsFileName with the language template. '
        'Fill the translations; the watcher regenerates the map on save.',
      );
    }
    final buildYamlFile = File(p.join(projectRoot.path, 'build.yaml'));
    final existing = buildYamlFile.existsSync()
        ? buildYamlFile.readAsStringSync()
        : null;
    if (!FombokBuildYamlMerger.alreadyMerged(existing, translations: true)) {
      FombokSafeFileWriter.writeString(
        projectRoot.path,
        buildYamlFile.path,
        FombokBuildYamlMerger.merge(existing, translations: true),
      );
    }
  }

  void _writeBuildFailure(Directory projectRoot, String message) {
    FombokBuildDiary.failure(<FombokBuildDiaryError>[
      FombokBuildDiaryError(file: _fileInMessage(message), message: message),
    ]).write(projectRoot);
  }

  static String? _fileInMessage(String message) {
    final match = RegExp(r'([A-Za-z0-9_./\\-]+\.dart)').firstMatch(message);
    if (match == null) {
      return null;
    }
    return match.group(1)!.replaceAll('\\', '/');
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

  Future<int> _startWatchTool(
    List<String> command,
    void Function(String line) onStdoutLine,
    void Function(String line) onStderrLine,
  ) async {
    final process = await Process.start(
      command.first,
      command.skip(1).toList(),
    );
    _activeWatchProcess = process;
    try {
      final stdoutDone = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach(onStdoutLine);
      final stderrDone = process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach(onStderrLine);
      final code = await process.exitCode;
      await stdoutDone;
      await stderrDone;
      return code;
    } finally {
      if (identical(_activeWatchProcess, process)) {
        _activeWatchProcess = null;
      }
    }
  }
}
