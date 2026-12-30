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
///
/// ```dart
/// @FombokModel()
/// class UserRequest {
///   @NotNull(message: 'Informe o nome')
///   @Size(min: 2, max: 80, message: 'Nome muito curto ou longo')
///   final String name;
///
///   @Pattern(r'^[A-Z]{2}\d{4}$', message: 'Codigo invalido')
///   final String code;
/// }
/// ```
library;

/// The value must not be null or blank.
///
/// A null value, an empty string or a string with only whitespace violates
/// the rule and reports the `notNull` code. On a non-optional field the
/// descriptor also reports `required` when the annotation is absent.
class NotNull {
  /// Creates the not-null constraint.
  ///
  /// [message] is the local message shown on violation and [messageBack]
  /// hands the message to the back end instead (decision 0068). The two
  /// cannot be combined.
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
/// number of elements. A null value is accepted by `Size`, as Bean Validation
/// does; the missing value is the job of [NotNull].
class Size {
  /// Creates the size constraint with [min] and optional [max].
  ///
  /// A null [max] means no upper bound. [message] is the local message shown
  /// on violation and [messageBack] hands the message to the back end instead
  /// (decision 0068). The two cannot be combined.
  const Size({this.min = 0, this.max, this.message, this.messageBack = false});

  /// Smallest accepted length. Zero means no lower bound.
  final int min;

  /// Largest accepted length. Null means no upper bound.
  final int? max;

  /// Optional custom message key. Null lets the consumer choose the wording.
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
  /// Creates the pattern constraint for [regexp].
  ///
  /// [regexp] is the Dart regular expression the whole text must match.
  /// [message] is the local message shown on violation and [messageBack]
  /// hands the message to the back end instead (decision 0068). The two
  /// cannot be combined.
  const Pattern(this.regexp, {this.message, this.messageBack = false});

  /// Regular expression the text must match.
  ///
  /// The generator refuses a nested quantifier and the runtime skips a text
  /// longer than 256 characters (decision 0069).
  final String regexp;

  /// Optional custom message key. Null lets the consumer choose the wording.
  final String? message;

  /// When true the violation shows the back-end message instead of [message]
  /// (decision 0068). Cannot be combined with [message].
  final bool messageBack;
}
