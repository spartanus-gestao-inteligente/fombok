import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fombok/fombok.dart';
import 'package:fombok/src/cli/fombok_cli.dart';
import 'package:fombok/src/version/dart_executable.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_test/flutter_test.dart';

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
  final dart = fombokDartExecutable();

  FombokCli cli({
    required StringBuffer out,
    required StringBuffer err,
    bool confirm = true,
    String flutterVersion = FombokVersions.minFlutter,
    FombokWatchRunner? watchRunner,
    Future<void>? watchStop,
    Duration watchPollInterval = Duration.zero,
    Duration watchDebounce = Duration.zero,
  }) {
    final autoStop = Completer<void>();
    final runner =
        watchRunner ??
        (command, onStdoutLine, onStderrLine) async {
          commands.add(command);
          if (!autoStop.isCompleted) {
            autoStop.complete();
          }
          return 0;
        };
    return FombokCli(
      projectRoot: project,
      out: out,
      err: err,
      question: (question) async => confirm,
      runTool: (command) async {
        commands.add(command);
        return 0;
      },
      watchRunner: runner,
      watchStop: watchStop ?? autoStop.future,
      watchPollInterval: watchPollInterval,
      watchDebounce: watchDebounce,
      flutterVersion: flutterVersion,
    );
  }

  setUp(() {
    project = Directory.systemTemp.createTempSync('fombok_cli_test');
    File(p.join(project.path, 'pubspec.yaml'))
        .writeAsStringSync(_projectPubspec);
    commands = [];
  });

  tearDown(() {
    project.deleteSync(recursive: true);
  });

  test('start -g refused leaves the project byte for byte untouched', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await cli(
      out: out,
      err: err,
      confirm: false,
    ).run(['start', '-g']);

    expect(code, 1);
    expect(out.toString(), contains('will be removed'));
    expect(
      File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
      _projectPubspec,
    );
    expect(File(p.join(project.path, 'fombok.yaml')).existsSync(), isFalse);
    expect(commands, isEmpty);
  });

  test('the CLI uses an absolute Dart executable, not the PATH dart', () {
    expect(p.isAbsolute(dart), isTrue);
    expect(File(dart).existsSync(), isTrue);
    expect(dart, isNot('dart'));
  });

  test('start -g asks before installing when fombok is absent', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: plain_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
''');
    final original = File(p.join(project.path, 'pubspec.yaml'))
        .readAsStringSync();
    final questions = <String>[];
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await FombokCli(
      projectRoot: project,
      out: out,
      err: err,
      question: (question) async {
        questions.add(question);
        return false;
      },
      runTool: (command) async {
        commands.add(command);
        return 0;
      },
      flutterVersion: FombokVersions.minFlutter,
      dartExecutable: dart,
    ).run(['start', '-g']);

    expect(code, 1);
    expect(questions.single, contains('Install fombok'));
    expect(out.toString(), contains('Nothing was changed'));
    expect(
      File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
      original,
    );
    expect(File(p.join(project.path, 'fombok.yaml')).existsSync(), isFalse);
    expect(commands, isEmpty);
  });

  test(
    'start -g installs when fombok is absent and the developer confirms',
    () async {
      File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: plain_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
''');
      final questions = <String>[];
      final out = StringBuffer();
      final code = await FombokCli(
        projectRoot: project,
        out: out,
        err: StringBuffer(),
        question: (question) async {
          questions.add(question);
          return true;
        },
        runTool: (command) async {
          commands.add(command);
          return 0;
        },
        flutterVersion: FombokVersions.minFlutter,
        dartExecutable: dart,
      ).run(['start', '-g']);

      expect(code, 0);
      expect(questions.single, contains('Install fombok'));
      expect(
        File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
        contains('fombok: ^1.0.0'),
      );
      expect(commands, [
        [dart, 'pub', 'get'],
        [dart, 'run', 'build_runner', 'build'],
      ]);
    },
  );

  test(
    'start -g confirmed replaces the three packages and generates',
    () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await cli(out: out, err: err).run(['start', '-g']);

      expect(code, 0);
      final pubspec = File(p.join(project.path, 'pubspec.yaml'))
          .readAsStringSync();
      expect(pubspec, isNot(contains('dart_mappable')));
      expect(pubspec, isNot(contains('  retrofit:')));
      expect(pubspec, isNot(contains('  dio:')));
      expect(pubspec, contains('  fombok: ^1.0.0'));
      final config = File(p.join(project.path, 'fombok.yaml'));
      expect(config.existsSync(), isTrue);
      expect(config.readAsStringSync(), contains('version: 1'));
      expect(commands, [
        [dart, 'pub', 'get'],
        [dart, 'run', 'build_runner', 'build'],
      ]);
    },
  );

  test(
    'start -g removes the two replaced builders and keeps build_runner',
    () async {
      File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: legacy_app
environment:
  sdk: '>=3.13.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  dart_mappable: ^4.11.0
  retrofit: ^4.10.0
  dio: ^5.11.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  dart_mappable_builder: ^4.11.0
  retrofit_generator: ^10.2.6
  build_runner: ^2.17.1
  lints: ^6.0.0
''');
      void writeFile(String relative, String content) {
        final file = File(p.join(project.path, relative));
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(content);
      }

      writeFile('lib/models/user.dart', '''
part 'user.g.dart';

class User {
  User({required this.id});
  final String id;
}
''');
      writeFile('lib/models/user.g.dart', '''
part of 'user.dart';

// GENERATED CODE - DO NOT MODIFY BY HAND
class _UserClient implements User {
  _UserClient(this._dio);
  final Dio _dio;
  @override
  final String id = '';
}
''');
      writeFile('lib/models/order.dart', '''
part 'order.mapper.dart';

class Order {
  Order({required this.id});
  final String id;
}
''');
      writeFile('lib/models/order.mapper.dart', '''
// GENERATED CODE - DO NOT MODIFY BY HAND
part of 'order.dart';

class OrderMapper extends ClassMapperBase<Order> {}
''');
      writeFile('lib/models/keep.dart', '''
part 'keep.g.dart';

class Keep {}
''');
      writeFile('lib/models/keep.g.dart', '''
// GENERATED CODE - DO NOT MODIFY BY HAND
part of 'keep.dart';

class KeepTable {}
''');
      writeFile('lib/models/legacy.freezed.dart', '''
// GENERATED CODE - DO NOT MODIFY BY HAND
part of 'legacy.dart';

class LegacyFreezed {}
''');
      writeFile('lib/fombok_generated/old.g.dart', '''
part of 'old.dart';

// GENERATED CODE - DO NOT MODIFY BY HAND
_\$OldFromJson(Map<String, dynamic> json) {}
''');

      final out = StringBuffer();
      final code = await cli(
        out: out,
        err: StringBuffer(),
      ).run(['start', '-g']);
      expect(code, 0, reason: out.toString());
      final pubspec = File(p.join(project.path, 'pubspec.yaml'))
          .readAsStringSync();
      expect(pubspec, isNot(contains('dart_mappable')));
      expect(pubspec, isNot(contains('retrofit')));
      expect(pubspec, isNot(contains('  dio:')));
      expect(pubspec, isNot(contains('dart_mappable_builder')));
      expect(pubspec, isNot(contains('retrofit_generator')));
      expect(pubspec, contains('  fombok: ^1.0.0'));
      expect(pubspec, contains('  build_runner: ^2.17.1'));
      expect(pubspec, contains('  lints: ^6.0.0'));
      expect(out.toString(), contains('dart_mappable_builder'));
      expect(out.toString(), contains('retrofit_generator'));

      expect(
        File(p.join(project.path, 'lib/models/user.g.dart')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(project.path, 'lib/models/order.mapper.dart')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(project.path, 'lib/models/legacy.freezed.dart'))
            .existsSync(),
        isFalse,
      );
      expect(
        File(p.join(project.path, 'lib/models/keep.g.dart')).existsSync(),
        isTrue,
        reason: 'A .g.dart of another generator must stay.',
      );
      expect(
        File(p.join(project.path, 'lib/fombok_generated/old.g.dart'))
            .existsSync(),
        isTrue,
        reason: 'lib/fombok_generated is never touched.',
      );
      expect(
        File(p.join(project.path, 'lib/models/user.dart')).readAsStringSync(),
        isNot(contains("part 'user.g.dart'")),
      );
      expect(
        File(p.join(project.path, 'lib/models/order.dart')).readAsStringSync(),
        isNot(contains("part 'order.mapper.dart'")),
      );
      expect(
        File(p.join(project.path, 'lib/models/keep.dart')).readAsStringSync(),
        contains("part 'keep.g.dart'"),
      );
      expect(out.toString(), contains('Removed 3 generated file(s)'));
      expect(
        out.toString(),
        contains('Cleaned part directives from 2 source file(s)'),
      );
    },
  );

  test(
    'start -g cleans source references and reports Dio for manual migration',
    () async {
      void writeFile(String relative, String content) {
        final file = File(p.join(project.path, relative));
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(content);
      }

      writeFile('lib/models/user.dart', '''
import 'package:dart_mappable/dart_mappable.dart';

import 'user_role.dart';

/// A user.
@MappableClass()
class User with UserMappable {
  const User({required this.name});

  final String name;
}
''');
      writeFile('lib/models/user_role.dart', '''
import 'package:dart_mappable/dart_mappable.dart';

/// Role of a user.
@MappableEnum(caseStyle: CaseStyle.upperSnakeCase)
enum UserRole { admin, seller, buyer, fombokUnknown }
''');
      writeFile('lib/models/order.dart', '''
import 'package:dart_mappable/dart_mappable.dart';

@MappableClass(
  caseStyle: CaseStyle.upperSnakeCase,
  ignoreNull: true,
)
class Order with OrderMappable, OtherMixin {
  const Order();
}
''');
      writeFile('lib/models/legacy.dart', '''
import 'package:dart_mappable/dart_mappable.dart';

@MappableValue()
const legacy = 1;
''');
      writeFile('lib/api/user_api.dart', '''
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/user.dart';

@RestApi(parser: Parser.DartMappable)
abstract class UserApi {
  factory UserApi(Dio dio) = _UserApi;

  @GET('/users')
  Future<User> getUser();
}
''');
      writeFile('lib/api/address_api.dart', '''
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

@RestApi(parser: Parser.DartMappable, baseUrl: '')
abstract class AddressApi {
  factory AddressApi(Dio dio) = _AddressApi;
}
''');

      final out = StringBuffer();
      final code = await cli(
        out: out,
        err: StringBuffer(),
      ).run(['start', '-g']);
      expect(code, 0, reason: out.toString());

      final user = File(p.join(project.path, 'lib/models/user.dart'))
          .readAsStringSync();
      expect(user, isNot(contains('dart_mappable')));
      expect(user, isNot(contains('@MappableClass')));
      expect(user, isNot(contains('UserMappable')));
      expect(user, contains('class User {'));
      expect(user, contains("import 'user_role.dart'"));

      final role = File(p.join(project.path, 'lib/models/user_role.dart'))
          .readAsStringSync();
      expect(role, isNot(contains('dart_mappable')));
      expect(role, isNot(contains('@MappableEnum')));
      expect(
        role,
        contains('enum UserRole { admin, seller, buyer, fombokUnknown }'),
      );

      final order = File(p.join(project.path, 'lib/models/order.dart'))
          .readAsStringSync();
      expect(order, isNot(contains('dart_mappable')));
      expect(order, isNot(contains('@MappableClass')));
      expect(order, isNot(contains('ignoreNull')));
      expect(order, contains('class Order with OtherMixin {'));

      final legacy = File(p.join(project.path, 'lib/models/legacy.dart'))
          .readAsStringSync();
      expect(legacy, isNot(contains('dart_mappable')));
      expect(legacy, isNot(contains('@MappableValue')));
      expect(legacy, contains('const legacy = 1;'));

      final userApi = File(p.join(project.path, 'lib/api/user_api.dart'))
          .readAsStringSync();
      expect(userApi, contains("import 'package:fombok/fombok.dart';"));
      expect(userApi, isNot(contains('package:retrofit')));
      expect(userApi, contains("import 'package:dio/dio.dart';"));
      expect(userApi, contains('@FombokApi()'));
      expect(userApi, isNot(contains('@RestApi')));
      expect(userApi, isNot(contains('Retrofit')));
      expect(userApi, isNot(contains('Parser.DartMappable')));

      final addressApi = File(p.join(project.path, 'lib/api/address_api.dart'))
          .readAsStringSync();
      expect(addressApi, contains("@FombokApi(baseUrl: '')"));
      expect(addressApi, isNot(contains('@RestApi')));
      expect(addressApi, isNot(contains('Parser.DartMappable')));
      expect(addressApi, contains("import 'package:fombok/fombok.dart';"));

      final output = out.toString();
      expect(output, contains('Cleaned source references in 6 file(s):'));
      expect(output, contains('lib/models/user.dart:'));
      expect(output, contains('removed @MappableClass'));
      expect(output, contains('removed with UserMappable'));
      expect(output, contains('Manual migration needed'));
      expect(output, contains('lib/api/user_api.dart'));
      expect(output, contains('renamed @RestApi to @FombokApi'));
      expect(output, contains('lib/api/address_api.dart'));
    },
  );

  test('a second start -g changes nothing structurally', () async {
    final first = StringBuffer();
    await cli(out: first, err: StringBuffer()).run(['start', '-g']);
    final pubspecAfterFirst = File(p.join(project.path, 'pubspec.yaml'))
        .readAsStringSync();
    final configAfterFirst = File(p.join(project.path, 'fombok.yaml'))
        .readAsStringSync();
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
      [dart, 'pub', 'get'],
      [dart, 'run', 'build_runner', 'build'],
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

  test(
    'start -g adds build_runner and a merged build.yaml, idempotently',
    () async {
      final out = StringBuffer();
      await cli(out: out, err: StringBuffer()).run(['start', '-g']);
      final pubspec = File(p.join(project.path, 'pubspec.yaml'))
          .readAsStringSync();
      expect(pubspec, contains('dev_dependencies:'));
      expect(pubspec, contains('  build_runner: ^2.17.1'));
      final buildYaml = File(p.join(project.path, 'build.yaml'));
      expect(buildYaml.existsSync(), isTrue);
      final content = buildYaml.readAsStringSync();
      expect(content, contains('fombok:fombok_source'));
      expect(content, contains('fombok:fombok_registry'));
      expect(content, contains('- fombok.yaml'));

      final second = StringBuffer();
      await cli(out: second, err: StringBuffer()).run(['start', '-g']);
      expect(
        File(p.join(project.path, 'pubspec.yaml')).readAsStringSync(),
        pubspec,
      );
      expect(
        File(p.join(project.path, 'build.yaml')).readAsStringSync(),
        content,
      );
      expect(
        second.toString(),
        contains('already enables the Fombok builders'),
      );
    },
  );

  test('upgrade moves fombok and reports the new version', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
    final toolDir = Directory(
      p.join(project.path, '.dart_tool', 'fake_fombok'),
    );
    toolDir.createSync(recursive: true);
    final fakePubspec = File(p.join(toolDir.path, 'pubspec.yaml'));
    fakePubspec.writeAsStringSync('name: fombok\nversion: 0.1.0\n');
    File(p.join(project.path, '.dart_tool', 'package_config.json'))
        .writeAsStringSync(
          '{"configVersion":2,"packages":[{"name":"fombok",'
          '"rootUri":"fake_fombok","packageUri":"lib/"}]}',
        );
    final out = StringBuffer();
    final upgradeCli = FombokCli(
      projectRoot: project,
      out: out,
      err: StringBuffer(),
      question: (question) async => true,
      runTool: (command) async {
        commands.add(command);
        fakePubspec.writeAsStringSync('name: fombok\nversion: 0.2.0\n');
        return 0;
      },
      flutterVersion: FombokVersions.minFlutter,
    );
    final code = await upgradeCli.run(['upgrade']);
    expect(code, 0);
    expect(commands, [
      [dart, 'pub', 'upgrade', 'fombok'],
    ]);
    expect(out.toString(), contains('Installed: fombok 0.1.0'));
    expect(out.toString(), contains('Moved fombok from 0.1.0 to 0.2.0.'));
  });

  test(
    'a flutter version below the floor stops with the acrostic line',
    () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final oldCli = FombokCli(
        projectRoot: project,
        out: out,
        err: err,
        question: (question) async => true,
        runTool: (command) async {
          commands.add(command);
          return 0;
        },
        flutterVersion: '3.24.5',
      );
      final code = await oldCli.run(['start', '-g']);
      expect(code, 70);
      expect(err.toString().trim(), FombokVersions.floorFailure('3.24.5'));
      expect(commands, isEmpty);
    },
  );

  test(
    'a stable release inside the pubspec window is refused at runtime',
    () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final previousStable = cli(
        out: out,
        err: err,
        flutterVersion: FombokVersions.resolutionMinFlutter,
      );
      final code = await previousStable.run(['start', '-g']);
      expect(code, 70);
      expect(
        err.toString().trim(),
        FombokVersions.floorFailure(FombokVersions.resolutionMinFlutter),
      );
      expect(commands, isEmpty);
    },
  );

  test('start reports a stale generated folder before watching', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
    final model = File(p.join(project.path, 'lib', 'user_model.dart'));
    model.parent.createSync(recursive: true);
    model.writeAsStringSync(
      'class UserModel {\n'
      '  UserModel({required this.id});\n'
      '  final String id;\n'
      '}\n',
    );
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
classes:
  - path: lib/user_model.dart
exclude: []
generate:
  folder: lib/fombok_generated
  mix: false
generated_files_visible: false
''');
    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['start']);
    expect(code, 0);
    expect(out.toString(), contains('generated code is stale'));
    expect(commands, [
      [dart, 'run', 'build_runner', 'build'],
    ]);
  });

  test('start -g creates fombok_translations.yaml only when translations is '
      'true', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
generate:
  folder: lib/fombok_generated
  translations: true
''');
    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['start', '-g']);
    expect(code, 0);
    final translations = File(p.join(project.path, 'fombok_translations.yaml'));
    expect(translations.existsSync(), isTrue);
    expect(translations.readAsStringSync(), contains('pt-BR: {}'));
    expect(translations.readAsStringSync(), contains('Email already in use'));
    expect(out.toString(), contains('fombok_translations.yaml'));
    final buildYaml = File(p.join(project.path, 'build.yaml'))
        .readAsStringSync();
    expect(buildYaml, contains('- fombok_translations.yaml'));

    // An existing file is never overwritten by a second start -g.
    translations.writeAsStringSync('''
pt-BR:
  "Email already in use": "E-mail já está em uso"
''');
    final secondCode = await cli(
      out: StringBuffer(),
      err: StringBuffer(),
    ).run(['start', '-g']);
    expect(secondCode, 0);
    expect(translations.readAsStringSync(), contains('E-mail já está em uso'));
  });

  test(
    'start -g with translations false creates no translation file',
    () async {
      File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
      File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
generate:
  folder: lib/fombok_generated
  translations: false
''');
      final code = await cli(
        out: StringBuffer(),
        err: StringBuffer(),
      ).run(['start', '-g']);
      expect(code, 0);
      expect(
        File(p.join(project.path, 'fombok_translations.yaml')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(project.path, 'build.yaml')).readAsStringSync(),
        isNot(contains('fombok_translations.yaml')),
      );
    },
  );

  test('start (watcher) creates the translation template and adds it to '
      'build.yaml when missing', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
generate:
  folder: lib/fombok_generated
  translations: true
''');
    File(p.join(project.path, 'build.yaml')).writeAsStringSync('''
targets:
  \$default:
    sources:
      - fombok.yaml
      - lib/**
    builders:
      fombok:fombok_source:
        enabled: true
      fombok:fombok_registry:
        enabled: true
''');
    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['start']);
    expect(code, 0);
    final translations = File(p.join(project.path, 'fombok_translations.yaml'));
    expect(translations.existsSync(), isTrue);
    expect(translations.readAsStringSync(), contains('en: {}'));
    final buildYaml = File(p.join(project.path, 'build.yaml'))
        .readAsStringSync();
    expect(buildYaml, contains('- fombok_translations.yaml'));
    expect(buildYaml, contains('- fombok.yaml'));
    expect(out.toString(), contains('fombok_translations.yaml'));
  });

  test('start -g writes the editor exclusion when visible is false', () async {
    final code = await cli(
      out: StringBuffer(),
      err: StringBuffer(),
    ).run(['start', '-g']);
    expect(code, 0);
    final settings = File(p.join(project.path, '.vscode', 'settings.json'));
    expect(settings.existsSync(), isTrue);
    expect(
      settings.readAsStringSync(),
      contains('"lib/fombok_generated": true'),
    );
    final iml = File(p.join(project.path, '.idea', 'sample_app.iml'));
    expect(iml.existsSync(), isTrue);
    expect(iml.readAsStringSync(), contains('excludeFolder'));
  });

  test('start reveals the generated folder when visible is true', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
    final model = File(p.join(project.path, 'lib', 'user_model.dart'));
    model.parent.createSync(recursive: true);
    model.writeAsStringSync(
      'class UserModel {\n'
      '  UserModel({required this.id});\n'
      '  final String id;\n'
      '}\n',
    );
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
classes:
  - path: lib/user_model.dart
exclude: []
generate:
  folder: lib/fombok_generated
  mix: false
  client: true
generated_files_visible: true
''');
    final out = StringBuffer();
    final code = await cli(out: out, err: StringBuffer()).run(['start']);
    expect(code, 0);
    final settings = File(p.join(project.path, '.vscode', 'settings.json'));
    expect(
      settings.existsSync() ? settings.readAsStringSync() : '',
      isNot(contains('"lib/fombok_generated": true')),
    );
  });

  test('start drains the build output and prints green from the snapshot '
      '(0084)', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync("""
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
""");
    final model = File(p.join(project.path, 'lib', 'user_model.dart'));
    model.parent.createSync(recursive: true);
    model.writeAsStringSync(
      'class UserModel {\n'
      '  UserModel({required this.id});\n'
      '  final String id;\n'
      '}\n',
    );
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync("""
version: 1
classes:
  - path: lib/user_model.dart
exclude: []
generate:
  folder: lib/fombok_generated
  mix: false
generated_files_visible: false
""");
    final out = StringBuffer();
    final err = StringBuffer();
    final stop = Completer<void>();
    final code = await cli(
      out: out,
      err: err,
      watchStop: stop.future,
      watchPollInterval: const Duration(milliseconds: 1),
      watchRunner: (command, onStdoutLine, onStderrLine) async {
        commands.add(command);
        onStdoutLine('Built with build_runner/aot in 1s; wrote 1 outputs.');
        onStdoutLine('  0s fombok:fombok_source on 3 inputs: 1 output');
        onStderrLine('build_runner noise');
        final generated = File(
          p.join(
            project.path,
            'lib',
            'fombok_generated',
            'models',
            'user.generated.dart',
          ),
        );
        generated.parent.createSync(recursive: true);
        generated.writeAsStringSync('// generated\n');
        Timer(const Duration(milliseconds: 20), () {
          if (!stop.isCompleted) {
            stop.complete();
          }
        });
        return 0;
      },
    ).run(['start']);

    expect(code, 0);
    expect(commands, [
      [dart, 'run', 'build_runner', 'build'],
    ]);
    final text = out.toString();
    expect(text, contains('Generating...'));
    expect(text, contains('Generated 1 file:'));
    expect(text, contains('lib/fombok_generated/models/user.generated.dart'));
    expect(text, isNot(contains('\x1b[')));
    expect(text, isNot(contains('fombok:fombok_source')));
    expect(text, isNot(contains('Built with build_runner')));
    expect(err.toString(), isEmpty);
  });

  test('start deletes the diary before a build and prints red from the '
      'diary (0084)', () async {
    File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync("""
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
""");
    final model = File(p.join(project.path, 'lib', 'user_model.dart'));
    model.parent.createSync(recursive: true);
    model.writeAsStringSync(
      'class UserModel {\n'
      '  UserModel({required this.id});\n'
      '  final String id;\n'
      '}\n',
    );
    File(p.join(project.path, 'fombok.yaml')).writeAsStringSync("""
version: 1
classes:
  - path: lib/user_model.dart
exclude: []
generate:
  folder: lib/fombok_generated
  mix: false
generated_files_visible: false
""");
    final diaryFile = File(
      p.join(project.path, '.dart_tool', 'fombok', 'build-diary.json'),
    );
    diaryFile.parent.createSync(recursive: true);
    diaryFile.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': 1,
        'ok': false,
        'errors': <Object>[
          <String, Object>{
            'file': 'lib/stale.dart',
            'line': 1,
            'message': 'Stale error from a previous build.',
          },
        ],
      }),
    );
    final out = StringBuffer();
    final err = StringBuffer();
    final stop = Completer<void>();
    final code = await cli(
      out: out,
      err: err,
      watchStop: stop.future,
      watchPollInterval: const Duration(milliseconds: 1),
      watchRunner: (command, onStdoutLine, onStderrLine) async {
        commands.add(command);
        expect(
          diaryFile.existsSync(),
          isFalse,
          reason: 'The stale diary is deleted before the build starts.',
        );
        diaryFile.parent.createSync(recursive: true);
        diaryFile.writeAsStringSync(
          jsonEncode(<String, Object>{
            'version': 1,
            'ok': false,
            'errors': <Object>[
              <String, Object>{
                'file': 'lib/user_model.dart',
                'line': 4,
                'column': 1,
                'message': 'Expected an identifier.',
              },
            ],
          }),
        );
        Timer(const Duration(milliseconds: 20), () {
          if (!stop.isCompleted) {
            stop.complete();
          }
        });
        return 1;
      },
    ).run(['start']);

    expect(code, 0);
    expect(out.toString(), contains('Generating...'));
    expect(
      err.toString().trim(),
      'Error in lib/user_model.dart:4: Expected an identifier.',
    );
  });

  test(
    'start -g refuses a pubspec symbolic link outside the project',
    () async {
      final outside = Directory.systemTemp.createTempSync(
        'fombok_cli_outside_',
      );
      addTearDown(() => outside.deleteSync(recursive: true));
      final outsidePubspec = File(p.join(outside.path, 'pubspec.yaml'))
        ..writeAsStringSync(_projectPubspec);
      final pubspec = File(p.join(project.path, 'pubspec.yaml'));
      pubspec.deleteSync();
      Link(pubspec.path).createSync(outsidePubspec.path);

      await expectLater(
        cli(out: StringBuffer(), err: StringBuffer()).run(['start', '-g']),
        throwsA(isA<FileSystemException>()),
      );
      expect(outsidePubspec.readAsStringSync(), _projectPubspec);
    },
  );

  group('start discovery without the analyzer (decision 0083)', () {
    void writeInstalledProject({
      required List<String> classes,
      List<String> exclude = const <String>[],
    }) {
      File(p.join(project.path, 'pubspec.yaml')).writeAsStringSync('''
name: sample_app
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  fombok: ^1.0.0
''');
      final entries = classes.map((path) => '  - path: $path').join('\n');
      final exclusions = exclude.map((path) => '  - $path').join('\n');
      File(p.join(project.path, 'fombok.yaml')).writeAsStringSync('''
version: 1
classes:
${entries.isEmpty ? '  []' : entries}
exclude:
${exclusions.isEmpty ? '  []' : exclusions}
generate:
  folder: lib/fombok_generated
  mix: false
generated_files_visible: false
''');
    }

    void writeLibFile(String relative, String content) {
      final file = File(p.join(project.path, relative));
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
    }

    void writeManifest(List<String> files) {
      final file = File(
        p.join(project.path, '.dart_tool', 'fombok', 'discovered.json'),
      );
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('''
{
  "version": 1,
  "files": [${files.map((path) => '"$path"').join(', ')}]
}
''');
    }

    test('reads the manifest and applies exclude and stat', () async {
      writeInstalledProject(
        classes: const <String>[],
        exclude: const <String>['lib/models/legacy.dart'],
      );
      writeLibFile(
        'lib/models/user.dart',
        'class User { User(); final int id = 1; }\n',
      );
      writeLibFile(
        'lib/models/legacy.dart',
        'class Legacy { Legacy(); final int id = 1; }\n',
      );
      writeLibFile(
        'lib/models/unlisted.dart',
        'class Unlisted { Unlisted(); final int id = 1; }\n',
      );
      writeManifest(const <String>[
        'lib/models/user.dart',
        'lib/models/legacy.dart',
        'lib/models/gone.dart',
      ]);

      final out = StringBuffer();
      final code = await cli(out: out, err: StringBuffer()).run(['start']);

      expect(code, 0, reason: out.toString());
      final text = out.toString();
      expect(text, contains('Fombok will generate 1 file(s):'));
      expect(text, contains('  lib/models/user.dart'));
      expect(text, isNot(contains('lib/models/legacy.dart')));
      expect(text, isNot(contains('lib/models/gone.dart')));
      expect(
        text,
        isNot(contains('lib/models/unlisted.dart')),
        reason: 'With a manifest present the watcher never scans the sources.',
      );
    });

    test('falls back to the light scanner without a manifest', () async {
      writeInstalledProject(classes: const <String>[]);
      writeLibFile('lib/models/user.dart', '''
class User {
  User({required this.id});
  final String id;
}
''');
      writeLibFile('lib/widgets/card.dart', '''
class CardView extends StatelessWidget {
  const CardView({super.key});
  final String title = '';
}
''');

      final out = StringBuffer();
      final code = await cli(out: out, err: StringBuffer()).run(['start']);

      expect(code, 0, reason: out.toString());
      final text = out.toString();
      expect(text, contains('Fombok will generate 1 file(s):'));
      expect(text, contains('  lib/models/user.dart'));
      expect(text, isNot(contains('lib/widgets/card.dart')));
      expect(
        File(p.join(project.path, '.dart_tool', 'fombok', 'discovered.json'))
            .existsSync(),
        isFalse,
        reason: 'The watcher only reads the manifest; the builder writes it.',
      );
    });

    test(
      'a manifest path with a missing classes entry stops before watch',
      () async {
        writeInstalledProject(classes: const <String>['lib/models/gone.dart']);
        writeLibFile(
          'lib/models/user.dart',
          'class User { User(); final int id = 1; }\n',
        );
        writeManifest(const <String>['lib/models/user.dart']);

        final out = StringBuffer();
        final err = StringBuffer();
        final code = await cli(out: out, err: err).run(['start']);

        expect(code, 66);
        expect(err.toString(), contains('lib/models/gone.dart'));
        expect(commands, isEmpty);
      },
    );
  });
}
