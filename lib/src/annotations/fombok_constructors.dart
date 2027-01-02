/// Constructor annotations of Fombok models, in the Lombok style.
///
/// One annotation per constructor kind goes on the class declaration:
///
/// - `@WithoutConstructor()` generates an unnamed constructor with no
///   parameters that initializes the fields with their default values or with
///   null.
/// - `@CompulsoryConstructor()` generates an unnamed constructor with named
///   parameters only for the fields that have no default value and cannot be
///   null.
/// - `@FullConstructor()` generates an unnamed constructor with a named
///   parameter for every public instance field.
///
/// Dart has no constructor augmentation, so the constructor has to live
/// inside the class body. The Fombok CLI inserts the constructor as a normal
/// member of the class, after the last declared field, keeps ownership of
/// that constructor in `.dart_tool/fombok/constructors.json` and updates it
/// before every generation pass of `fombok start -g` and `fombok start`. The
/// model source carries no marker comment.
///
/// ```dart
/// @FombokModel()
/// @FullConstructor()
/// class UserRequest {
///   final String name;
///   final String? cpf;
/// }
/// ```
library;

/// Generates a constructor with no parameters.
///
/// The generated constructor initializes every instance field that has no
/// declaration initializer with its default value or with `null`. A
/// non-nullable field with no default value stops the generation with a
/// readable error naming the file, the class and the field.
///
/// The constructor is `const` when [isConst] is true and every instance field
/// is final and not late.
class WithoutConstructor {
  /// Creates the no-args constructor annotation.
  ///
  /// [isConst] keeps the generated constructor `const` when the class allows
  /// it; set it to false to force a non-const constructor.
  const WithoutConstructor({this.isConst = true});

  /// Whether the generated constructor may be declared `const`.
  final bool isConst;
}

/// Generates a constructor with one named parameter per public instance
/// field.
///
/// A field that has no declaration initializer becomes a named parameter of
/// the constructor: `required this.name` when the field is not nullable and
/// has no default value, `this.cpf` when it is nullable, and
/// `this.locale = UserLocale.ptBr` when it carries `@FieldDefault(...)`. A
/// field with a declaration initializer keeps that value and is not a
/// parameter. A private field, a `late` field and a field with an initializer
/// are not parameters either; a private field that needs a value accepts
/// `@FieldDefault(...)` or must be nullable.
///
/// The constructor is `const` when [isConst] is true and every instance field
/// is final and not late.
class FullConstructor {
  /// Creates the all-args constructor annotation.
  ///
  /// [isConst] keeps the generated constructor `const` when the class allows
  /// it; set it to false to force a non-const constructor.
  const FullConstructor({this.isConst = true});

  /// Whether the generated constructor may be declared `const`.
  final bool isConst;
}

/// Generates a constructor with named parameters only for the required
/// fields.
///
/// A required field is a public instance field that is not nullable, has no
/// declaration initializer and no `@FieldDefault(...)`; it becomes
/// `required this.name`. Every other field keeps its declaration initializer,
/// receives its `@FieldDefault(...)` or is initialized to `null` when it is
/// nullable. A private field cannot be a named parameter: it needs a
/// declaration initializer, `@FieldDefault(...)` or a nullable type.
///
/// The constructor is `const` when [isConst] is true and every instance field
/// is final and not late.
class CompulsoryConstructor {
  /// Creates the required-args constructor annotation.
  ///
  /// [isConst] keeps the generated constructor `const` when the class allows
  /// it; set it to false to force a non-const constructor.
  const CompulsoryConstructor({this.isConst = true});

  /// Whether the generated constructor may be declared `const`.
  final bool isConst;
}

/// Default value a generated constructor parameter or initializer uses for a
/// field that has no declaration initializer.
///
/// ```dart
/// @FombokModel()
/// @FullConstructor()
/// class UserRequest {
///   final String name;
///
///   @FieldDefault(UserLocale.ptBr)
///   final UserLocale locale;
/// }
/// ```
///
/// The expression must be a constant expression, because it becomes the
/// default value of the generated named parameter or its initializer. The
/// annotation only applies to instance fields of a class that carries one of
/// `@WithoutConstructor()`, `@CompulsoryConstructor()` or `@FullConstructor()`.
class FieldDefault {
  /// Creates the field default annotation.
  ///
  /// [value] is the constant expression the generated constructor uses as the
  /// default value of the field; for example `'pt-BR'`, `UserLocale.ptBr` or a
  /// const constructor call.
  const FieldDefault(this.value);

  /// Constant expression copied into the generated constructor.
  final Object? value;
}
