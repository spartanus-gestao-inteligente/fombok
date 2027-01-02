import 'package:fombok/src/cli/build_yaml_merger.dart';
import 'package:fombok/src/config/fombok_config_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('FombokBuildYamlMerger', () {
    test('creates the template when there is no build.yaml', () {
      final merged = FombokBuildYamlMerger.merge(null);
      final doc = loadYaml(merged) as Map;
      final defaults = (doc['targets'] as Map)['\$default'] as Map;
      expect((defaults['sources'] as List).contains('fombok.yaml'), isTrue);
      final builders = defaults['builders'] as Map;
      expect((builders['fombok:fombok_source'] as Map)['enabled'], isTrue);
      expect((builders['fombok:fombok_registry'] as Map)['enabled'], isTrue);
      expect(FombokBuildYamlMerger.alreadyMerged(merged), isTrue);
    });

    test('merges into an existing build.yaml without duplicating', () {
      const existing = '''
targets:
  \$default:
    sources:
      - lib/**
      - test/**
    builders:
      json_serializable:
        enabled: true
''';
      final merged = FombokBuildYamlMerger.merge(existing);
      expect(FombokBuildYamlMerger.alreadyMerged(merged), isTrue);
      final doc = loadYaml(merged) as Map;
      final defaults = (doc['targets'] as Map)['\$default'] as Map;
      expect((defaults['sources'] as List), contains('fombok.yaml'));
      expect((defaults['sources'] as List), contains('lib/**'));
      final builders = defaults['builders'] as Map;
      expect((builders['json_serializable'] as Map)['enabled'], isTrue);
      expect((builders['fombok:fombok_source'] as Map)['enabled'], isTrue);
      expect((builders['fombok:fombok_registry'] as Map)['enabled'], isTrue);
      // Idempotent on the second run.
      expect(FombokBuildYamlMerger.merge(merged), merged);
    });

    test('adds the missing builders to an existing builders section', () {
      const existing = '''
targets:
  \$default:
    sources:
      - fombok.yaml
      - lib/**
    builders:
      fombok:fombok_source:
        enabled: false
''';
      final merged = FombokBuildYamlMerger.merge(existing);
      final doc = loadYaml(merged) as Map;
      final builders =
          ((doc['targets'] as Map)['\$default'] as Map)['builders'] as Map;
      expect((builders['fombok:fombok_source'] as Map)['enabled'], isTrue);
      expect((builders['fombok:fombok_registry'] as Map)['enabled'], isTrue);
      expect((doc['targets'] as Map)['\$default'] as Map, contains('sources'));
    });

    test(
      'an invalid build.yaml fails with a readable error, not a stack trace',
      () {
        expect(
          () => FombokBuildYamlMerger.merge('targets: [unclosed'),
          throwsA(
            isA<FombokConfigException>().having(
              (error) => error.message,
              'message',
              allOf(contains('build.yaml'), contains('YAML')),
            ),
          ),
        );
      },
    );

    test('keeps fombok_translations.yaml out of the sources by default', () {
      final merged = FombokBuildYamlMerger.merge(null);
      final doc = loadYaml(merged) as Map;
      final defaults = (doc['targets'] as Map)['\$default'] as Map;
      expect(
        (defaults['sources'] as List).contains('fombok_translations.yaml'),
        isFalse,
      );
    });

    test(
      'adds fombok_translations.yaml to the sources when translations is on',
      () {
        final fresh = FombokBuildYamlMerger.merge(null, translations: true);
        final freshDefaults =
            ((loadYaml(fresh) as Map)['targets'] as Map)['\$default'] as Map;
        expect(
          (freshDefaults['sources'] as List),
          containsAll(<String>['fombok.yaml', 'fombok_translations.yaml']),
        );
        expect(
          FombokBuildYamlMerger.alreadyMerged(fresh, translations: true),
          isTrue,
        );
        expect(FombokBuildYamlMerger.alreadyMerged(fresh), isTrue);

        const existing = '''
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
''';
        expect(FombokBuildYamlMerger.alreadyMerged(existing), isTrue);
        expect(
          FombokBuildYamlMerger.alreadyMerged(existing, translations: true),
          isFalse,
        );
        final merged = FombokBuildYamlMerger.merge(
          existing,
          translations: true,
        );
        final defaults =
            ((loadYaml(merged) as Map)['targets'] as Map)['\$default'] as Map;
        final sources = (defaults['sources'] as List).cast<String>();
        expect(sources, contains('fombok_translations.yaml'));
        expect(
          sources.where((source) => source == 'fombok_translations.yaml'),
          hasLength(1),
        );
        expect(FombokBuildYamlMerger.merge(merged, translations: true), merged);
      },
    );

    test('adds the default target when a build.yaml has other targets', () {
      const existing = '''
targets:
  \$default:
    builders:
      some_builder:
        enabled: true
''';
      final merged = FombokBuildYamlMerger.merge(existing);
      expect(FombokBuildYamlMerger.alreadyMerged(merged), isTrue);
    });
  });
}
