import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fombok/src/config/fombok_build_diary.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fombok_diary_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('writes and reads .dart_tool/fombok/build-diary.json', () {
    final diary = FombokBuildDiary.failure(const <FombokBuildDiaryError>[
      FombokBuildDiaryError(
        file: 'lib/models/user.dart',
        line: 14,
        column: 2,
        message: "Expected to find ';'.",
      ),
      FombokBuildDiaryError(message: 'Fombok generation failed.'),
    ]);
    diary.write(root);

    final file = File(
      p.join(root.path, '.dart_tool', 'fombok', 'build-diary.json'),
    );
    expect(file.existsSync(), isTrue);
    final decoded =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(decoded['version'], fombokDiaryVersion);
    expect(decoded['ok'], isFalse);
    final rawErrors = (decoded['errors'] as List).cast<Map<String, dynamic>>();
    expect(rawErrors.first['file'], 'lib/models/user.dart');
    expect(rawErrors.first['line'], 14);
    expect(rawErrors.first['column'], 2);
    expect(rawErrors.first['message'], "Expected to find ';'.");
    expect(rawErrors.last, {'message': 'Fombok generation failed.'});

    final read = FombokBuildDiary.read(root);
    expect(read, isNotNull);
    expect(read!.version, fombokDiaryVersion);
    expect(read.ok, isFalse);
    expect(read.errors, hasLength(2));
    expect(read.errors.first.file, 'lib/models/user.dart');
    expect(read.errors.first.line, 14);
    expect(read.errors.first.column, 2);
    expect(read.errors.last.file, isNull);
  });

  test('missing, malformed or wrong version returns null', () {
    expect(FombokBuildDiary.read(root), isNull);

    final file = FombokBuildDiary.fileIn(root);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{not json');
    expect(FombokBuildDiary.read(root), isNull);

    file.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': fombokDiaryVersion + 1,
        'ok': false,
        'errors': <Object>[],
      }),
    );
    expect(FombokBuildDiary.read(root), isNull);

    file.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': fombokDiaryVersion,
        'ok': 'no',
        'errors': <Object>[],
      }),
    );
    expect(FombokBuildDiary.read(root), isNull);

    file.writeAsStringSync(
      jsonEncode(<String, Object>{
        'version': fombokDiaryVersion,
        'ok': false,
        'errors': <Object>[
          <String, Object>{'file': 'lib/a.dart', 'line': '14', 'message': 'x'},
        ],
      }),
    );
    expect(FombokBuildDiary.read(root), isNull);
  });

  test('clear deletes the diary and tolerates an absent file', () {
    final diary = FombokBuildDiary.failure(const <FombokBuildDiaryError>[
      FombokBuildDiaryError(message: 'Broken.'),
    ])..write(root);
    expect(FombokBuildDiary.fileIn(root).existsSync(), isTrue);
    FombokBuildDiary.clear(root);
    expect(FombokBuildDiary.fileIn(root).existsSync(), isFalse);
    expect(diary.errors, hasLength(1));

    FombokBuildDiary.clear(root);
    expect(FombokBuildDiary.fileIn(root).existsSync(), isFalse);
  });

  test('an identical write keeps the file untouched', () {
    final diary = FombokBuildDiary.failure(const <FombokBuildDiaryError>[
      FombokBuildDiaryError(message: 'Broken.'),
    ]);
    diary.write(root);
    final file = FombokBuildDiary.fileIn(root);
    final before = file.lastModifiedSync();
    diary.write(root);
    expect(file.lastModifiedSync(), before);
  });
}
