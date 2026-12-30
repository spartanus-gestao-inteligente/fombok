import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_config_parser.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:path/path.dart' as p;

const String _plainModel = '''
class User {
  User({required this.id});
  final String id;
}
''';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fombok_discovery_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  void write(String relative, String content) {
    final file = File(p.join(root.path, relative));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  group('isEligibleSource (decision 0060)', () {
    test('a public concrete class with public constructor and fields', () {
      expect(FombokModelDiscovery.isEligibleSource(_plainModel), isTrue);
      expect(
        FombokModelDiscovery.isEligibleSource(
          'class Product { final int price; const Product(this.price); }',
        ),
        isTrue,
      );
      expect(
        FombokModelDiscovery.isEligibleSource(
          'class GetterModel { String get name => "x"; }',
        ),
        isTrue,
      );
    });

    test('a public @FombokApi class is a client even when abstract', () {
      expect(
        FombokModelDiscovery.isEligibleSource('''
import 'package:fombok/fombok.dart';

@FombokApi()
abstract class UserApi {
  @GET('/users')
  Future<void> list();
}
'''),
        isTrue,
      );
    });

    test('the old @RestApi annotation is no longer recognized as a client', () {
      expect(
        FombokModelDiscovery.isEligibleSource('''
import 'package:fombok/fombok.dart';

@RestApi()
abstract class LegacyApi {
  @GET('/users')
  Future<void> list();
}
'''),
        isFalse,
      );
    });

    test('a file with only a public enum is eligible', () {
      expect(
        FombokModelDiscovery.isEligibleSource(
          'enum Status { active, fombokUnknown }',
        ),
        isTrue,
      );
      expect(
        FombokModelDiscovery.isEligibleSource(
          'enum _Hidden { active, fombokUnknown }',
        ),
        isFalse,
      );
    });

    test('a file with a class and a public enum is eligible', () {
      expect(
        FombokModelDiscovery.isEligibleSource('''
enum Status { active, fombokUnknown }

class User {
  User({required this.name});
  final String name;
  Status status = Status.active;
}
'''),
        isTrue,
      );
      expect(
        FombokModelDiscovery.isEligibleSource('''
enum _Hidden { active }

class HiddenByPrivateEnum {
  HiddenByPrivateEnum({required this.id});
  final int id;
}
'''),
        isTrue,
        reason: 'The public class makes the file eligible even with a private enum.',
      );
    });

    test('widgets, State, ChangeNotifier, mixins and extensions are skipped', () {
      final notModels = <String, String>{
        'stateless widget': 'class CardView extends StatelessWidget { const CardView(); final String title = ""; }',
        'stateful widget': 'class PageView extends StatefulWidget { const PageView(); final int count = 0; }',
        'State':
            'class _PageState extends State<PageView> { final int count = 0; }',
        'public State':
            'class PageState extends State<PageView> { final int count = 0; }',
        'ChangeNotifier':
            'class Cart extends ChangeNotifier { final int total = 0; }',
        'mixin': 'mixin Logging { final int level = 0; }',
        'mixin class': 'mixin class Shared { final int field = 0; Shared(); }',
        'extension':
            'extension Formatting on String { int get size => length; }',
        'abstract class': 'abstract class Base { Base(); final int id = 0; }',
        'interface class':
            'interface class Contract { Contract(); final int id = 0; }',
        'sealed class': 'sealed class Result { Result(); final int id = 0; }',
        'private class': 'class _Hidden { _Hidden(); final int id = 0; }',
        'private constructor only':
            'class Hidden { Hidden._(); final int id = 0; }',
        'factory constructor only': 'class FactoryOnly { factory FactoryOnly() => FactoryOnly._(); FactoryOnly._(); final int id = 0; }',
        'no public field': 'class Empty { Empty(); final int _hidden = 0; static const int x = 1; }',
        'private enum': 'enum _Status { active, fombokUnknown }',
        'only exports': "export 'src/other.dart';",
      };
      for (final entry in notModels.entries) {
        expect(
          FombokModelDiscovery.isEligibleSource(entry.value),
          isFalse,
          reason: '${entry.key} must not be discovered as a model',
        );
      }
    });
  });

  group('resolve (decision 0060)', () {
    test('discovers eligible models under lib without any config line', () {
      write('lib/models/user.dart', _plainModel);
      write('lib/models/order.dart', _plainModel);
      write('lib/widgets/card.dart', '''
class CardView extends StatelessWidget {
  const CardView({super.key});
  final String title = "";
}
''');
      write('lib/fombok_generated/user.generated.dart', _plainModel);
      write('lib/models/user.g.dart', _plainModel);
      write('lib/models/user.freezed.dart', _plainModel);
      final resolved = FombokModelDiscovery.resolve(root, const FombokConfig());
      expect(resolved.enabledPaths, [
        'lib/models/order.dart',
        'lib/models/user.dart',
      ]);
    });

    test(
      'discovers public enum files automatically and excludes them on request',
      () {
        write('lib/models/user.dart', _plainModel);
        write(
          'lib/models/status.dart',
          'enum Status { active, fombokUnknown }',
        );
        write('lib/models/role.dart', 'enum Role { admin, fombokUnknown }');
        write('lib/models/private_status.dart', 'enum _Status { active }');
        write(
          'lib/models/mixed.dart',
          'enum MixedStatus { active, fombokUnknown }\n$_plainModel',
        );
        final withoutExclude = FombokModelDiscovery.resolve(
          root,
          const FombokConfig(),
        );
        expect(withoutExclude.enabledPaths, [
          'lib/models/mixed.dart',
          'lib/models/role.dart',
          'lib/models/status.dart',
          'lib/models/user.dart',
        ]);
        final withExclude = FombokModelDiscovery.resolve(
          root,
          FombokConfigParser.parse('''
version: 1
exclude:
  - lib/models/role.dart
'''),
        );
        expect(withExclude.enabledPaths, [
          'lib/models/mixed.dart',
          'lib/models/status.dart',
          'lib/models/user.dart',
        ]);
      },
    );

    test('exclude accepts files and folders', () {
      write('lib/models/user.dart', _plainModel);
      write('lib/models/legacy.dart', _plainModel);
      write('lib/widgets/card.dart', _plainModel);
      final config = FombokConfigParser.parse('''
version: 1
exclude:
  - lib/models/legacy.dart
  - lib/widgets
''');
      final resolved = FombokModelDiscovery.resolve(root, config);
      expect(resolved.enabledPaths, ['lib/models/user.dart']);
      expect(resolved.missingEntries, isEmpty);
    });

    test('a classes entry overrides an auto-discovered enum file', () {
      write('lib/models/user.dart', _plainModel);
      write('lib/models/status.dart', 'enum Status { active, fombokUnknown }');
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/models/status.dart
    caseStyle: upperSnake
''');
      final resolved = FombokModelDiscovery.resolve(root, config);
      expect(resolved.enabledPaths, [
        'lib/models/status.dart',
        'lib/models/user.dart',
      ]);
      expect(
        resolved.entryFor('lib/models/status.dart').caseStyle,
        FombokCaseStyle.upperSnake,
      );
      expect(
        resolved.entryFor('lib/models/user.dart').caseStyle,
        FombokCaseStyle.camel,
      );
    });

    test('reports classes entries that are excluded or missing', () {
      write('lib/models/user.dart', _plainModel);
      final config = FombokConfigParser.parse('''
version: 1
classes:
  - path: lib/models/user.dart
  - path: lib/models/gone.dart
exclude:
  - lib/models/user.dart
''');
      final resolved = FombokModelDiscovery.resolve(root, config);
      expect(resolved.enabledPaths, isEmpty);
      expect(resolved.excludedConflicts, ['lib/models/user.dart']);
      expect(resolved.missingEntries, ['lib/models/gone.dart']);
    });
  });
}
