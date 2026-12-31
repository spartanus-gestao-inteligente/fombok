import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/cli/ansi_colors.dart';
import 'package:fombok/src/cli/watch_formatter.dart';
import 'package:fombok/src/config/fombok_build_diary.dart';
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

    test('prints yellow generating and green generated files from the '
        'snapshot', () {
      final snapshots = <Map<String, String>>[
        const {'lib/fombok_generated/models/a.generated.dart': '1:10'},
        const {
          'lib/fombok_generated/models/a.generated.dart': '2:11',
          'lib/fombok_generated/models/b.generated.dart': '1:20',
        },
      ];
      final fmt = formatter(snapshot: () => snapshots.removeAt(0));

      fmt.beginBuild();
      fmt.finishBuild(exitCode: 0);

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
      expect(err.toString(), isEmpty);
    });

    test('reports a build with no changed files in green', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.beginBuild();
      fmt.finishBuild(exitCode: 0);
      expect(out.toString(), contains('\x1b[32mNo files changed.\x1b[0m'));
      expect(err.toString(), isEmpty);
    });

    test('prints one red line from the diary with file and line', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.beginBuild();
      fmt.finishBuild(
        exitCode: 1,
        diary: FombokBuildDiary.failure(const <FombokBuildDiaryError>[
          FombokBuildDiaryError(
            file: 'lib/models/user.dart',
            line: 14,
            column: 3,
            message: 'Expected an identifier.',
          ),
          FombokBuildDiaryError(
            file: 'lib/models/user.dart',
            line: 14,
            column: 3,
            message: 'A function body must be provided.',
          ),
        ]),
      );
      expect(out.toString(), contains('\x1b[33mGenerating...\x1b[0m'));
      expect(
        err.toString().trim(),
        '\x1b[31mError in lib/models/user.dart:14: Expected an identifier.\x1b[0m',
      );
    });

    test('prints an error without location and a generic failure without '
        'diary entries', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.beginBuild();
      fmt.finishBuild(
        exitCode: 1,
        diary: FombokBuildDiary.failure(const <FombokBuildDiaryError>[
          FombokBuildDiaryError(message: 'Failed to read fombok.yaml.'),
        ]),
      );
      expect(
        err.toString().trim(),
        '\x1b[31mError: Failed to read fombok.yaml.\x1b[0m',
      );

      err.clear();
      final fmt2 = formatter(snapshot: () => const {});
      fmt2.beginBuild();
      fmt2.finishBuild(exitCode: 2);
      expect(err.toString().trim(), '\x1b[31mBuild failed.\x1b[0m');

      err.clear();
      final fmt3 = formatter(snapshot: () => const {});
      fmt3.beginBuild();
      fmt3.finishBuild(
        exitCode: 2,
        diary: FombokBuildDiary.failure(const <FombokBuildDiaryError>[]),
      );
      expect(err.toString().trim(), '\x1b[31mBuild failed.\x1b[0m');
    });

    test('prefers the first diary error that names a file', () {
      final fmt = formatter(snapshot: () => const {});
      fmt.beginBuild();
      fmt.finishBuild(
        exitCode: 1,
        diary: FombokBuildDiary.failure(const <FombokBuildDiaryError>[
          FombokBuildDiaryError(message: 'Generic failure.'),
          FombokBuildDiaryError(
            file: 'lib/models/user.dart',
            line: 7,
            message: 'Expected to find }.',
          ),
        ]),
      );
      expect(
        err.toString().trim(),
        '\x1b[31mError in lib/models/user.dart:7: Expected to find }.\x1b[0m',
      );
    });

    test('prints plain text when colors are disabled', () {
      final snapshots = <Map<String, String>>[
        const {},
        const {'lib/fombok_generated/a.generated.dart': '1:1'},
        const {},
      ];
      final fmt = formatter(
        colors: false,
        snapshot: () => snapshots.removeAt(0),
      );
      fmt.beginBuild();
      fmt.finishBuild(exitCode: 0);

      expect(out.toString(), contains('Generating...'));
      expect(out.toString(), contains('Generated 1 file:'));
      expect(out.toString(), isNot(contains('\x1b[')));

      err.clear();
      fmt.beginBuild();
      fmt.finishBuild(
        exitCode: 1,
        diary: FombokBuildDiary.failure(const <FombokBuildDiaryError>[
          FombokBuildDiaryError(
            file: 'lib/a.dart',
            line: 1,
            message: 'Broken.',
          ),
        ]),
      );
      expect(err.toString(), contains('Error in lib/a.dart:1: Broken.'));
      expect(err.toString(), isNot(contains('\x1b[')));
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
