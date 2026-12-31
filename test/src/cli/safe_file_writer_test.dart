import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/editor_visibility.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_file.dart';
import 'package:fombok/src/util/safe_file_writer.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory project;
  late Directory outside;

  setUp(() {
    project = Directory.systemTemp.createTempSync('fombok_safe_write_');
    outside = Directory.systemTemp.createTempSync('fombok_outside_');
    File(p.join(project.path, 'pubspec.yaml'))
        .writeAsStringSync('name: sample_app\n');
  });

  tearDown(() {
    project.deleteSync(recursive: true);
    outside.deleteSync(recursive: true);
  });

  test('refuses a target symbolic link to a file outside the project', () {
    final outsideFile = File(p.join(outside.path, 'settings.json'))
      ..writeAsStringSync('{}');
    final vscode = Directory(p.join(project.path, '.vscode'))..createSync();
    Link(p.join(vscode.path, 'settings.json')).createSync(outsideFile.path);

    expect(
      () => FombokEditorVisibility.apply(
        project.path,
        const FombokConfig(generatedFilesVisible: false),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(outsideFile.readAsStringSync(), '{}');
  });

  test('refuses a parent directory symbolic link outside the project', () {
    final outsideVscode = Directory(p.join(outside.path, '.vscode'))
      ..createSync();
    Link(p.join(project.path, '.vscode')).createSync(outsideVscode.path);

    expect(
      () => FombokEditorVisibility.apply(
        project.path,
        const FombokConfig(generatedFilesVisible: false),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      File(p.join(outsideVscode.path, 'settings.json')).existsSync(),
      isFalse,
    );
  });

  test('does not write fombok.yaml through a symbolic link outside the '
      'project', () {
    final outsideConfig = File(p.join(outside.path, 'fombok.yaml'));
    Link(p.join(project.path, 'fombok.yaml')).createSync(outsideConfig.path);

    expect(
      () => FombokConfigFile.writeTemplate(project),
      throwsA(isA<FileSystemException>()),
    );
    expect(outsideConfig.existsSync(), isFalse);
  });

  test('safe writer refuses a direct symbolic link target', () {
    final outsideFile = File(p.join(outside.path, 'target.txt'))
      ..writeAsStringSync('ORIGINAL');
    final link = Link(p.join(project.path, 'target.txt'))
      ..createSync(outsideFile.path);
    expect(
      () => FombokSafeFileWriter.writeString(project.path, link.path, 'NEW'),
      throwsA(isA<FileSystemException>()),
    );
    expect(outsideFile.readAsStringSync(), 'ORIGINAL');
  });

  test('writes a normal file inside the project', () {
    FombokSafeFileWriter.writeString(
      project.path,
      p.join(project.path, 'lib', 'new.dart'),
      'const value = 1;\n',
    );
    expect(
      File(p.join(project.path, 'lib', 'new.dart')).readAsStringSync(),
      'const value = 1;\n',
    );
  });
}
