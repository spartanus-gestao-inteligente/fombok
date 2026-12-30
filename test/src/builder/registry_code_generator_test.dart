import 'package:fombok/src/builder/registry_code_generator.dart';
import 'package:fombok/src/config/fombok_config.dart';
import 'package:fombok/src/config/fombok_model_discovery.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fombokRegistryCode', () {
    test('exports every enabled file, sorted by generated name', () {
      const config = FombokConfig(
        classes: [
          FombokClassEntry(path: 'lib/features/user/model.dart'),
          FombokClassEntry(path: 'lib/features/order/model.dart'),
        ],
      );
      final code = fombokRegistryCode(
        config,
        enabledPaths: const [
          'lib/features/user/model.dart',
          'lib/features/order/model.dart',
        ],
      );
      expect(
        code,
        contains('export "models/features__order__model.generated.dart";'),
      );
      expect(
        code,
        contains('export "models/features__user__model.generated.dart";'),
      );
      expect(
        code.indexOf('features__order__model'),
        lessThan(code.indexOf('features__user__model')),
      );
      expect(code, contains('GENERATED CODE - DO NOT MODIFY BY HAND'));
      expect(code, contains('dart run fombok start -g'));
      expect(code, contains('void fombokRegisterFieldDescriptors()'));
    });

    test('writes every category output and registers validation maps', () {
      const config = FombokConfig();
      final code = fombokRegistryCode(
        config,
        enabledPaths: const [
          'lib/models/order.dart',
          'lib/models/status.dart',
          'lib/api/order_api.dart',
        ],
        profiles: const {
          'lib/models/order.dart': FombokSourceProfile(
            hasModels: true,
            hasEnums: true,
            hasValidations: true,
          ),
          'lib/models/status.dart': FombokSourceProfile(hasEnums: true),
          'lib/api/order_api.dart': FombokSourceProfile(hasApi: true),
        },
      );
      expect(code, contains('export "models/models__order.generated.dart";'));
      expect(code, contains('export "enums/models__order.generated.dart";'));
      expect(
        code,
        contains('export "validations/models__order.generated.dart";'),
      );
      expect(code, contains('export "enums/models__status.generated.dart";'));
      expect(code, contains('export "api/api__order_api.generated.dart";'));
      expect(
        code,
        contains(
          'import "validations/models__order.generated.dart" '
          'as fombokValidations0;',
        ),
      );
      expect(
        code,
        contains('fombokValidations0.modelsOrderFombokFieldDescriptors'),
      );
      expect(code, isNot(contains('models__statusFombokFieldDescriptors')));
      expect(code, contains('FombokFieldDescriptorRegistry.registerAll('));
    });

    test('escapes quotes and control characters in generated paths', () {
      final code = fombokRegistryCode(
        const FombokConfig(),
        enabledPaths: const ['lib/a"b\nc.dart'],
      );
      expect(code, contains(r'export "models/a\"b\nc.generated.dart";'));
      expect(
        code.split('\n').where((line) => line.startsWith('export ')),
        hasLength(1),
      );
    });

    test('an empty configuration still produces a valid registry', () {
      final code = fombokRegistryCode(const FombokConfig());
      expect(code, contains('No eligible model'));
      expect(code, contains('const List<String> fombokGeneratedFiles'));
      expect(code, contains('void fombokRegisterFieldDescriptors()'));
    });
  });
}
