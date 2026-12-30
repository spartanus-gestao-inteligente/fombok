import 'dart:io';

/// The reproducible verbosity comparison of decision 0048.
///
/// Counts physical, non-blank and code (non comment) lines of the two
/// committed example files and prints the line counts side by side:
///
///     dart run tool/verbosity.dart
void main() {
  const manual = 'example/verbosity/manual/user.dart';
  const fombok = 'example/verbosity/fombok/user.dart';
  final left = _count(manual);
  final right = _count(fombok);
  stdout.writeln('Verbosity comparison (decision 0048)');
  stdout.writeln('');
  stdout.writeln(
    '${manual.padRight(40)} total ${left.total.toString().padLeft(4)}  '
    'code ${left.code.toString().padLeft(4)}  '
    'comment ${left.comment.toString().padLeft(3)}  '
    'blank ${left.blank.toString().padLeft(3)}',
  );
  stdout.writeln(
    '${fombok.padRight(40)} total ${right.total.toString().padLeft(4)}  '
    'code ${right.code.toString().padLeft(4)}  '
    'comment ${right.comment.toString().padLeft(3)}  '
    'blank ${right.blank.toString().padLeft(3)}',
  );
  stdout.writeln('');
  final saved = left.code - right.code;
  final percent = left.code == 0 ? 0 : (saved * 100 / left.code).round();
  stdout.writeln(
    'Code lines: $saved fewer with Fombok (${percent}% reduction).',
  );
}

class _Counts {
  _Counts(this.total, this.code, this.comment, this.blank);
  final int total;
  final int code;
  final int comment;
  final int blank;
}

_Counts _count(String path) {
  final lines = File(path).readAsLinesSync();
  var code = 0;
  var comment = 0;
  var blank = 0;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      blank++;
    } else if (trimmed.startsWith('//') || trimmed.startsWith('///')) {
      comment++;
    } else {
      code++;
    }
  }
  return _Counts(lines.length, code, comment, blank);
}
