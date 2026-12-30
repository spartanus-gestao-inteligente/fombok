/// Runtime registry of the generated field descriptors consumed by the input
/// widget (decisions 0035 and 0067).
///
/// Dart has no reflection, so the input widget resolves the descriptor of a
/// model field through the map generated in `validations/`: the generated
/// code registers its descriptors here and `FombokTextField` looks them up by
/// `modelKey` and `field`.
library;

import 'fombok_field_descriptor.dart';

/// Thrown when the input widget asks for a field descriptor that no generated
/// library registered.
///
/// Carries the model and field names requested and the keys currently in the
/// registry, so the message explains what is missing and how to register the
/// generated descriptors.
class FombokFieldDescriptorNotFoundException implements Exception {
  /// Creates the exception for the missing [modelKey] and [field].
  ///
  /// [registeredKeys] is the snapshot of the keys present in the registry at
  /// the time of the failure, used to build the hint of [message].
  const FombokFieldDescriptorNotFoundException({
    required this.modelKey,
    required this.field,
    this.registeredKeys = const <String>[],
  });

  /// Name of the model class requested by the caller.
  final String modelKey;

  /// Name of the field requested by the caller.
  final String field;

  /// Keys currently present in the registry, used to explain the failure.
  final List<String> registeredKeys;

  /// Readable message naming the model and the field and explaining how to
  /// register the generated descriptors.
  String get message {
    final available = registeredKeys.where(
      (key) => key.startsWith('$modelKey.'),
    );
    final hint = available.isEmpty
        ? 'No field of model "$modelKey" is registered.'
        : 'Registered fields of model "$modelKey": '
              '${available.join(', ')}.';
    return 'No generated field descriptor was found for model '
        '"$modelKey" and field "$field" (key "$modelKey.$field"). '
        '$hint Check that the model carries @FombokModel, the field carries '
        'a Fombok annotation, the generated descriptors are registered by '
        'calling fombokRegisterFieldDescriptors() from fombok_registry.dart '
        '(or by initializing the generated mappers), and that the names match '
        'the model class and field.';
  }

  /// Prefixes [message] with the exception name.
  @override
  String toString() => 'FombokFieldDescriptorNotFoundException: $message';
}

/// Registry of the generated [FombokFieldDescriptor]s by `Model.field` key.
///
/// The generated `fombok_registry.dart` registers the descriptors through
/// `fombokRegisterFieldDescriptors()`; `FombokTextField` resolves each field
/// through [resolve].
abstract final class FombokFieldDescriptorRegistry {
  static final Map<String, FombokFieldDescriptor> _descriptors =
      <String, FombokFieldDescriptor>{};

  /// Registers every descriptor of [descriptors], keyed by `Model.field`.
  static void registerAll(Map<String, FombokFieldDescriptor> descriptors) {
    _descriptors.addAll(descriptors);
  }

  /// Registers one descriptor under [FombokFieldDescriptor.key].
  static void register(FombokFieldDescriptor descriptor) {
    _descriptors[descriptor.key] = descriptor;
  }

  /// Returns the descriptor of [modelKey] and [field].
  ///
  /// [modelKey] is the `@FombokModel` class name and [field] the field name.
  /// Throws [FombokFieldDescriptorNotFoundException] naming the model and the
  /// field when the generated code did not register it.
  static FombokFieldDescriptor resolve(String modelKey, String field) {
    final key = '$modelKey.$field';
    final descriptor = _descriptors[key];
    if (descriptor != null) {
      return descriptor;
    }
    final keys = _descriptors.keys.toList()..sort();
    throw FombokFieldDescriptorNotFoundException(
      modelKey: modelKey,
      field: field,
      registeredKeys: List<String>.unmodifiable(keys),
    );
  }

  /// Whether a descriptor is registered under [modelKey] and [field].
  static bool contains(String modelKey, String field) =>
      _descriptors.containsKey('$modelKey.$field');

  /// Keys currently registered, sorted.
  static List<String> get keys {
    final list = _descriptors.keys.toList()..sort();
    return List<String>.unmodifiable(list);
  }

  /// Clears every registered descriptor. Intended for tests.
  static void clear() => _descriptors.clear();
}
