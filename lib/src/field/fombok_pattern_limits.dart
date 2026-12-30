/// Limits of the `@Pattern` constraint (Bean Validation family, decisions
/// 0033 and 0069).
///
/// The pattern is compiled once and its size is bounded at generation time;
/// the text checked against it is bounded to a short value, and a pattern
/// with a nested quantifier (a repeated group that is repeated again) is
/// rejected. The check is synchronous on the UI isolate, so the short text
/// and the rejection keep a hostile payload from freezing the frame.
library;

/// Longest regular expression accepted on a `@Pattern` annotation.
const int fombokMaxPatternLength = 512;

/// Longest text checked against a `@Pattern` constraint.
const int fombokMaxPatternTextLength = 256;

/// Whether [pattern] repeats a group that already repeats something, the
/// nested quantifier shape (for example `^(\w+)+$` or `(a*)*`) that causes
/// catastrophic backtracking (decision 0069).
///
/// The walk skips escapes, character classes and group prefixes (`?:`, `?=`,
/// `?!`, `?<=`, `?<!`, named groups). A group containing `+` or `*` that is
/// immediately followed by `+`, `*` or a `{m,n}` quantifier is reported. A
/// group followed only by `?` is not reported by itself.
bool fombokPatternHasNestedQuantifier(String pattern) {
  final stack = <bool>[];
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
      stack.add(false);
      i = next;
      continue;
    }
    if (char == ')') {
      final contained = stack.isEmpty ? false : stack.removeLast();
      i++;
      final after = _quantifierEnd(pattern, i);
      final repeats = after > i && (pattern[i] == '+' || pattern[i] == '*');
      final braces = after > i && pattern[i] == '{';
      if (repeats || braces) {
        if (contained) {
          return true;
        }
        if (stack.isNotEmpty) {
          stack[stack.length - 1] = true;
        }
        i = after;
      }
      continue;
    }
    if (char == '+' || char == '*') {
      if (stack.isNotEmpty) {
        stack[stack.length - 1] = true;
      }
      i++;
      if (i < pattern.length && pattern[i] == '?') {
        i++;
      }
      continue;
    }
    if (char == '?') {
      i++;
      continue;
    }
    if (char == '{') {
      final after = _quantifierEnd(pattern, i);
      if (after > i) {
        i = after;
        continue;
      }
    }
    i++;
  }
  return false;
}

/// End index after the quantifier starting at [start], or [start] when none.
int _quantifierEnd(String pattern, int start) {
  if (start >= pattern.length) {
    return start;
  }
  final char = pattern[start];
  if (char == '+' || char == '*' || char == '?') {
    return start + 1;
  }
  if (char != '{') {
    return start;
  }
  var cursor = start + 1;
  final digitsStart = cursor;
  while (cursor < pattern.length &&
      pattern.codeUnitAt(cursor) >= 0x30 &&
      pattern.codeUnitAt(cursor) <= 0x39) {
    cursor++;
  }
  if (cursor == digitsStart) {
    return start;
  }
  if (cursor < pattern.length && pattern[cursor] == ',') {
    cursor++;
    while (cursor < pattern.length &&
        pattern.codeUnitAt(cursor) >= 0x30 &&
        pattern.codeUnitAt(cursor) <= 0x39) {
      cursor++;
    }
  }
  if (cursor < pattern.length && pattern[cursor] == '}') {
    return cursor + 1;
  }
  return start;
}
