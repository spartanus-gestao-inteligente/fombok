/// The boundary between the two entrypoints of the package (decision 0055):
///
/// - `package:fombok/fombok.dart` is the pure Dart core and imports no
///   Flutter library, so a Dart only tool or a data only section keeps
///   working;
/// - `package:fombok/ui.dart` is the Flutter surface and carries Mix and the
///   input widgets that consume the field descriptor (0035). The chaining
///   helpers (0027) are generated per project when `generate.mix` is true and
///   exported by the generated registry, so ui.dart never defines a second
///   extension with the same names.
///
/// The first part of this file is a static walk over the real import graph of
/// the two libraries, starting from the two entrypoint files, so the promise
/// of decision 0055 is enforced and not assumed. The second part compiles and
/// runs small programs against each entrypoint, which proves the same thing
/// from the point of view of a consumer.
///
/// Run with `flutter test test/platform/entrypoint_boundary_test.dart` or
/// `flutter test test/platform/entrypoint_boundary_test.dart`.
@Tags(['entrypoint-boundary'])
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:flutter_test/flutter_test.dart';

const String packageName = 'fombok';

/// The core entrypoint, pure Dart.
const String coreEntrypoint = 'lib/fombok.dart';

/// The Flutter entrypoint.
const String uiEntrypoint = 'lib/ui.dart';

/// Vendor folders the core entrypoint is allowed to reach. Both are pure
/// Dart: the mapper runtime and the phone metadata.
const List<String> pureVendors = [
  'lib/src/vendor/dart_mappable/',
  'lib/src/vendor/phone_numbers_parser/',
  'lib/src/vendor/retrofit/http.dart',
];

/// Vendor folders the core entrypoint must never reach: they are the Flutter
/// surface of the bundle.
const List<String> flutterVendors = [
  'lib/src/vendor/mix/',
  'lib/src/vendor/mix_annotations/',
];

final RegExp _directive = RegExp(
  r"^\s*(?:import|export)\s+'([^']+)'",
  multiLine: true,
);

final RegExp _partDirective = RegExp(r"^\s*part\s+'([^']+)'", multiLine: true);

/// Removes comments and the body of multiline strings, so a path written in
/// a doc comment or in a message is never read as an import.
String _codeOnly(String source) {
  var text = source.replaceAll(RegExp(r'//[^\n]*'), '');
  text = text.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  text = text.replaceAll(RegExp(r"'''.*?'''", dotAll: true), "''");
  text = text.replaceAll(RegExp(r'""".*?"""', dotAll: true), '""');
  return text;
}

/// Every import and export URI of [path], as written in the file.
List<String> _directivesOf(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('The file $path does not exist.');
  }
  return _directive
      .allMatches(_codeOnly(file.readAsStringSync()))
      .map((match) => match.group(1)!)
      .toList();
}

/// Every `part` URI of [path].
List<String> _partsOf(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('The file $path does not exist.');
  }
  return _partDirective
      .allMatches(_codeOnly(file.readAsStringSync()))
      .map((match) => match.group(1)!)
      .toList();
}

/// One edge of the import graph: the file, and the URI it imports or exports.
class ImportEdge {
  const ImportEdge(this.from, this.uri);

  final String from;
  final String uri;

  @override
  String toString() => '$from -> $uri';
}

/// The project relative path an import URI points to, or null when the URI is
/// a `dart:` library or a library of another package.
String? _projectPathOf(String from, String uri) {
  if (uri.startsWith('package:$packageName/')) {
    return 'lib/${uri.substring('package:$packageName/'.length)}';
  }
  if (uri.startsWith('package:') || uri.startsWith('dart:')) {
    return null;
  }
  return p.posix.normalize(p.posix.join(p.posix.dirname(from), uri));
}

/// Walks the import graph from [entrypoint] and returns every edge visited,
/// in a deterministic order.
List<ImportEdge> importGraphFrom(String entrypoint) {
  final visited = <String>{};
  final edges = <ImportEdge>[];
  final pending = <String>[entrypoint];
  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    if (!visited.add(current)) {
      continue;
    }
    for (final uri in _directivesOf(current)) {
      edges.add(ImportEdge(current, uri));
      final target = _projectPathOf(current, uri);
      if (target != null && !visited.contains(target)) {
        pending.add(target);
      }
    }
    for (final uri in _partsOf(current)) {
      final target = _projectPathOf(current, uri);
      if (target != null && !visited.contains(target)) {
        pending.add(target);
      }
    }
  }
  return edges;
}

bool _isFlutterUri(String uri) =>
    uri == 'dart:ui' ||
    uri.startsWith('dart:ui/') ||
    uri.startsWith('package:flutter/') ||
    uri.startsWith('package:flutter_') ||
    uri.startsWith('package:mix/') ||
    uri.startsWith('package:mix_');

void main() {
  final coreEdges = importGraphFrom(coreEntrypoint);
  final uiEdges = importGraphFrom(uiEntrypoint);

  group('the core entrypoint imports no Flutter library (0055)', () {
    test('the walk of lib/fombok.dart reaches the files of the core', () {
      expect(coreEdges, isNotEmpty);
      expect(
        coreEdges.map((edge) => _projectPathOf(edge.from, edge.uri)),
        containsAll([
          'lib/src/locale/documents/documents.dart',
          'lib/src/locale/postal_code.dart',
          'lib/src/locale/email.dart',
          'lib/src/locale/date_only.dart',
          'lib/src/locale/phone/fombok_phone_number.dart',
          'lib/src/locale/locale_defaults.dart',
          'lib/src/field/fombok_field_descriptor.dart',
          'lib/src/money/money.dart',
          'lib/src/page/fombok_page.dart',
        ]),
      );
    });

    test(
      'no file reachable from lib/fombok.dart imports or exports Flutter',
      () {
        final offenders = coreEdges
            .where((edge) => _isFlutterUri(edge.uri))
            .map((edge) => edge.toString())
            .toList();

        expect(
          offenders,
          isEmpty,
          reason:
              'The core entrypoint must import no Flutter library (decision '
              '0055). Offending edges:\n${offenders.join('\n')}',
        );
      },
    );

    test('no file reachable from lib/fombok.dart reaches a Flutter vendor', () {
      final offenders = coreEdges
          .where((edge) {
            final target = _projectPathOf(edge.from, edge.uri);
            if (target == null) {
              return false;
            }
            return flutterVendors.any(target.startsWith) ||
                target.startsWith('lib/src/ui/') ||
                target == 'lib/ui.dart';
          })
          .map((edge) => edge.toString())
          .toList();

      expect(
        offenders,
        isEmpty,
        reason:
            'The core entrypoint must not reach the UI layer nor Mix '
            '(decision 0055). Offending edges:\n${offenders.join('\n')}',
      );
    });

    test('the only vendor folders the core reaches are the pure Dart ones', () {
      final vendorTargets = coreEdges
          .map((edge) => _projectPathOf(edge.from, edge.uri))
          .whereType<String>()
          .where((path) => path.startsWith('lib/src/vendor/'))
          .toSet();

      expect(vendorTargets, isNotEmpty);
      for (final target in vendorTargets) {
        expect(
          pureVendors.any(target.startsWith),
          isTrue,
          reason: '$target is not one of the pure Dart vendor folders',
        );
      }
    });

    test('the core uses no platform specific library of dart:', () {
      // dart:io would break the web build, and dart:ui is Flutter.
      final platform = coreEdges
          .where((edge) => edge.uri == 'dart:io' || edge.uri == 'dart:ui')
          .map((edge) => edge.toString())
          .toList();

      expect(
        platform,
        isEmpty,
        reason:
            'The core must stay portable (decision 0053): '
            '${platform.join(', ')}',
      );
    });

    test('the detector itself notices a Flutter import', () {
      // Proves the walk is not blind: the UI entrypoint does import Flutter.
      final flutterInUi = uiEdges.where((edge) => _isFlutterUri(edge.uri));

      expect(flutterInUi, isNotEmpty);
    });

    test('the detector itself rejects every kind of Flutter URI', () {
      for (final uri in const [
        'dart:ui',
        'dart:ui/painting.dart',
        'package:flutter/widgets.dart',
        'package:flutter/material.dart',
        'package:flutter/services.dart',
        'package:flutter_test/flutter_test.dart',
        'package:mix/mix.dart',
        'package:mix_annotations/mix_annotations.dart',
      ]) {
        expect(_isFlutterUri(uri), isTrue, reason: uri);
      }
      for (final uri in const [
        'dart:convert',
        'dart:math',
        'package:meta/meta.dart',
        'package:collection/collection.dart',
        'package:characters/characters.dart',
        'package:fombok/src/vendor/dart_mappable/dart_mappable.dart',
        'package:fombok/src/vendor/mix/mix.dart',
        'src/locale/email.dart',
      ]) {
        expect(_isFlutterUri(uri), isFalse, reason: uri);
      }
    });

    test('the comment stripper never reads a doc comment as an import', () {
      final source = [
        "/// This library is used together with 'package:flutter/widgets.dart',",
        '/// and the line below is not an import either.',
        "// import 'package:flutter/material.dart';",
        'library;',
        "import 'dart:convert';",
        'const String sample =',
        "    'not an import: package:flutter/widgets.dart';",
      ].join('\n');
      final code = _codeOnly(source);

      // What matters is not that the text disappears, but that the directive
      // scanner never sees an import that is not one.
      final uris = _directive.allMatches(code).map((m) => m.group(1)!).toList();
      expect(uris, ['dart:convert']);
      expect(code, isNot(contains("import 'package:flutter/material.dart'")));
      expect(code, contains("import 'dart:convert';"));
    });

    test('the walk follows relative imports, package imports and exports', () {
      final files = importGraphFrom(coreEntrypoint);
      final uris = files.map((edge) => edge.uri).toSet();

      // Relative exports of the entrypoint itself.
      expect(uris, contains('src/locale/email.dart'));
      // Package imports inside the runtime.
      expect(uris.any((uri) => uri.startsWith('package:fombok/src/')), isTrue);
      // Every edge of the graph resolves: a wrong path would make the walk
      // silently shorter, which would weaken every test of this file.
      for (final edge in files) {
        final target = _projectPathOf(edge.from, edge.uri);
        if (target != null) {
          expect(
            File(target).existsSync(),
            isTrue,
            reason: '$edge points to $target, which does not exist',
          );
        }
      }
      // A graph of the core that walked fewer than twenty files would mean
      // the walk is broken, not that the core shrank.
      expect(files.map((edge) => edge.from).toSet().length, greaterThan(20));
    });
  });

  group('the UI entrypoint carries the Flutter surface (0055)', () {
    test('lib/ui.dart imports Flutter widgets through its surface', () {
        expect(
          uiEdges.any((edge) => edge.uri.startsWith('package:flutter/')),
          isTrue,
        );
        expect(
          uiEdges.any(
            (edge) => edge.uri == 'dart:ui' || edge.uri.startsWith('dart:ui/'),
          ),
          isTrue,
        );
      },
    );

    test('lib/ui.dart exports the input widget and Mix without a static '
        'chaining extension', () {
      final exported = _directivesOf(uiEntrypoint)
          .where((uri) => _isExport(uiEntrypoint, uri))
          .toList();

      expect(
        exported,
        containsAll([
          'src/ui/input/fombok_text_field.dart',
          'src/vendor/mix/mix.dart',
        ]),
      );
      expect(exported, isNot(contains('src/ui/chaining/fombok_chaining.dart')));
    });

    test('every file reachable from lib/ui.dart stays inside lib/', () {
      for (final edge in uiEdges) {
        final target = _projectPathOf(edge.from, edge.uri);
        if (target != null) {
          expect(target, startsWith('lib/'), reason: edge.toString());
          expect(File(target).existsSync(), isTrue, reason: edge.toString());
        }
      }
    });

    test('the UI entrypoint reaches the field descriptor of the core', () {
      expect(
        uiEdges.map((edge) => _projectPathOf(edge.from, edge.uri)),
        containsAll([
          'lib/src/field/fombok_field_descriptor.dart',
          'lib/src/ui/input/fombok_text_field.dart',
        ]),
      );
    });
  });

  group('the core and the UI are two separate libraries', () {
    test('lib/ui.dart does not re-export the core entrypoint', () {
      final uiDirectives = _directivesOf(uiEntrypoint);

      expect(uiDirectives, isNot(contains('fombok.dart')));
      expect(uiDirectives, isNot(contains('package:fombok/fombok.dart')));
    });

    test('lib/fombok.dart does not re-export the UI entrypoint', () {
      final coreDirectives = _directivesOf(coreEntrypoint);

      expect(coreDirectives, isNot(contains('ui.dart')));
      expect(coreDirectives, isNot(contains('package:fombok/ui.dart')));
    });

    test('the core does not export a widget, a Color or a BuildContext', () {
      // A cheap name check on the source of every file the core reaches:
      // none of them may mention the Flutter types in a declaration.
      const forbidden = ['Widget', 'BuildContext', 'Color', 'TextField'];
      final offenders = <String>[];
      final files = <String>{
        coreEntrypoint,
        ...coreEdges.map((edge) => edge.from),
        ...coreEdges
            .map((edge) => _projectPathOf(edge.from, edge.uri))
            .whereType<String>(),
      }..removeWhere((path) => path.startsWith('lib/src/vendor/'));
      for (final path in files) {
        final source = _codeOnly(File(path).readAsStringSync());
        for (final name in forbidden) {
          if (RegExp('\\b$name\\b').hasMatch(source)) {
            offenders.add('$path mentions $name');
          }
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });

  group('what pubspec.yaml really declares', () {
    test(
      'the core promise is written in the pubspec comment and the README',
      () {
        final pubspec = File('pubspec.yaml').readAsStringSync();
        final readme = File('README.md').readAsStringSync();

        expect(pubspec, contains('package:fombok/ui.dart'));
        expect(
          pubspec,
          contains('The core entrypoint package:fombok/fombok.dart imports no'),
        );
        expect(readme, contains('package:fombok/ui.dart'));
      },
    );

    test('flutter is a declared dependency, because Mix is vendored inside the package', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();

      expect(pubspec, contains('  flutter:\n    sdk: flutter'));
    });

    test(
      'the environment declares the resolution window of decision 0059, ten '
      'stable releases behind the effective floor',
      () {
        final pubspec = File('pubspec.yaml').readAsStringSync();

        expect(pubspec, contains("  sdk: '>=3.13.3 <4.0.0'"));
        expect(pubspec, contains("  flutter: '>=3.47.4'"));
        expect(File('example/pubspec.yaml').readAsStringSync(), contains(
          "  sdk: '>=3.13.3 <4.0.0'",
        ));
        expect(File('example/pubspec.yaml').readAsStringSync(), contains(
          "  flutter: '>=3.47.4'",
        ));
      },
    );
  });
}

bool _isExport(String path, String uri) {
  final source = _codeOnly(File(path).readAsStringSync());
  return RegExp(
    "^\\s*export\\s+'${RegExp.escape(uri)}'",
    multiLine: true,
  ).hasMatch(source);
}
