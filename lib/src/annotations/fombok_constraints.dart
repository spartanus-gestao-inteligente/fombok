/// Constraint annotations on the model (decision 0033).
///
/// The names and parameters mirror Bean Validation so a Java developer
/// recognises them without a manual. An annotation here only declares a
/// constraint: it never authorises generation, which stays with fombok.yaml
/// (decision 0018). The rules are mirrored between client and server, never
/// transmitted; the back end and the database stay the source of truth.
library;

/// Mirrors Bean Validation `@NotNull`: the value must not be null.
class NotNull {
  const NotNull({this.message});

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;
}

/// Mirrors Bean Validation `@Size`: the length must be within the bounds.
///
/// For a text field the length is the number of characters; for a list, the
/// number of elements.
class Size {
  const Size({this.min = 0, this.max, this.message});

  final int min;

  /// Null means no upper bound.
  final int? max;
  final String? message;
}

/// Mirrors Bean Validation `@Email`: the format of the address is valid.
///
/// Format only, per decision 0032: no existence check and no DNS lookup.
class Email {
  const Email({this.message});

  final String? message;
}

/// Mirrors Bean Validation `@Pattern`: the text must match [regexp].
class Pattern {
  const Pattern(this.regexp, {this.message});

  final String regexp;
  final String? message;
}
