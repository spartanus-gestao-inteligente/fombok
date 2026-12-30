/// Support of the golden files of the value objects by locale (decisions 0030
/// and 0032).
///
/// A golden here is committed text: one row per input, with the result the
/// public API gives for it, or `THROWS <Exception>` when the call throws.
/// Text goldens are deterministic on every platform, need no font and no
/// device pixel ratio, and a reviewer can read the rule each row proves.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Where the golden files of the value objects live.
const String localeGoldenFolder = 'test/golden/locale';

/// Builds one line of a golden row: the input, what it should be, and what
/// the API returned, separated so the file stays a readable table.
String goldenRow(String input, String expected, String actual) {
  return '${_pad(input)} | ${_pad(expected)} | $actual';
}

String _pad(String value) => value.padRight(22);

/// Builds a whole golden file from a title, a header and its rows, ending
/// with one newline so editors and git agree on the content.
String goldenFile({
  required String title,
  required List<String> columns,
  required List<String> rows,
}) {
  final buffer = StringBuffer()
    ..writeln('# $title')
    ..writeln('# ${columns.join(' | ')}')
    ..writeln();
  for (final row in rows) {
    buffer.writeln(row);
  }
  return buffer.toString();
}

/// Runs [body] and returns its text, or `THROWS <type>: <message>` when it
/// throws, so a throw is part of the golden and never an unhandled error.
String outcome(String Function() body) {
  try {
    return body();
  } on Object catch (error) {
    final firstLine = error.toString().split('\n').first;
    return 'THROWS $firstLine';
  }
}

/// Reads the committed golden [name] (without extension).
///
/// A missing golden is an explicit failure that says how to create it, never
/// a silent write, because a golden that creates itself proves nothing.
String readGolden(String name) {
  final file = File('$localeGoldenFolder/$name.golden.txt');
  if (!file.existsSync()) {
    fail(
      'The golden file ${file.path} is missing. Create it with '
      'fewer surprises by running: '
      'flutter test --update-goldens --tags=locale-golden',
    );
  }
  return file.readAsStringSync();
}

/// Compares [actual] with the committed golden [name].
///
/// With `--update-goldens` the golden is written, which is the only way the
/// committed text changes, so a rule change is always a reviewed diff.
void expectMatchesGolden(String name, String actual) {
  final file = File('$localeGoldenFolder/$name.golden.txt');
  if (autoUpdateGoldenFiles) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(actual);
  }
  expect(actual, readGolden(name), reason: 'golden $name changed');
}

/// The same, for a golden that lives under `test/golden/locale` and is built
/// as a list of rows, one per line, without a title.
String rowsAsText(List<String> rows) => '${rows.join('\n')}\n';
