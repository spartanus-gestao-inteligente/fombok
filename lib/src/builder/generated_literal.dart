/// Helpers that keep generated source text safe (decision 0069).
///
/// A source path reaches a generated comment and a generated import literal.
/// Control characters are replaced before the comment, and every generated
/// string literal (import URI, export path and list entry) goes through
/// [dartStringLiteral], which JSON encodes the text and escapes the Dart
/// interpolation marker so a hostile path cannot inject code.
library;

import 'dart:convert';

/// Replaces control characters with a space, for comment text.
String sanitizeGeneratedComment(String value) =>
    value.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');

/// Dart string literal for [value] using JSON encoding.
///
/// JSON handles the backslash, the double quote and every control character;
/// the Dart interpolation marker `$` is escaped on top so the emitted literal
/// never interpolates the generated file.
String dartStringLiteral(String value) =>
    jsonEncode(value).replaceAll(r'$', r'\$');
