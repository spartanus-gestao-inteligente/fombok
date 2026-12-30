/// Enum declaration annotation of decision 0065.
///
/// It marks an enum as managed by Fombok so the enum can be generated without
/// the `fombokUnknown` member of decision 0041: an unknown back end value then
/// decodes to null instead of a sentinel member. Like the binding annotations
/// of decision 0035, the annotation only declares the kind; it never
/// authorises generation, which stays with `fombok.yaml` and the automatic
/// discovery of decision 0060.
///
/// ```dart
/// @FombokEnum()
/// enum OrderStatus { pendingPayment, paid, cancelled }
/// ```
library;

/// Declares an enum as managed by Fombok (decision 0065).
///
/// When the enum declares the `fombokUnknown` member, the generated codec
/// keeps the fallback of decision 0041. When the member is absent, the codec
/// is generated in the open mode: a value no member matches decodes to null
/// (so the consuming field must be nullable) and the generated `when` keeps a
/// `fombokUnknown(String? raw)` arm that receives the preserved raw string.
class FombokEnum {
  /// Creates the enum marker annotation.
  ///
  /// The annotation carries no parameter; write `@FombokEnum()` on an enum
  /// that is decoded from wire values without the `fombokUnknown` member.
  const FombokEnum();
}
