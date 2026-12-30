import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/editor_visibility.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('fombok_visibility_');
    File(p.join(project.path, 'pubspec.yaml'))
        .writeAsStringSync('name: sample_app\n');
  });

  tearDown(() {
    project.deleteSync(recursive: true);
  });

  FombokConfig config({required bool visible}) =>
      FombokConfig(generatedFilesVisible: visible);

  test('false hides the generated folder in VS Code and IDEA', () {
    File(p.join(project.path, 'pubspec.yaml'))
        .writeAsStringSync('name: sample_app\n');
    final result = FombokEditorVisibility.apply(
      project.path,
      config(visible: false),
    );

    expect(result.changed, isTrue);
    final settings = File(p.join(project.path, '.vscode', 'settings.json'));
    final decoded = jsonDecode(settings.readAsStringSync()) as Map;
    expect((decoded['files.exclude'] as Map)['lib/fombok_generated'], isTrue);
    final iml = File(p.join(project.path, '.idea', 'sample_app.iml'));
    expect(iml.existsSync(), isTrue);
    expect(
      iml.readAsStringSync(),
      contains(
        r'<excludeFolder url="file://$MODULE_DIR$/lib/fombok_generated" />',
      ),
    );
    final modules = File(p.join(project.path, '.idea', 'modules.xml'));
    expect(modules.readAsStringSync(), contains('sample_app.iml'));
  });

  test('true reveals the folder and keeps every other editor setting', () {
    final settings = File(p.join(project.path, '.vscode', 'settings.json'));
    settings.parent.createSync(recursive: true);
    settings.writeAsStringSync('''
{
  // The editor settings of the project.
  "editor.formatOnSave": true,
  "files.exclude": {
    "**/.git": true,
    "lib/fombok_generated": true
  },
  "dart.lineLength": 100
}
''');
    final iml = File(p.join(project.path, '.idea', 'sample_app.iml'));
    iml.parent.createSync(recursive: true);
    iml.writeAsStringSync('''
<module type="JAVA_MODULE" version="4">
  <component name="NewModuleRootManager">
    <content url="file://\$MODULE_DIR\$">
      <excludeFolder url="file://\$MODULE_DIR\$/lib/fombok_generated" />
    </content>
  </component>
</module>
''');

    final result = FombokEditorVisibility.apply(
      project.path,
      config(visible: true),
    );

    expect(result.changed, isTrue);
    final text = settings.readAsStringSync();
    expect(text, contains('// The editor settings of the project.'));
    expect(text, contains('"editor.formatOnSave": true'));
    expect(text, contains('"**/.git": true'));
    expect(text, contains('"dart.lineLength": 100'));
    expect(text, isNot(contains('"lib/fombok_generated": true')));
    expect(iml.readAsStringSync(), isNot(contains('excludeFolder')));
  });

  test('escapes XML characters of the folder and the project name', () {
    final configWithXml = FombokGenerateSection(folder: 'lib/gen<&>');
    final xmlConfig = FombokConfig(
      generate: configWithXml,
      generatedFilesVisible: false,
    );
    final result = FombokEditorVisibility.apply(project.path, xmlConfig);

    expect(result.changed, isTrue);
    final iml = File(p.join(project.path, '.idea', 'sample_app.iml'));
    final content = iml.readAsStringSync();
    expect(content, contains('lib/gen&lt;&amp;&gt;'));
    expect(content, isNot(contains('lib/gen<&>')));
  });

  test('is idempotent when applied twice', () {
    final first = FombokEditorVisibility.apply(
      project.path,
      config(visible: false),
    );
    final before = File(p.join(project.path, '.vscode', 'settings.json'))
        .readAsStringSync();
    final beforeIml = File(p.join(project.path, '.idea', 'sample_app.iml'))
        .readAsStringSync();
    final second = FombokEditorVisibility.apply(
      project.path,
      config(visible: false),
    );

    expect(first.changed, isTrue);
    expect(second.changed, isFalse);
    expect(
      File(p.join(project.path, '.vscode', 'settings.json')).readAsStringSync(),
      before,
    );
    expect(
      File(p.join(project.path, '.idea', 'sample_app.iml')).readAsStringSync(),
      beforeIml,
    );
  });
}
