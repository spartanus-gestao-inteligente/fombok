import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/watch_signature.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fombok_watch_sig_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  void write(String relative, String content) {
    final file = File(p.join(root.path, relative));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  String signature() => fombokWatchSignature(
    projectRoot: root,
    config: const FombokConfig(),
  );

  test('changes with a source edit, a new file and the manifest', () {
    write('fombok.yaml', 'version: 1\n');
    write('lib/models/user.dart', 'class User {}\n');
    final first = signature();

    write('lib/models/user.dart', 'class User { final int id = 1; }\n');
    final edited = signature();
    expect(edited, isNot(first));

    write('lib/models/order.dart', 'class Order {}\n');
    final added = signature();
    expect(added, isNot(edited));

    write('.dart_tool/fombok/discovered.json', '{"version":1,"files":[]}');
    final withManifest = signature();
    expect(withManifest, isNot(added));

    write('fombok.yaml', 'version: 1\nexclude: []\n');
    expect(signature(), isNot(withManifest));
  });

  test('ignores generated files and the generated folder', () {
    write('lib/models/user.dart', 'class User {}\n');
    final first = signature();

    write('lib/models/user.g.dart', 'class UserGenerated {}\n');
    write('lib/fombok_generated/models/user.generated.dart', '// generated\n');
    write('lib/custom_generated/models/user.generated.dart', '// generated\n');
    expect(signature(), first);
  });
}
