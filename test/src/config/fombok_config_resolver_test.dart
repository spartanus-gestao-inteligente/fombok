import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_config_resolver.dart';
import 'package:fombok/src/config/fombok_discovery_manifest.dart';
import 'package:fombok/src/config/fombok_light_discovery.dart';
import 'package:path/path.dart' as p;

import '../../support/project_paths.dart';

const String _plainModel = '''
class User {
  User({required this.id});
  final String id;
}
''';

const String _widget = '''
class CardView extends StatelessWidget {
  const CardView({super.key});
  final String title = '';
}
''';

void main() {
  group('FombokConfigResolver with the builder manifest (0083)', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('fombok_resolver_test');
    });

    tearDown(() {
      root.deleteSync(recursive: true);
    });

    void write(String relative, String content) {
      final file = File(p.join(root.path, relative));
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
    }

    test('reads the manifest and applies exclude and stat, without the '
        'analyzer', () {
      write('lib/models/user.dart', _plainModel);
      write('lib/models/legacy.dart', _plainModel);
      write('lib/models/extra.dart', _plainModel);
      FombokDiscoveryManifest(
        files: const <String>[
          'lib/models/user.dart',
          'lib/models/legacy.dart',
          'lib/models/gone.dart',
        ],
      ).write(root);
      final config = FombokConfigParser.parse('''
version: 1
exclude:
  - lib/models/legacy.dart
''');
      final resolved = FombokConfigResolver.resolve(root, config);

      expect(resolved.enabledPaths, ['lib/models/user.dart']);
      expect(resolved.discoveredPaths, ['lib/models/user.dart']);
      expect(resolved.eligiblePaths, [
        'lib/models/legacy.dart',
        'lib/models/user.dart',
      ]);
      expect(
        resolved.enabledPaths,
        isNot(contains('lib/models/extra.dart')),
        reason: 'A file absent from the manifest must not be analyzed again.',
      );
      expect(
        resolved.enabledPaths,
        isNot(contains('lib/models/gone.dart')),
        reason: 'The stat check drops a manifest entry that no longer exists.',
      );
    });

    test('reports missing classes entries by stat', () {
      write('lib/models/user.dart', _plainModel);
      FombokDiscoveryManifest(files: const <String>['lib/models/user.dart'])
          .write(root);
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/models/user.dart
  - path: lib/models/gone.dart
''');
      final resolved = FombokConfigResolver.resolve(root, config);
      expect(resolved.enabledPaths, ['lib/models/user.dart']);
      expect(resolved.missingEntries, ['lib/models/gone.dart']);
    });
  });

  group('FombokConfigResolver fallback without a manifest (0083)', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('fombok_resolver_fallback_');
    });

    tearDown(() {
      root.deleteSync(recursive: true);
    });

    void write(String relative, String content) {
      final file = File(p.join(root.path, relative));
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
    }

    test('uses the light scanner when the manifest is absent', () {
      write('lib/models/user.dart', _plainModel);
      write('lib/models/status.dart', 'enum Status { active, fombokUnknown }');
      write('lib/widgets/card.dart', _widget);
      write('lib/models/user.g.dart', _plainModel);
      write('lib/fombok_generated/models/user.generated.dart', _plainModel);
      write('lib/models/legacy.dart', _plainModel);
      final config = FombokConfigParser.parse('''
version: 1
exclude:
  - lib/models/legacy.dart
''');
      final resolved = FombokConfigResolver.resolve(root, config);

      expect(resolved.enabledPaths, [
        'lib/models/status.dart',
        'lib/models/user.dart',
      ]);
      expect(resolved.discoveredPaths, resolved.enabledPaths);
      expect(resolved.eligiblePaths, [
        'lib/models/legacy.dart',
        'lib/models/status.dart',
        'lib/models/user.dart',
      ]);
    });

    test('a light scanner skips UI types, private names and static only '
        'classes', () {
      expect(FombokLightDiscovery.isLikelyEligibleSource(_plainModel), isTrue);
      expect(
        FombokLightDiscovery.isLikelyEligibleSource(
          'enum Status { active, fombokUnknown }',
        ),
        isTrue,
      );
      expect(
        FombokLightDiscovery.isLikelyEligibleSource('''
import 'package:fombok/fombok.dart';

@FombokApi()
abstract class UserApi {
  @GET('/users')
  Future<void> list();
}
'''),
        isTrue,
      );
      expect(
        FombokLightDiscovery.isLikelyEligibleSource('''
import 'package:fombok/fombok.dart';

@FombokModel()
class DocumentNumberFields {
  @NotNull(message: 'Informe o numero.')
  @Cpf(message: 'CPF invalido')
  final String? cpf;
}
'''),
        isTrue,
        reason: 'Annotated fields count even without an explicit constructor.',
      );
      expect(FombokLightDiscovery.isLikelyEligibleSource(_widget), isFalse);
      expect(
        FombokLightDiscovery.isLikelyEligibleSource(
          'class _Hidden { _Hidden(); final int id = 0; }',
        ),
        isFalse,
      );
      expect(
        FombokLightDiscovery.isLikelyEligibleSource('''
class Hidden {
  Hidden._();
  final int id = 0;
}
'''),
        isFalse,
      );
      expect(
        FombokLightDiscovery.isLikelyEligibleSource('''
class Empty {
  Empty();
  static const int x = 1;
  final int _hidden = 0;
}
'''),
        isFalse,
      );
    });
  });

  test('the CLI import closure pulls package:analyzer only through the '
      'constructor syncer', () {
    final visited = <String>{};
    final pending = <String>['bin/fombok.dart'];
    final analyzerRefs = <String>[];
    final importPattern = RegExp(
      r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );
    while (pending.isNotEmpty) {
      var relative = pending.removeLast().replaceAll('\\', '/');
      if (relative.startsWith('./')) {
        relative = relative.substring(2);
      }
      if (!visited.add(relative)) {
        continue;
      }
      final file = File(projectPath(relative));
      if (!file.existsSync()) {
        continue;
      }
      final text = file.readAsStringSync();
      for (final match in importPattern.allMatches(text)) {
        final uri = match.group(1)!;
        if (uri.startsWith('dart:')) {
          continue;
        }
        if (uri.startsWith('package:fombok/')) {
          pending.add('lib/${uri.substring('package:fombok/'.length)}');
          continue;
        }
        if (uri.startsWith('package:')) {
          if (uri.contains('analyzer')) {
            analyzerRefs.add('$relative -> $uri');
          }
          continue;
        }
        pending.add(p.normalize(p.join(p.dirname(relative), uri)));
      }
    }
    expect(
      analyzerRefs.every(
        (ref) => ref.startsWith('lib/src/cli/constructor_syncer.dart -> '),
      ),
      isTrue,
      reason:
          'Only the constructor syncer may parse sources with the analyzer; '
          'its imports were: $analyzerRefs',
    );
    expect(visited, contains('lib/src/cli/constructor_syncer.dart'));
    expect(visited, contains('lib/src/cli/fombok_cli.dart'));
    expect(visited, contains('lib/src/config/fombok_config_resolver.dart'));
    expect(visited, contains('lib/src/config/fombok_light_discovery.dart'));
    expect(
      visited,
      isNot(contains('lib/src/config/fombok_model_discovery.dart')),
    );
  });
}
