/// Limits of the `@Pattern` constraint (Bean Validation family, decisions
/// 0033, 0069 and 0081).
///
/// The pattern is compiled once and its size is bounded at generation time;
/// the text checked against it is bounded to a short value, and a pattern
/// that can backtrack exponentially is rejected. That covers a nested
/// quantifier (a repeated group that is repeated again), a quantified group
/// that contains alternation or an optional item, and an alternation inside a
/// repeated group (ambiguous prefixes such as `(a|aa)+`). The check is
/// synchronous on the UI isolate, so the short text and the rejection keep a
/// hostile payload from freezing the frame.
library;

/// Longest regular expression accepted on a `@Pattern` annotation.
const int fombokMaxPatternLength = 512;

/// Longest text checked against a `@Pattern` constraint.
const int fombokMaxPatternTextLength = 256;

/// Whether [pattern] can backtrack exponentially, the shape that freezes the
/// UI isolate (decisions 0069 and 0081).
///
/// Rejected shapes include:
///
/// - a group with an unbounded repetition inside that is itself repeated, for
///   example `^(\w+)+$`, `(a*)*` or `(a+){2,}`;
/// - a quantified group that contains alternation or an optional item, for
///   example `^(a|aa)+$`, `^(?:a|ab)*$`, `^(a|aa){2,}$`, `(a?)+` or
///   `(?:a?){2,}`;
/// - the same shapes nested inside another quantified group.
///
/// Fixed repetitions such as `\d{3}` and ordinary groups such as `(ab)+`,
/// `(?:ab)+` and `(\.\d{3})*` are accepted. The walk skips escapes, character
/// classes and group prefixes (`?:`, `?=`, `?!`, `?<=`, `?<!`, named groups).
bool fombokPatternHasNestedQuantifier(String pattern) {
  final stack = <_PatternFrame>[_PatternFrame()];
  var i = 0;
  while (i < pattern.length) {
    final char = pattern[i];
    if (char == r'\') {
      i += 2;
      continue;
    }
    if (char == '[') {
      i++;
      while (i < pattern.length) {
        if (pattern[i] == r'\') {
          i += 2;
          continue;
        }
        if (pattern[i] == ']') {
          i++;
          break;
        }
        i++;
      }
      continue;
    }
    if (char == '(') {
      var next = i + 1;
      if (next < pattern.length && pattern[next] == '?') {
        next++;
        if (next < pattern.length &&
            (pattern[next] == ':' ||
                pattern[next] == '=' ||
                pattern[next] == '!' ||
                pattern[next] == '>')) {
          next++;
        } else if (next < pattern.length && pattern[next] == '<') {
          if (next + 1 < pattern.length &&
              (pattern[next + 1] == '=' || pattern[next + 1] == '!')) {
            next += 2;
          } else {
            final close = pattern.indexOf('>', next);
            next = close < 0 ? next : close + 1;
          }
        }
      }
      stack.add(_PatternFrame());
      i = next;
      continue;
    }
    if (char == '|') {
      stack.last.hasAlternation = true;
      i++;
      continue;
    }
    if (char == ')') {
      final frame = stack.length > 1 ? stack.removeLast() : _PatternFrame();
      i++;
      final quantifier = _quantifierAt(pattern, i);
      if (quantifier != null) {
        if (frame.hasAlternation || frame.hasOptional) {
          return true;
        }
        if (quantifier.isRepeat && frame.hasRepeat) {
          return true;
        }
        i = _skipLazySuffix(pattern, quantifier.end);
      }
      final parent = stack.last;
      parent.hasRepeat =
          parent.hasRepeat ||
          frame.hasRepeat ||
          (quantifier != null && quantifier.isRepeat);
      parent.hasAlternation = parent.hasAlternation || frame.hasAlternation;
      parent.hasOptional =
          parent.hasOptional ||
          frame.hasOptional ||
          (quantifier != null && quantifier.isOptional);
      continue;
    }
    if (char == '?') {
      stack.last.hasOptional = true;
      i = _skipLazySuffix(pattern, i + 1);
      continue;
    }
    if (char == '+' || char == '*') {
      stack.last.hasRepeat = true;
      i = _skipLazySuffix(pattern, i + 1);
      continue;
    }
    if (char == '{') {
      final quantifier = _quantifierAt(pattern, i);
      if (quantifier != null) {
        if (quantifier.isRepeat) {
          stack.last.hasRepeat = true;
        }
        if (quantifier.isOptional) {
          stack.last.hasOptional = true;
        }
        i = _skipLazySuffix(pattern, quantifier.end);
        continue;
      }
    }
    i++;
  }
  return false;
}

class _PatternFrame {
  bool hasRepeat = false;
  bool hasAlternation = false;
  bool hasOptional = false;
}

class _PatternQuantifier {
  const _PatternQuantifier({
    required this.end,
    required this.isRepeat,
    required this.isOptional,
  });

  final int end;
  final bool isRepeat;
  final bool isOptional;
}

int _skipLazySuffix(String pattern, int index) {
  if (index < pattern.length && pattern[index] == '?') {
    return index + 1;
  }
  return index;
}

_PatternQuantifier? _quantifierAt(String pattern, int start) {
  if (start >= pattern.length) {
    return null;
  }
  final char = pattern[start];
  if (char == '+') {
    return _PatternQuantifier(
      end: start + 1,
      isRepeat: true,
      isOptional: false,
    );
  }
  if (char == '*') {
    return _PatternQuantifier(
      end: start + 1,
      isRepeat: true,
      isOptional: false,
    );
  }
  if (char == '?') {
    return _PatternQuantifier(
      end: start + 1,
      isRepeat: false,
      isOptional: true,
    );
  }
  if (char != '{') {
    return null;
  }
  var cursor = start + 1;
  final digitsStart = cursor;
  while (cursor < pattern.length &&
      pattern.codeUnitAt(cursor) >= 0x30 &&
      pattern.codeUnitAt(cursor) <= 0x39) {
    cursor++;
  }
  if (cursor == digitsStart) {
    return null;
  }
  final min = int.tryParse(pattern.substring(digitsStart, cursor));
  int? max;
  var hasComma = false;
  if (cursor < pattern.length && pattern[cursor] == ',') {
    hasComma = true;
    cursor++;
    final maxStart = cursor;
    while (cursor < pattern.length &&
        pattern.codeUnitAt(cursor) >= 0x30 &&
        pattern.codeUnitAt(cursor) <= 0x39) {
      cursor++;
    }
    if (cursor > maxStart) {
      max = int.tryParse(pattern.substring(maxStart, cursor));
    }
  }
  if (cursor >= pattern.length || pattern[cursor] != '}') {
    return null;
  }
  final end = cursor + 1;
  final repeat = hasComma && (max == null || max != min);
  final optional = (min != null && min == 0) || max == 0;
  return _PatternQuantifier(end: end, isRepeat: repeat, isOptional: optional);
}
