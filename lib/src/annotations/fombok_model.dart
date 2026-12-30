/// Class annotation of decision 0066.
///
/// Marks a class as a model managed by Fombok. Inside a `@FombokModel` class
/// the field annotations keep their short names (`@NotNull`, `@Size`,
/// `@Pattern`, `@Email`, `@Phone`, `@Cpf` and the other type bindings), so the
/// model reads like the Bean Validation annotations a Java developer already
/// writes. Like every Fombok annotation, it only declares the kind: it never
/// authorises generation, which stays with `fombok.yaml` and the automatic
/// discovery of decision 0060.
library;

/// Declares a class as a model managed by Fombok (decision 0066).
///
/// The short field annotations (`@NotNull`, `@Email`, `@Cpf` and the others)
/// are only accepted inside a class carrying this annotation; a class with an
/// annotated field and no `@FombokModel` stops the generation with a readable
/// message. The annotation has no parameters.
class FombokModel {
  const FombokModel();
}
