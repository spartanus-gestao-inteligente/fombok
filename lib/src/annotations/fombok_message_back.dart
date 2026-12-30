/// Field annotation of decision 0068.
///
/// Marks a field whose back-end validation messages, including messages from
/// validations Fombok does not know, are shown below the input. It can be
/// used alone or together with a type annotation on the same field. Without
/// it, and without `messageBack: true` on a field annotation, a back-end
/// message is not shown by `FombokTextField`.
///
/// ```dart
/// @FombokModel()
/// class UserRequest {
///   @NotNull(message: 'Informe o e-mail')
///   @Email(messageBack: true)
///   final String email;
///
///   @Date(pattern: 'dd/MM/yyyy')
///   @MessageBack()
///   final FombokLocalDate birthDate;
/// }
/// ```
library;

/// Captures every back-end validation message of this attribute (decision
/// 0068).
///
/// Use it alone or on the same field as a type annotation. It keeps the local
/// message of the annotation and lets the back-end message take over when it
/// arrives through `FombokServerErrors`. Unlike `messageBack: true`, it also
/// accepts messages from back-end rules Fombok does not know.
class MessageBack {
  /// Creates the field marker annotation.
  ///
  /// The annotation carries no parameter.
  const MessageBack();
}
