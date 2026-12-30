import 'dart:io';

/// Small ANSI colour wrapper for the terminal output of the watcher.
///
/// Colours are applied only when [enabled] is true. The caller resolves that
/// from a real terminal (TTY with ANSI support) and the `NO_COLOR`
/// environment variable, so redirected output stays plain text.
class FombokAnsi {
  /// Creates a colour wrapper with the given [enabled] state.
  const FombokAnsi({required this.enabled});

  /// Resolves the colour state from the terminal and the environment.
  ///
  /// Colours are on only when [isTerminal] is true and `NO_COLOR` is absent
  /// or empty.
  factory FombokAnsi.resolve({
    required bool isTerminal,
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final noColor = env['NO_COLOR'];
    final disabled = noColor != null && noColor.isNotEmpty;
    return FombokAnsi(enabled: isTerminal && !disabled);
  }

  /// Whether the ANSI sequences are emitted.
  final bool enabled;

  static const String _reset = '\x1b[0m';
  static const String _yellow = '\x1b[33m';
  static const String _green = '\x1b[32m';
  static const String _red = '\x1b[31m';

  /// Wraps [text] in yellow (generation in progress).
  String yellow(String text) => _wrap(_yellow, text);

  /// Wraps [text] in green (generation succeeded).
  String green(String text) => _wrap(_green, text);

  /// Wraps [text] in red (validation or syntax error).
  String red(String text) => _wrap(_red, text);

  String _wrap(String code, String text) =>
      enabled ? '$code$text$_reset' : text;
}
