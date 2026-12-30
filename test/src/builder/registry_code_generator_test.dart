import 'package:fombok/src/builder/registry_code_generator.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fombokRegistryCode', () {
    test('exports every enabled file, sorted by generated name', () {
      const config = FombokConfig(
        classes: [
          FombokClassEntry(path: 'lib/features/user/model.dart', yes: true),
          FombokClassEntry(path: 'lib/features/order/model.dart', yes: true),
          FombokClassEntry(path: 'lib/disabled.dart', yes: false),
        ],
      );
      final code = fombokRegistryCode(config);
      expect(
        code,
        contains("export 'features__order__model.generated.dart';"),
      );
      expect(code, contains("export 'features__user__model.generated.dart';"));
      expect(code, isNot(contains('disabled')));
      expect(
        code.indexOf('features__order__model'),
        lessThan(code.indexOf('features__user__model')),
      );
      expect(code, contains('GENERATED CODE - DO NOT MODIFY BY HAND'));
      expect(code, contains('flutter pub run fombok start -g'));
    });

    test('an empty configuration still produces a valid registry', () {
      final code = fombokRegistryCode(const FombokConfig());
      expect(code, contains('No class is enabled'));
      expect(code, contains('const List<String> fombokGeneratedFiles'));
    });
  });
}
