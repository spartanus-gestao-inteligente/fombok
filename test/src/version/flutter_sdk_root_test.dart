import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/version/flutter_sdk_root.dart';
import 'package:path/path.dart' as p;

Directory _fakeRoot(String parent, String name, {String version = '3.50.4'}) {
  final root = Directory(p.join(parent, name))..createSync(recursive: true);
  File(p.join(root.path, 'version')).writeAsStringSync('$version\n');
  final json = File(p.join(root.path, 'bin', 'cache', 'flutter.version.json'))
    ..createSync(recursive: true);
  json.writeAsStringSync('{"frameworkVersion":"$version"}');
  final dart = File(
    p.join(root.path, 'bin', 'cache', 'dart-sdk', 'bin', 'dart'),
  )..createSync(recursive: true);
  dart.writeAsStringSync('fake dart');
  return root;
}

void main() {
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('fombok_sdk_root_');
  });

  tearDown(() {
    temp.deleteSync(recursive: true);
  });

  test('accepts the Flutter root that owns the executing executable and '
      'ignores a foreign FLUTTER_ROOT', () {
    final real = _fakeRoot(temp.path, 'real_flutter');
    final foreign = _fakeRoot(temp.path, 'foreign_flutter', version: '9.9.9');
    final executable = p.join(
      real.path,
      'bin',
      'cache',
      'dart-sdk',
      'bin',
      'dart',
    );
    final trusted = fombokTrustedFlutterRoot(
      environment: {'FLUTTER_ROOT': foreign.path},
      resolvedExecutable: executable,
    );
    expect(trusted, isNotNull);
    expect(p.equals(trusted!, real.resolveSymbolicLinksSync()), isTrue);
    expect(p.equals(trusted, foreign.resolveSymbolicLinksSync()), isFalse);
  });

  test('refuses a user supplied root when the executable belongs to no '
      'Flutter root', () {
    final foreign = _fakeRoot(temp.path, 'foreign_flutter');
    final otherDir = Directory(p.join(temp.path, 'standalone'))
      ..createSync(recursive: true);
    final executable = File(p.join(otherDir.path, 'dart'))
      ..writeAsStringSync('');
    final trusted = fombokTrustedFlutterRoot(
      environment: {'FLUTTER_ROOT': foreign.path},
      resolvedExecutable: executable.path,
    );
    expect(trusted, isNull);
    expect(
      fombokTrustedFlutterRoot(
        environment: {'FLUTTER_HOME': foreign.path},
        resolvedExecutable: executable.path,
      ),
      isNull,
    );
  });

  test('accepts an environment root only when its Dart binary is the '
      'executing executable', () {
    final root = _fakeRoot(temp.path, 'home_flutter');
    final executable = p.join(
      root.path,
      'bin',
      'cache',
      'dart-sdk',
      'bin',
      'dart',
    );
    final trusted = fombokTrustedFlutterRoot(
      environment: {'FLUTTER_HOME': root.path},
      resolvedExecutable: executable,
    );
    expect(trusted, isNotNull);
    expect(p.equals(trusted!, root.resolveSymbolicLinksSync()), isTrue);
  });
}
