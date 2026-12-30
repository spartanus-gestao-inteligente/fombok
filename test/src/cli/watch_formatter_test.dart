import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/ansi_colors.dart';
import 'package:fombok/src/cli/watch_formatter.dart';
import 'package:path/path.dart' as p;

void main() {
  group('FombokAnsi', () {
    test('emits ANSI only when enabled', () {
      const on = FombokAnsi(enabled: true);
      const off = FombokAnsi(enabled: false);
      expect(on.yellow('Generating...'), '\x1b[33mGenerating...\x1b[0m');
      expect(on.green('Done'), '\x1b[32mDone\x1b[0m');
      expect(on.red('Error'), '\x1b[31mError\x1b[0m');
      expect(off.yellow('Generating...'), 'Generating...');
      expect(off.green('Done'), 'Done');
      expect(off.red('Error'), 'Error');
    });

    test('respects TTY and NO_COLOR', () {
      expect(
        FombokAnsi.resolve(isTerminal: false, environment: const {}).enabled,
        isFalse,
      );
      expect(
        FombokAnsi.resolve(isTerminal: true, environment: const {}).enabled,
        isTrue,
      );
      expect(
        FombokAnsi.resolve(
          isTerminal: true,
          environment: const {'NO_COLOR': '1'},
        ).enabled,
        isFalse,
      );
      expect(
        FombokAnsi.resolve(
          isTerminal: true,
          environment: const {'NO_COLOR': ''},
        ).enabled,
        isTrue,
      );
    });
  });

  group('FombokWatchFormatter', () {
    late StringBuffer out;
    late StringBuffer err;

    setUp(() {
      out = StringBuffer();
      err = StringBuffer();
    });

    FombokWatchFormatter formatter({
      required FombokWatchSnapshot snapshot,
      bool colors = true,
    }) => FombokWatchFormatter(
      out: out,
      err: err,
      colors: FombokAnsi(enabled: colors),
      snapshot: snapshot,
    );

    test('passes the first build through, then prints yellow generating and '
        'green generated files', () {
      final snapshots = <Map<String, String>>[
        const {'lib/fombok_generated/models/a.generated.dart': '1:10'},
        const {
          'lib/fombok_generated/models/a.generated.dart': '2:11',
          'lib/fombok_generated/models/b.generated.dart': '1:20',
        },
      ];
      final fmt = formatter(snapshot: () => snapshots.removeAt(0));

      fmt.addStdoutLine('  0s fombok:fombok_source on 3 inputs: 3 fixed');
      fmt.addStdoutLine('Built with build_runner/aot in 1s; wrote 2 outputs.');
      expect(out.toString(), contains('fombok:fombok_source'));
      expect(out.toString(), contains('Built with build_runner'));
      expect(out.toString(), isNot(contains('\x1b[')));

      out.clear();
      fmt.addStdoutLine('');
      fmt.addStdoutLine('Starting build #2.');
      fmt.addStdoutLine('  0s fombok:fombok_source on 3 inputs; lib/a.dart');
      fmt.addStdoutLine('  0s fombok:fombok_source on 3 inputs: 2 output');
      fmt.addStdoutLine('Built with build_runner/aot in 0s; wrote 4 outputs.');

      final text = out.toString();
      expect(text, contains('\x1b[33mGenerating...\x1b[0m'));
      expect(text, contains('\x1b[32mGenerated 2 files:\x1b[0m'));
      expect(
        text,
        contains(
          '\x1b[32m  lib/fombok_generated/models/a.generated.dart\x1b[0m',
        ),
      );
      expect(
        text,
        contains(
          '\x1b[32m  lib/fombok_generated/models/b.generated.dart\x1b[0m',
        ),
      );
      expect(text, isNot(contains('fombok:fombok_source')));
      expect(text, isNot(contains('Starting build')));
      expect(text, isNot(contains('Built with build_runner')));
      expect(err.toString(), isEmpty);
    });

    test('prints one red line with file and line on a syntax error and keeps '
        'formatting the next build', () {
      final snapshots = <Map<String, String>>[
        const {},
        const {},
        const {'lib/fombok_generated/models/user.generated.dart': '10:200'},
      ];
      final fmt = formatter(snapshot: () => snapshots.removeAt(0));

      fmt.addStdoutLine('Built with build_runner/aot in 0s; wrote 1 outputs.');
      out.clear();

      fmt.addStdoutLine('Starting build #2.');
      fmt.addStdoutLine('E fombok:fombok_source on lib/models/user.dart:');
      fmt.addStdoutLine('  14:3: Expected an identifier.');
      fmt.addStdoutLine('  14:3: A function body must be provided.');
      fmt.addStdoutLine('  And 1 more.');
      fmt.addStdoutLine(
        'Failed to build with build_runner/aot in 0s; wrote 0 outputs.',
      );

      expect(out.toString(), contains('\x1b[33mGenerating...\x1b[0m'));
      expect(
        err.toString().trim(),
        '\x1b[31mError in lib/models/user.dart:14: Expected an identifier.\x1b[0m',
      );
      expect(err.toString(), isNot(contains('And 1 more')));
      expect(err.toString(), isNot(contains('Failed to build')));
      expect(err.toString(), isNot(contains('A function body')));

      out.clear();
      err.clear();
      fmt.addStdoutLine('Starting build #3.');
      fmt.addStdoutLine('  0s fombok:fombok_source on 3 inputs: 1 output');
      fmt.addStdoutLine('Built with build_runner/aot in 0s; wrote 1 outputs.');
      expect(out.toString(), contains('Generating...'));
      expect(out.toString(), contains('Generated 1 file:'));
      expect(
        out.toString(),
        contains('lib/fombok_generated/models/user.generated.dart'),
      );
      expect(err.toString(), isEmpty);
    });

    test('prints plain text when colors are disabled', () {
      final snapshots = <Map<String, String>>[
        const {},
        const {'lib/fombok_generated/a.generated.dart': '1:1'},
      ];
      final fmt = formatter(
        colors: false,
        snapshot: () => snapshots.removeAt(0),
      );
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 0 outputs.');
      out.clear();
      fmt.addStdoutLine('Starting build #2.');
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 1 outputs.');

      expect(out.toString(), contains('Generating...'));
      expect(out.toString(), contains('Generated 1 file:'));
      expect(out.toString(), isNot(contains('\x1b[')));
    });

    test('reports a build with no changed files in green', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 0 outputs.');
      out.clear();
      fmt.addStdoutLine('Starting build #2.');
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 0 outputs.');
      expect(out.toString(), contains('\x1b[32mNo files changed.\x1b[0m'));
    });

    test('prefers the error location that exists in the project', () {
      final fmt = FombokWatchFormatter(
        out: out,
        err: err,
        colors: const FombokAnsi(enabled: true),
        snapshot: () => const {},
        isErrorLocation: (path, line) =>
            path == 'lib/models/user.dart' && line == 14,
      );
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 0 outputs.');
      out.clear();
      fmt.addStdoutLine('Starting build #2.');
      fmt.addStdoutLine('E fombok:fombok_source on lib/models/client.dart:');
      fmt.addStdoutLine('  14:1: Expected an identifier.');
      fmt.addStdoutLine('E fombok:fombok_source on lib/models/user.dart:');
      fmt.addStdoutLine('  14:1: Expected an identifier.');
      fmt.addStdoutLine('Failed to build with build_runner in 0s; wrote 0.');
      expect(
        err.toString().trim(),
        '\x1b[31mError in lib/models/user.dart:14: Expected an identifier.\x1b[0m',
      );
    });

    test('recognizes a direct dart file:line compiler error', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.addStdoutLine('Built with build_runner in 0s; wrote 0 outputs.');
      out.clear();
      fmt.addStdoutLine('Starting build #2.');
      fmt.addStderrLine(
        'lib/models/user.dart:14:3: Error: Expected an identifier.',
      );
      fmt.addStdoutLine('Failed to build with build_runner in 0s; wrote 0.');
      expect(
        err.toString().trim(),
        '\x1b[31mError in lib/models/user.dart:14: Expected an identifier.\x1b[0m',
      );
    });

    test(
      'snapshot lists created and changed files with relative paths',
      () async {
        final root = Directory.systemTemp.createTempSync('fombok_watch_snap');
        addTearDown(() => root.deleteSync(recursive: true));
        final first = fombokSnapshotGeneratedFiles(
          projectRoot: root.path,
          generatedFolder: 'lib/fombok_generated',
        );
        expect(first, isEmpty);

        final folder = Directory(
          p.join(root.path, 'lib', 'fombok_generated', 'models'),
        )..createSync(recursive: true);
        final file = File(p.join(folder.path, 'user.generated.dart'))
          ..writeAsStringSync('a');
        final second = fombokSnapshotGeneratedFiles(
          projectRoot: root.path,
          generatedFolder: 'lib/fombok_generated',
        );
        expect(second.keys, [
          'lib/fombok_generated/models/user.generated.dart',
        ]);
        file.writeAsStringSync('longer content');
        final third = fombokSnapshotGeneratedFiles(
          projectRoot: root.path,
          generatedFolder: 'lib/fombok_generated',
        );
        expect(
          third['lib/fombok_generated/models/user.generated.dart'],
          isNot(second['lib/fombok_generated/models/user.generated.dart']),
        );
      },
    );
  });
}
