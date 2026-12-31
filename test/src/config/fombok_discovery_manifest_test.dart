import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/config/fombok_discovery_manifest.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fombok_manifest_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('writes and reads .dart_tool/fombok/discovered.json', () {
    final manifest = FombokDiscoveryManifest(
      files: const <String>[
        'lib/models/user.dart',
        'lib/models/order.dart',
        './lib/models/user.dart',
        'lib/models/user.g.dart',
      ],
    );
    manifest.write(root);

    final file = File(
      p.join(root.path, '.dart_tool', 'fombok', 'discovered.json'),
    );
    expect(file.existsSync(), isTrue);
    final decoded =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded['version'], fombokManifestVersion);
    expect(decoded['files'], [
      'lib/models/order.dart',
      'lib/models/user.dart',
    ]);

    final read = FombokDiscoveryManifest.read(root);
    expect(read, isNotNull);
    expect(read!.version, fombokManifestVersion);
    expect(read.files, [
      'lib/models/order.dart',
      'lib/models/user.dart',
    ]);
  });

  test('returns null when the manifest is missing or malformed', () {
    expect(FombokDiscoveryManifest.read(root), isNull);

    final file = File(
      p.join(root.path, '.dart_tool', 'fombok', 'discovered.json'),
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{not json');
    expect(FombokDiscoveryManifest.read(root), isNull);

    file.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': fombokManifestVersion + 1,
        'files': <String>['lib/user.dart'],
      }),
    );
    expect(FombokDiscoveryManifest.read(root), isNull);

    file.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': fombokManifestVersion,
        'files': <Object>['lib/user.dart', 7],
      }),
    );
    expect(FombokDiscoveryManifest.read(root), isNull);
  });

  test('an identical write keeps the file untouched', () {
    final manifest = FombokDiscoveryManifest(
      files: const <String>['lib/user.dart'],
    );
    manifest.write(root);
    final file = FombokDiscoveryManifest.fileIn(root);
    final before = file.lastModifiedSync();
    manifest.write(root);
    expect(file.lastModifiedSync(), before);
    expect(
      root
          .listSync(recursive: true)
          .whereType<File>()
          .where((entry) => entry.path.endsWith('.tmp')),
      isEmpty,
    );
  });
}
