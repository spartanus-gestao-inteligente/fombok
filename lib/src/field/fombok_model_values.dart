/// Runtime values of model fields referenced by another field annotation,
/// such as `localeField` and `currencyField` (decision 0072).
///
/// A field annotation can point to another field of the same model to resolve
/// its locale, date pattern or currency at runtime. The screen publishes the
/// current value of the referenced field through [FombokModelValues.set] and
/// the generated descriptor reads it by model and field name. The store is
/// pure Dart so the core entrypoint keeps no Flutter dependency.
library;

/// Stores the current values of model fields used as dynamic rule references.
///
/// Values are indexed by `Model.field` and the field name is always plain
/// (no dot), so one model cannot read or overwrite another model's value.
abstract final class FombokModelValues {
  static final Map<String, String> _values = <String, String>{};
  static final List<void Function()> _listeners = <void Function()>[];

  /// Publishes [value] for [modelKey] and [field].
  ///
  /// A null or blank [value] removes the stored value. A field name with a
  /// dot is ignored. Listeners are notified only when the stored value
  /// changes.
  static void set(String modelKey, String field, String? value) {
    if (!_validField(field)) {
      return;
    }
    final key = '$modelKey.$field';
    final previous = _values[key];
    final next = value?.trim();
    if (next == null || next.isEmpty) {
      if (previous != null) {
        _values.remove(key);
        _notify();
      }
      return;
    }
    if (previous == next) {
      return;
    }
    _values[key] = next;
    _notify();
  }

  /// The value stored for [modelKey] and [field], or null when absent.
  static String? value(String modelKey, String field) {
    if (!_validField(field)) {
      return null;
    }
    return _values['$modelKey.$field'];
  }

  /// Removes the value of one field and notifies listeners when it existed.
  static void clearField(String modelKey, String field) {
    if (!_validField(field)) {
      return;
    }
    if (_values.remove('$modelKey.$field') != null) {
      _notify();
    }
  }

  /// Removes every value of [modelKey].
  static void clearModel(String modelKey) {
    final prefix = '$modelKey.';
    final before = _values.length;
    _values.removeWhere((key, _) => key.startsWith(prefix));
    if (_values.length != before) {
      _notify();
    }
  }

  /// Removes every stored value.
  static void clear() {
    if (_values.isEmpty) {
      return;
    }
    _values.clear();
    _notify();
  }

  /// Keys currently stored, sorted.
  static List<String> get keys {
    final list = _values.keys.toList()..sort();
    return List<String>.unmodifiable(list);
  }

  /// Registers a listener called when the stored values change.
  static void addListener(void Function() listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Removes a listener previously added with [addListener].
  static void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  static bool _validField(String field) =>
      field.isNotEmpty && !field.contains('.');

  static void _notify() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }
}
