import 'dart:io';

import 'package:fombok/src/cli/fombok_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _projectPubspec = '''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  dart_mappable: ^4.11.0
  retrofit: ^4.10.0
  dio: ^5.11.1
''';

void main() {
  late Directory project;
  late List<List<String>> commands;

  FombokCli cli({
    required StringBuffer out,
    required StringBuffer err,
    bool confirm = true,
  }) => FombokCli(
    projectRoot: project,
    out: out,
    err: err,
    question: (question) async => confirm,
    runTool: (command) async {
      commands.add(command);
      return 0;
    },
  );

  setUp(() {
    project = Directory.systemTemp.createTempSync('fombok_cli_test');
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync(_projectPubspec);
    commands = [];
  });

  tearDown(() {
    project.deleteSync(recursive: true);
  });

  test('start -g refused leaves the project byte for byte untouched', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await cli(out: out, err: err, confirm: false).run(['start', '-g']);

    expect(code, 1);
    expect(out.toString(), contains('will be removed'));
    expect(
      File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
      _projectPubspec,
    );
    expect(File(p.join(project.path, 'fombok.yaml')).existsSync(), isFalse);
    expect(commands, isEmpty);
  });

  test('start -g confirmed replaces the three packages and generates', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await cli(out: out, err: err).run(['start', '-g']);

    expect(code, 0);
    final pubspec = File(p.join(project.path, 'pubspec.yaml')).readAsStringSync();
    expect(pubspec, isNot(contains('dart_mappable')));
    expect(pubspec, isNot(contains('  retrofit:')));
    expect(pubspec, isNot(contains('  dio:')));
    expect(pubspec, contains('  fombok: ^0.1.0'));
    final config = File(p.join(project.path, 'fombok.yaml'));
    expect(config.existsSync(), isTrue);
    expect(config.readAsStringSync(), contains('version: 1'));
    expect(commands, [
      ['dart', 'pub', 'get'],
      ['dart', 'run', 'build_runner', 'build'],
    ]);
  });

  test('a second start -g changes nothing structurally', () async {
    final first = StringBuffer();
    await cli(out: first, err: StringBuffer()).run(['start', '-g']);
    final pubspecAfterFirst = File(
      p.join(project.path, 'pubspec.yaml'),
    ).readAsStringSync();
    final configAfterFirst = File(
      p.join(project.path, 'fombok.yaml'),
    ).readAsStringSync();
    commands.clear();

    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['start', '-g']);
    expect(code, 0);
    expect(out.toString(), contains('Nothing to change in the pubspec'));
    expect(
      File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
      pubspecAfterFirst,
    );
    expect(
      File(p.join(project.path, 'fombok.yaml')).readAsStringSync(),
      configAfterFirst,
    );
    expect(commands, [
      ['dart', 'pub', 'get'],
      ['dart', 'run', 'build_runner', 'build'],
    ]);
  });

  test('start before start -g stops with an explained message', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await cli(out: out, err: err).run(['start']);
    expect(code, 1);
    expect(err.toString(), contains('fombok start -g'));
    expect(commands, isEmpty);
  });

  test('an unknown command explains itself', () async {
    final err = StringBuffer();
    final code = await cli(out: StringBuffer(), err: err).run(['wat']);
    expect(code, 64);
    expect(err.toString(), contains('Unknown command'));
  });

  test('upgrade reports the vendored libraries and changes nothing', () async {
    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['upgrade']);
    expect(code, 0);
    expect(out.toString(), contains('dart_mappable 4.11.0'));
    expect(out.toString(), contains('Nothing newer to move. No change.'));
    expect(commands, isEmpty);
  });
}
