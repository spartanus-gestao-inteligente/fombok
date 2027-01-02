/// Class annotation for translated back-end messages (decision 0094).
///
/// Place `@Translations()` on a `@FombokModel` class together with
/// `@FombokModel()` when the back-end validation messages of that class must
/// be shown through the global translation map generated from
/// `fombok_translations.yaml`. Without the annotation, a field with
/// `@MessageBack` or `messageBack: true` shows the back-end message exactly as
/// it arrived.
///
/// ```dart
/// @FombokModel()
/// @Translations()
/// class UserRequest {
///   @MessageBack()
///   @Email()
///   final String email;
/// }
/// ```
library;

/// Enables the translation of the back-end messages of this model class
/// (decision 0094).
///
/// The generated descriptor of every annotated field of the class carries
/// the translation flag, so `FombokTextField` resolves the stored message of
/// `FombokServerErrors` through `FombokTranslations` using the active Flutter
/// locale, with no extra widget parameter. A message missing from the map
/// falls back to the original English message. When `generate.translations`
/// is false in `fombok.yaml` no map is generated and the original message is
/// shown, so the annotation never breaks the build by itself.
class Translations {
  /// Creates the translation marker annotation.
  ///
  /// The annotation carries no parameter.
  const Translations();
}
