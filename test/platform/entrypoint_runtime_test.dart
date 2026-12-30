/// The boundary between the two entrypoints, proved by compiling and running
/// real consumer programs (decision 0055, and decision 0053 for the web
/// build).
///
/// The static walk of `entrypoint_boundary_test.dart` reads the import graph.
/// This file does what a consumer does: it creates small packages outside
/// the repository, one depending on Fombok as a pure Dart package, compiles a
/// program that imports `package:fombok/fombok.dart` and runs it on the Dart
/// VM, compiles it to JavaScript and to WebAssembly, and checks that the
/// JavaScript carries no Flutter code. It also proves that the UI entrypoint
/// cannot be run without the Flutter engine, which is what makes the two
/// entrypoints a real boundary and not a naming convention.
///
/// The programs run in a temporary folder that is deleted at the end, so no
/// test ever mutates the working tree. Every command runs with `--offline`
/// first, so the suite works in a fresh checkout with a warm pub cache.
@Tags(['entrypoint-boundary'])
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Absolute path of the Fombok package under test.
String get _packageRoot => Directory.current.path;

/// Where the temporary consumer packages are created.
const String _sandboxParent = '/tmp/opencode/fombok_entrypoint_boundary';

class _RunResult {
  const _RunResult(this.exitCode, this.output);

  final int exitCode;
  final String output;

  @override
  String toString() => 'exit code $exitCode\n$output';
}

Future<_RunResult> _run(
  String executable,
  List<String> arguments, {
  required String workingDirectory,
}) async {
  try {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
    ).timeout(const Duration(minutes: 4));
    return _RunResult(result.exitCode, '${result.stdout}\n${result.stderr}');
  } on ProcessException catch (error) {
    return _RunResult(-1, 'could not start $executable: ${error.message}');
  }
}

/// Creates a package at [folder] that depends on Fombok by path, with the
/// given [files] written relative to it.
Directory _createConsumer(String folder, Map<String, String> files) {
  final directory = Directory(folder);
  if (directory.existsSync()) {
    directory.deleteSync(recursive: true);
  }
  directory.createSync(recursive: true);
  File(p.join(directory.path, 'pubspec.yaml')).writeAsStringSync('''
name: ${p.basename(folder).replaceAll(RegExp(r'[^a-z0-9_]'), '_')}
publish_to: none
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok:
    path: '$_packageRoot'
''');
  files.forEach((relative, content) {
    final file = File(p.join(directory.path, relative));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  });
  return directory;
}

const String _coreProgram = r'''
import 'package:fombok/fombok.dart';

void main() {
  final cpf = Cpf.tryParse('529.982.247-25');
  final cnpj = Cnpj.tryParse('12.ABC.345/01DE-35');
  final day = FombokDateOnly.tryParse('31/12/2026', FombokLocale.ptBr);
  final phone = FombokPhoneNumber.tryParse('(11) 98765-4321', locale: FombokLocale.ptBr);
  print([
    'cpf=${cpf?.value}',
    'cnpj=${cnpj?.value}',
    'day=$day',
    'dayEn=${day?.format(FombokLocale.en)}',
    'phone=${phone?.e164}',
    'ddi=${phone?.ddi}',
    'area=${phone?.ddd}',
    'postal=${FombokPostalCodeValue.format('01310100', FombokLocale.ptBr)}',
    'email=${FombokEmailValidator.isValid('ada@example.com')}',
    'currency=${FombokLocale.fr.currency.format(BigInt.from(123456))}',
    'page=${const Page<String>(content: ['a'], totalElements: 1, totalPages: 1, number: 0, size: 1).total}',
  ].join(' '));
}
''';

/// A program that uses the whole UI surface the way the README and decision
/// 0055 describe it: Mix with the Fombok chaining, and the input widget that
/// consumes the field descriptor.
///
/// It imports both entrypoints on purpose. `package:fombok/ui.dart` alone is
/// not enough to build a `FombokTextField`, because the descriptor, the field
/// type and the type rules live in `package:fombok/fombok.dart`. That is
/// pinned by its own test below and reported to the owner of the code.
const String _uiProgram = r'''
import 'package:flutter/widgets.dart';
import 'package:fombok/fombok.dart';
import 'package:fombok/ui.dart';

void main() {
  final Widget styled = const SizedBox(width: 10, height: 10)
      .padding(8)
      .center()
      .backgroundColor(const Color(0xFF4E1020))
      .borderRadius(6);
  final field = FombokTextField(
    descriptor: const FombokFieldDescriptor(
      className: 'Order',
      fieldName: 'cpf',
      type: FombokFieldType.cpf,
      optional: false,
      inputFormatter: FombokCpfRule.formatInput,
      parser: FombokCpfRule.parse,
      outputFormatter: FombokCpfRule.formatOutput,
      validator: FombokCpfRule.validate,
    ),
  );
  print('styled=${styled.runtimeType} field=${field.runtimeType} keyboard=${fombokKeyboardTypeFor(field.descriptor)}');
}
''';

/// The same program importing only the UI entrypoint, which is what decision
/// 0055 says a project that opts into styling imports.
const String _uiOnlyProgram = r'''
import 'package:flutter/widgets.dart';
import 'package:fombok/ui.dart';

void main() {
  final Widget styled = const SizedBox(width: 10, height: 10)
      .padding(8)
      .center()
      .backgroundColor(const Color(0xFF4E1020))
      .borderRadius(6);
  final field = FombokTextField(
    descriptor: const FombokFieldDescriptor(
      className: 'Order',
      fieldName: 'cpf',
      type: FombokFieldType.cpf,
      optional: false,
      inputFormatter: _format,
      parser: _parse,
      outputFormatter: _output,
      validator: _validate,
    ),
  );
  print('styled=${styled.runtimeType} field=${field.runtimeType}');
}

String _format(String raw) => raw;
String? _parse(String raw) => raw;
String _output(Object? value) => value.toString();
List<String> _validate(Object? value) => const [];
''';

void main() {
  late Directory sandbox;

  setUpAll(() {
    sandbox = Directory(
      '$_sandboxParent/${DateTime.now().microsecondsSinceEpoch}',
    )..createSync(recursive: true);
  });

  tearDownAll(() {
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  group('a pure Dart consumer of the core entrypoint', () {
    late Directory consumer;

    setUpAll(() async {
      consumer = _createConsumer(p.join(sandbox.path, 'pure_dart_consumer'), {
        'bin/main.dart': _coreProgram,
      });
      final offline = await _run('dart', [
        'pub',
        'get',
        '--offline',
      ], workingDirectory: consumer.path);
      if (offline.exitCode != 0) {
        final online = await _run('dart', [
          'pub',
          'get',
        ], workingDirectory: consumer.path);
        expect(online.exitCode, 0, reason: '$offline\n$online');
      }
    });

    test('resolves and analyses with no problem', () async {
      final analyze = await _run('dart', [
        'analyze',
      ], workingDirectory: consumer.path);

      expect(analyze.exitCode, 0, reason: analyze.output);
      expect(analyze.output, contains('No issues found'));
    });

    test('runs on the Dart VM, with no Flutter engine', () async {
      final run = await _run('dart', [
        'run',
        'bin/main.dart',
      ], workingDirectory: consumer.path);

      expect(run.exitCode, 0, reason: run.output);
      expect(
        run.output.trim(),
        'cpf=52998224725 cnpj=12ABC34501DE35 day=2026-12-31 dayEn=12/31/2026 '
        'phone=+5511987654321 ddi=55 area=11 postal=01310-100 email=true '
        r'currency=1 234,56 € page=1',
      );
      expect(run.output, isNot(contains('dart:ui')));
    });

    test('compiles to a native executable', () async {
      final output = p.join(sandbox.path, 'pure.exe');
      final compile = await _run('dart', [
        'compile',
        'exe',
        'bin/main.dart',
        '-o',
        output,
      ], workingDirectory: consumer.path);

      expect(compile.exitCode, 0, reason: compile.output);
      expect(File(output).existsSync(), isTrue);

      final run = await _run(output, const [], workingDirectory: sandbox.path);
      expect(run.exitCode, 0, reason: run.output);
      expect(run.output, contains('cpf=52998224725'));
    });

    test(
      'compiles to JavaScript and the bundle carries no Flutter code',
      () async {
        final output = p.join(sandbox.path, 'pure.js');
        final compile = await _run('dart', [
          'compile',
          'js',
          '-o',
          output,
          'bin/main.dart',
        ], workingDirectory: consumer.path);

        expect(compile.exitCode, 0, reason: compile.output);
        final bundle = File(output).readAsStringSync();
        expect(bundle.length, greaterThan(1000));
        expect(bundle, isNot(contains('dart:ui')));
        expect(bundle, isNot(contains('sky_engine')));
        // The bundle of the core alone is small; Mix and the widgets are not
        // in it. This threshold is far above the measured size and far below
        // a bundle that would carry the Flutter framework.
        expect(bundle.length, lessThan(2 * 1024 * 1024));
      },
    );

    test('compiles to WebAssembly', () async {
      final output = p.join(sandbox.path, 'pure.wasm');
      final compile = await _run('dart', [
        'compile',
        'wasm',
        '-o',
        output,
        'bin/main.dart',
      ], workingDirectory: consumer.path);

      expect(compile.exitCode, 0, reason: compile.output);
      expect(File(output).existsSync(), isTrue);
    });

    test('a Dart only consumer still resolves the flutter package, which is '
        'a declared dependency of fombok', () async {
      // This is a recorded fact, not a requirement: pubspec.yaml declares
      // `flutter: sdk: flutter` as a plain dependency of fombok, so every
      // consumer resolves the Flutter SDK, even one that only imports
      // package:fombok/fombok.dart. The consequence for decision 0055 and for
      // decision 0056 is reported to the owner of the code.
      final config = File(
        p.join(consumer.path, '.dart_tool', 'package_config.json'),
      );
      expect(config.existsSync(), isTrue);
      final json = config.readAsStringSync();

      expect(json, contains('"name": "fombok"'));
      expect(json, contains('"name": "flutter"'));
      expect(json, contains('"name": "sky_engine"'));
    });

    test(
      'the core entrypoint runs with the Flutter SDK out of the picture',
      () async {
        // The package_config of a Dart only consumer still lists the flutter
        // package, because pubspec.yaml declares it as a dependency. What the
        // promise of decision 0055 needs is that the core never loads it, and
        // the way to prove that is to compile with no Flutter package
        // available at all: a package_config that removes the flutter entries.
        final configFile = File(
          p.join(consumer.path, '.dart_tool', 'package_config.json'),
        );
        final original = configFile.readAsStringSync();
        final pruned = _withoutFlutterPackages(original);
        expect(pruned, isNot(contains('"name": "flutter"')));
        configFile.writeAsStringSync(pruned);
        addTearDown(() => configFile.writeAsStringSync(original));

        final output = p.join(sandbox.path, 'pure_no_flutter.js');
        final compile = await _run('dart', [
          'compile',
          'js',
          '-o',
          output,
          'bin/main.dart',
        ], workingDirectory: consumer.path);

        expect(
          compile.exitCode,
          0,
          reason:
              'The core entrypoint must compile without the Flutter package '
              'available (decision 0055).\n${compile.output}',
        );
        expect(File(output).existsSync(), isTrue);
      },
    );
  });

  group('the UI entrypoint needs the Flutter engine', () {
    late Directory consumer;

    setUpAll(() async {
      consumer = _createConsumer(p.join(sandbox.path, 'ui_consumer'), {
        'bin/ui_main.dart': _uiProgram,
        'bin/ui_only.dart': _uiOnlyProgram,
      });
      final offline = await _run('flutter', [
        'pub',
        'get',
        '--offline',
      ], workingDirectory: consumer.path);
      if (offline.exitCode != 0) {
        final online = await _run('flutter', [
          'pub',
          'get',
        ], workingDirectory: consumer.path);
        expect(online.exitCode, 0, reason: '$offline\n$online');
      }
    });

    test(
      'a program that imports package:fombok/ui.dart analyses cleanly',
      () async {
        final analyze = await _run('dart', [
          'analyze',
          'bin/ui_main.dart',
        ], workingDirectory: consumer.path);

        expect(analyze.exitCode, 0, reason: analyze.output);
      },
    );

    test('the UI entrypoint cannot run on the plain Dart VM', () async {
      final run = await _run('dart', [
        'run',
        'bin/ui_main.dart',
      ], workingDirectory: consumer.path);

      expect(
        run.exitCode,
        isNot(0),
        reason: 'ui.dart is the Flutter surface, it must not run on the VM',
      );
      expect(run.output, contains("Dart library 'dart:ui' is not available"));
    });

    test('a pure Dart package can import ui.dart and the analyzer accepts it', () async {
      // Recorded as a fact for the report: importing the UI entrypoint from a
      // Dart only package is not caught by the analyzer, it fails at run time.
      final pure = _createConsumer(p.join(sandbox.path, 'pure_importing_ui'), {
        'bin/ui_main.dart': _uiProgram,
      });
      addTearDown(() => pure.deleteSync(recursive: true));
      final offline = await _run('dart', [
        'pub',
        'get',
        '--offline',
      ], workingDirectory: pure.path);
      expect(offline.exitCode, 0, reason: offline.output);

      final analyze = await _run('dart', [
        'analyze',
        'bin/ui_main.dart',
      ], workingDirectory: pure.path);
      final run = await _run('dart', [
        'run',
        'bin/ui_main.dart',
      ], workingDirectory: pure.path);

      expect(analyze.exitCode, 0, reason: analyze.output);
      expect(run.exitCode, isNot(0));
      expect(run.output, contains('dart:ui'));
    });

    test('the chaining and the input widget are reachable from ui.dart alone, '
        'the field descriptor is not', () async {
      // Recorded as a fact and reported to the owner of the code: a project
      // that imports only package:fombok/ui.dart gets the chaining helpers,
      // Mix and the FombokTextField class, but it cannot construct the field
      // descriptor, the field type or the type rules, because those are
      // exported by package:fombok/fombok.dart only.
      final analyze = await _run('dart', [
        'analyze',
        'bin/ui_only.dart',
      ], workingDirectory: consumer.path);

      expect(analyze.exitCode, isNot(0), reason: analyze.output);
      expect(analyze.output, contains("'FombokFieldDescriptor' isn't a class"));
      expect(analyze.output, contains("Undefined name 'FombokFieldType'"));
    });

    test('the chaining helpers and Mix need ui.dart alone', () async {
      final chainingOnly = _createConsumer(
        p.join(sandbox.path, 'chaining_only'),
        {
          'bin/chaining.dart': r'''
import 'package:flutter/widgets.dart';
import 'package:fombok/ui.dart';

void main() {
  final Widget styled = const SizedBox(width: 10, height: 10)
      .padding(8)
      .center()
      .backgroundColor(const Color(0xFF4E1020))
      .borderRadius(6);
  print('styled=${styled.runtimeType} box=${Box} styler=${BoxStyler}');
}
''',
        },
      );
      addTearDown(() => chainingOnly.deleteSync(recursive: true));
      final offline = await _run('flutter', [
        'pub',
        'get',
        '--offline',
      ], workingDirectory: chainingOnly.path);
      expect(offline.exitCode, 0, reason: offline.output);

      final analyze = await _run('dart', [
        'analyze',
        'bin/chaining.dart',
      ], workingDirectory: chainingOnly.path);

      expect(analyze.exitCode, 0, reason: analyze.output);
    });
  });
}

/// Removes the flutter and sky_engine entries from a `package_config.json`,
/// so a compile proves the core does not need them.
String _withoutFlutterPackages(String packageConfig) {
  final entries = RegExp(
    r'\{\s*"name":\s*"(?:flutter|sky_engine|flutter_test|flutter_localizations)"[^{}]*\}',
    multiLine: true,
  );
  var pruned = packageConfig.replaceAll(entries, '');
  pruned = pruned.replaceAll(RegExp(r',\s*,'), ',');
  pruned = pruned.replaceAll(RegExp(r'\[\s*,'), '[');
  pruned = pruned.replaceAll(RegExp(r',\s*\]'), ']');
  return pruned;
}
