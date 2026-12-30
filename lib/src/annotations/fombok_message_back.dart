/// Field annotation of decision 0068.
///
/// Marks a field whose back-end validation messages, including messages from
/// validations Fombok does not know, are shown below the input. It can be
/// used alone or together with a type annotation on the same field. Without
/// it, and without `messageBack: true` on a field annotation, a back-end
/// message is not shown by `FombokTextField`.
library;

/// Captures every back-end validation message of this attribute (decision
/// 0068).
class MessageBack {
  const MessageBack();
}
