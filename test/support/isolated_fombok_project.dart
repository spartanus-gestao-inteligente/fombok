/// Runs the real Fombok generator inside an isolated copy of this package.
///
/// The golden tests of decision 0051 compare the generated text, so the suite
/// has to produce that text itself instead of trusting whatever happens to sit
/// in `lib/fombok_generated` on the machine running the tests. The copy lives
/// outside the repository, so no test ever mutates the working tree, and a
/// fresh clone can still run the suite end to end.
///
/// The copy is driven by the real `build_runner`, which is what a consumer
/// project runs, so the `buildExtensions` of the two builders, the reading of
/// `fombok.yaml` and the registry generation are all exercised for real.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:path/path.dart' as p;

import 'project_paths.dart';

/// How long one generator run may take before the harness gives up.
const Duration generationTimeout = Duration(minutes: 5);

/// Folders of the package that never enter the isolated copy.
const List<String> excludedFromCopy = <String>[
  '.git',
  '.dart_tool',
  'build',
  'test',
  'example/.dart_tool',
  'example/build',
  generatedFolder,
];

/// The result of one generator run.
class GenerationResult {
  const GenerationResult({required this.exitCode, required this.output});

  /// Exit code of the generator process, 0 on success.
  final int exitCode;

  /// Standard output and standard error of the process, joined.
  final String output;

  /// Whether the generator finished with success.
  bool get succeeded => exitCode == 0;

  /// The failure text a test reports when the run was not successful.
  String get describe => 'exit code $exitCode\n$output';
}

/// One optional override entry of `classes` written into the isolated
/// `fombok.yaml` (decision 0060).
class IsolatedClassEntry {
  const IsolatedClassEntry({
    required this.path,
    this.caseStyle = 'upperSnake',
    this.override = const <String, String>{},
  });

  /// Project relative path of the source file, for example `lib/example/x.dart`.
  final String path;

  /// The `caseStyle` of the entry: upperSnake, lowerSnake, camel or asIs.
  final String caseStyle;

  /// The enum escape hatch of decision 0041: member name to wire value.
  final Map<String, String> override;

  /// The YAML text of this entry, indented for the `classes` list.
  ///
  /// Override keys and values are always written as double quoted YAML strings,
  /// because a bare value such as `123` or `yes` would be read by YAML as a
  /// number or a boolean instead of the wire text the developer meant.
  String toYaml() {
    final buffer = StringBuffer()
      ..writeln('  - path: $path')
      ..writeln('    caseStyle: $caseStyle');
    if (override.isNotEmpty) {
      buffer.writeln('    override:');
      for (final entry in override.entries) {
        buffer.writeln(
          '      ${_yamlString(entry.key)}: '
          '${_yamlString(entry.value)}',
        );
      }
    }
    return buffer.toString();
  }

  static String _yamlString(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
}

/// An isolated, disposable copy of the Fombok package that can be generated.
class IsolatedFombokProject {
  IsolatedFombokProject._(this.root, this._originalConfig);

  /// Absolute path of the copy.
  final String root;

  final String _originalConfig;
  bool _dependenciesResolved = false;
  String? _floorFlutterRoot;

  /// Copies the package into a fresh temporary folder.
  static Future<IsolatedFombokProject> create({
    String label = 'project',
  }) async {
    final safeLabel = label.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final root = (await Directory.systemTemp.createTemp('fombok_${safeLabel}_'))
        .path;
    await Directory(root).create(recursive: true);
    _copyTree(Directory(projectRoot.path), root, '');
    final configFile = File(p.join(root, 'fombok.yaml'));
    final original = configFile.existsSync()
        ? configFile.readAsStringSync()
        : '';
    return IsolatedFombokProject._(root, original);
  }

  static bool _isExcluded(String relative) {
    for (final excluded in excludedFromCopy) {
      if (relative == excluded || relative.startsWith('$excluded/')) {
        return true;
      }
    }
    return false;
  }

  static void _copyTree(Directory from, String root, String relative) {
    for (final entity in from.listSync(followLinks: false)) {
      final name = p.basename(entity.path);
      final childRelative = relative.isEmpty ? name : '$relative/$name';
      if (_isExcluded(childRelative)) {
        continue;
      }
      final target = p.join(root, childRelative);
      if (entity is Directory) {
        Directory(target).createSync(recursive: true);
        _copyTree(entity, root, childRelative);
      } else if (entity is File) {
        Directory(p.dirname(target)).createSync(recursive: true);
        entity.copySync(target);
      }
    }
  }

  /// Absolute path of [relative] inside the isolated copy.
  String path(String relative) => p.joinAll(<String>[
    root,
    ...relative.split('/').where((part) => part.isNotEmpty),
  ]);

  /// Whether [relative] exists inside the isolated copy.
  bool exists(String relative) =>
      FileSystemEntity.typeSync(path(relative)) !=
      FileSystemEntityType.notFound;

  /// Reads a text file of the isolated copy.
  String read(String relative) => File(path(relative)).readAsStringSync();

  /// Writes a text file of the isolated copy, creating the parent folders.
  void write(String relative, String content) {
    final file = File(path(relative));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  /// Appends text to a file of the isolated copy.
  void append(String relative, String content) {
    final file = File(path(relative));
    file.writeAsStringSync(content, mode: FileMode.append);
  }

  /// Deletes a file or folder of the isolated copy, when it is there.
  void delete(String relative) {
    final type = FileSystemEntity.typeSync(path(relative));
    if (type == FileSystemEntityType.notFound) {
      return;
    }
    if (type == FileSystemEntityType.directory) {
      Directory(path(relative)).deleteSync(recursive: true);
    } else {
      File(path(relative)).deleteSync();
    }
  }

  /// The `fombok.yaml` the isolated copy started with, from this package.
  String get originalConfig => _originalConfig;

  /// Restores `fombok.yaml` to the content it had when the copy was created.
  void restoreConfig() => write('fombok.yaml', _originalConfig);

  /// Rewrites `fombok.yaml` of the isolated copy with [entries] as overrides.
  ///
  /// Under decision 0060 every eligible model is discovered automatically;
  /// [entries] only carries per file overrides or explicit opt-ins. Every
  /// other setting keeps the default of decision 0043, except the generated
  /// folder, which a test can move to prove the sentinel reacts.
  void writeConfig({
    required List<IsolatedClassEntry> entries,
    String folder = generatedFolder,
    List<String> exclude = const <String>['lib/src'],
    bool translations = false,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        '# fombok.yaml written by the test suite of the Fombok package.',
      )
      ..writeln('version: 1')
      ..writeln()
      ..writeln('classes:');
    if (entries.isEmpty) {
      buffer.writeln('  []');
    } else {
      for (final entry in entries) {
        buffer.write(entry.toYaml());
      }
    }
    buffer
      ..writeln()
      ..writeln('exclude:');
    if (exclude.isEmpty) {
      buffer.writeln('  []');
    } else {
      for (final path in exclude) {
        buffer.writeln('  - $path');
      }
    }
    buffer
      ..writeln()
      ..writeln('generate:')
      ..writeln('  folder: $folder')
      ..writeln('  mix: false')
      ..writeln('  translations: $translations')
      ..writeln()
      ..writeln('generated_files_visible: false');
    write('fombok.yaml', buffer.toString());
  }

  /// Runs `dart run build_runner build` in the isolated copy.
  ///
  /// The first run resolves the dependencies of the copy, offline first and
  /// online as a fallback, because the golden suite has to work in a fresh
  /// checkout with a warm pub cache and in CI with network access.
  Future<GenerationResult> generate() async {
    if (!_dependenciesResolved) {
      final offline = await _run('flutter', <String>[
        'pub',
        'get',
        '--offline',
      ]);
      if (!offline.succeeded) {
        final online = await _run('flutter', <String>['pub', 'get']);
        if (!online.succeeded) {
          return GenerationResult(
            exitCode: online.exitCode,
            output:
                'flutter pub get failed, offline first and then online.\n'
                '${offline.output}\n${online.output}',
          );
        }
      }
      _dependenciesResolved = true;
    }
    // The isolated build proves the generator output, not the runtime floor.
    // It runs the builder with a Flutter root at the effective floor of
    // decision 0059, so the suite stays independent of the SDK installed on the
    // machine; the floor refusal itself is tested in runtime_floor_test.dart
    // and fombok_cli_test.dart.
    // The `dart` and `flutter` shell wrappers overwrite FLUTTER_ROOT with the
    // installed SDK, so the build runs on the raw Dart binary with the
    // package configuration resolved by `flutter pub get` above and without
    // the pub wrapper.
    return _run(
      _rawDartExecutable(),
      <String>[
        '--packages=.dart_tool/package_config.json',
        p.join(_packageRootOf('build_runner'), 'bin', 'build_runner.dart'),
        'build',
      ],
      environment: <String, String>{
        'FLUTTER_ROOT': await _resolveFloorFlutterRoot(),
      },
    );
  }

  String _rawDartExecutable() {
    final envRoot =
        Platform.environment['FLUTTER_ROOT'] ??
        Platform.environment['FLUTTER_HOME'];
    if (envRoot != null && envRoot.isNotEmpty) {
      final candidate = p.join(
        envRoot,
        'bin',
        'cache',
        'dart-sdk',
        'bin',
        'dart',
      );
      if (File(candidate).existsSync()) {
        return candidate;
      }
    }
    var directory = File(Platform.resolvedExecutable).parent;
    while (true) {
      final candidate = p.join(
        directory.path,
        'bin',
        'cache',
        'dart-sdk',
        'bin',
        'dart',
      );
      if (File(candidate).existsSync()) {
        return candidate;
      }
      final parent = directory.parent;
      if (parent.path == directory.path) {
        break;
      }
      directory = parent;
    }
    return Platform.resolvedExecutable;
  }

  String _packageRootOf(String packageName) {
    final config = File(p.join(root, '.dart_tool', 'package_config.json'));
    final decoded =
        jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
    final packages = (decoded['packages'] as List).cast<Map<String, dynamic>>();
    final entry = packages.firstWhere(
      (item) => item['name'] == packageName,
      orElse: () => throw StateError(
        'The package $packageName is not in the package configuration of the '
        'isolated copy.',
      ),
    );
    final rootUri = entry['rootUri'] as String;
    final resolved = config.absolute.uri.resolve(rootUri);
    return resolved.toFilePath();
  }

  Future<String> _resolveFloorFlutterRoot() async {
    final existing = _floorFlutterRoot;
    if (existing != null) {
      return existing;
    }
    final directory = await Directory.systemTemp.createTemp(
      'fombok_flutter_root_',
    );
    File(p.join(directory.path, 'version'))
        .writeAsStringSync(FombokVersions.minFlutter);
    _floorFlutterRoot = directory.path;
    return directory.path;
  }

  /// The text of one generated file of the isolated copy.
  String generatedText(String generatedFileName) =>
      read('$generatedFolder/$generatedFileName');

  /// Whether one generated file exists in the isolated copy.
  bool hasGenerated(String generatedFileName) =>
      exists('$generatedFolder/$generatedFileName');

  /// Deletes the generated folder of the isolated copy, so the next run
  /// writes every file again.
  void clearGenerated() => delete(generatedFolder);

  /// Deletes the isolated copy.
  Future<void> dispose() async {
    final directory = Directory(root);
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
    final flutterRoot = _floorFlutterRoot;
    if (flutterRoot != null) {
      final rootDirectory = Directory(flutterRoot);
      if (rootDirectory.existsSync()) {
        rootDirectory.deleteSync(recursive: true);
      }
    }
  }

  Future<GenerationResult> _run(
    String executable,
    List<String> arguments, {
    Map<String, String>? environment,
  }) async {
    final Process process;
    try {
      process = await Process.start(
        executable,
        arguments,
        workingDirectory: root,
        runInShell: false,
        environment: environment,
      );
    } on ProcessException catch (error) {
      return GenerationResult(
        exitCode: -1,
        output:
            'The command "$executable ${arguments.join(' ')}" could not '
            'start: ${error.message}',
      );
    }
    final output = StringBuffer();
    final stdoutDone = Completer<void>();
    final stderrDone = Completer<void>();
    process.stdout
        .transform(const SystemEncoding().decoder)
        .listen(output.write, onDone: stdoutDone.complete);
    process.stderr
        .transform(const SystemEncoding().decoder)
        .listen(output.write, onDone: stderrDone.complete);
    var timedOut = false;
    var exitCode = -1;
    try {
      exitCode = await process.exitCode.timeout(generationTimeout);
    } on TimeoutException {
      timedOut = true;
      process.kill(ProcessSignal.sigkill);
    }
    await Future.wait<void>(<Future<void>>[
      stdoutDone.future,
      stderrDone.future,
    ]).timeout(const Duration(seconds: 5), onTimeout: () => <void>[]);
    if (timedOut) {
      return GenerationResult(
        exitCode: -1,
        output:
            'The command "$executable ${arguments.join(' ')}" did not '
            'finish in ${generationTimeout.inMinutes} minutes.\n$output',
      );
    }
    return GenerationResult(exitCode: exitCode, output: output.toString());
  }
}
