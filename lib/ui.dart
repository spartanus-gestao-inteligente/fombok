/// Fombok UI entrypoint: the Flutter surface, kept apart from the pure Dart
/// core `package:fombok/fombok.dart` (decision 0055).
///
/// Import this file only in a project that opts into styling. Mix is vendored
/// under `lib/src/vendor/mix` and is never a public import: the developer
/// imports `package:fombok/ui.dart`, never a Mix package, and gets the Mix
/// surface, the Fombok chaining helpers (decision 0027) and the input widgets
/// that consume the generated field descriptor (decision 0035) from here.
///
/// The field descriptor, its type and the type rules (decision 0035) are
/// exported here too, so a consumer that builds a [FombokTextField] from a
/// generated descriptor imports only this file.
///
/// A project that keeps `generate.mix` off and never imports this file pulls
/// no Flutter library at all: the core entrypoint imports none.
library;

export 'src/field/fombok_field_descriptor.dart';
export 'src/field/fombok_field_registry.dart';
export 'src/field/fombok_server_errors.dart';
export 'src/field/fombok_field_rules.dart';
export 'src/field/fombok_model_values.dart';
export 'src/field/fombok_placeholders.dart';
export 'src/ui/input/fombok_text_field.dart';
export 'src/vendor/mix/mix.dart';
