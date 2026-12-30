/// Constraint annotations on the model (decisions 0033 and 0066).
///
/// The names and parameters follow Bean Validation so a Java developer
/// recognises them without a manual. They live inside a class marked
/// `@FombokModel` and keep their short Bean Validation names (decision 0066).
/// An annotation here only declares a constraint: it never authorises
/// generation, which stays with fombok.yaml (decision 0018). The rules are
/// mirrored between client and server, never transmitted; the back end and
/// the database stay the source of truth.
///
/// Email validation is not a constraint annotation: it lives in the short
/// type binding `@Email` of decision 0035, which brings the format rule and
/// the validator together.
library;

/// The value must not be null or blank.
class NotNull {
  const NotNull({this.message, this.messageBack = false});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the violation shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;
}

/// The length must be within the bounds.
///
/// For a text field the length is the number of characters; for a list, the
/// number of elements.
class Size {
  const Size({this.min = 0, this.max, this.message, this.messageBack = false});

  final int min;

  /// Null means no upper bound.
  final int? max;
  final String? message;

  /// When true the violation shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;
}

/// The text must match [regexp].
///
/// The check runs synchronously on the UI isolate. The text is limited to
/// 256 characters and a nested quantifier pattern is refused by the generator
/// (decision 0069).
class Pattern {
  const Pattern(this.regexp, {this.message, this.messageBack = false});

  final String regexp;
  final String? message;

  /// When true the violation shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;
}
