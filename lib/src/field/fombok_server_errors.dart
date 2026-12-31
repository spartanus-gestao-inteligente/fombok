/// Channel of back-end validation messages consumed by `FombokTextField`
/// (decision 0068).
///
/// The back end answers a validation failure with a list of field errors. The
/// application delivers them once through [FombokServerErrors.setFrom] using
/// the model name and the field map, and the widget resolves the message by
/// `Model.field` (`modelKey` and `field`). The channel is pure Dart so the
/// core entrypoint keeps no Flutter dependency.
library;

/// Runtime channel of the validation messages returned by the back end.
///
/// The messages are indexed by `Model.field`, for example
/// `UserRequest.email`. A field shows the stored message only when its model
/// annotation opts in (`messageBack: true` or `@MessageBack`, decision 0068).
/// Editing the field calls [clearField], so the server message disappears
/// from that field.
///
/// The channel is process wide, so the application MUST clear it at the
/// session and screen boundaries: call [clear] on logout, on user or tenant
/// change, and call [clearModel] when a form or screen is opened or disposed
/// (decisions 0068 and 0081). Otherwise a message from one session or screen
/// could stay visible in another.
abstract final class FombokServerErrors {
  static final Map<String, String> _messages = <String, String>{};
  static final List<void Function()> _listeners = <void Function()>[];

  /// Replaces the back-end messages of [modelKey] with [errorsByField].
  ///
  /// The keys of [errorsByField] are field names of the model (for example
  /// `email`); keys with a dot are ignored so an entry can never target
  /// another model (decision 0069). Empty messages are ignored. Previous
  /// messages of [modelKey] are dropped before the new ones are stored, and
  /// every listening widget is notified.
  static void setFrom(String modelKey, Map<String, String> errorsByField) {
    final prefix = '$modelKey.';
    _messages.removeWhere((key, _) => key.startsWith(prefix));
    errorsByField.forEach((field, message) {
      if (!_validField(field) || message.trim().isEmpty) {
        return;
      }
      _messages['$prefix$field'] = message;
    });
    _notify();
  }

  /// Replaces the back-end messages of [modelKey] with several messages per
  /// field.
  ///
  /// [errorsByField] maps a field name to its messages; multiple messages of
  /// one field are joined with a line break, the shape Flutter renders below
  /// the input. Empty messages and field names with a dot are ignored, and
  /// previous messages of [modelKey] are dropped first.
  static void setMessages(
    String modelKey,
    Map<String, Iterable<String>> errorsByField,
  ) {
    final prefix = '$modelKey.';
    _messages.removeWhere((key, _) => key.startsWith(prefix));
    errorsByField.forEach((field, messages) {
      final joined = messages
          .where((message) => message.trim().isNotEmpty)
          .join('\n');
      if (!_validField(field) || joined.isEmpty) {
        return;
      }
      _messages['$prefix$field'] = joined;
    });
    _notify();
  }

  /// Stores one server message under `Model.field`.
  ///
  /// A field name with a dot is ignored so an entry can never target another
  /// model (decision 0069).
  static void setField(String modelKey, String field, String message) {
    if (!_validField(field)) {
      return;
    }
    if (message.trim().isEmpty) {
      clearField(modelKey, field);
      return;
    }
    _messages['$modelKey.$field'] = message;
    _notify();
  }

  static bool _validField(String field) =>
      field.isNotEmpty && !field.contains('.');

  /// The server message of [modelKey] and [field], or null when none.
  static String? messageFor(String modelKey, String field) =>
      _messages['$modelKey.$field'];

  /// Whether a server message is stored for [modelKey] and [field].
  static bool hasMessage(String modelKey, String field) =>
      _messages.containsKey('$modelKey.$field');

  /// Removes the message of [modelKey] and [field], for example when the user
  /// edits it. Notifies listeners only when a message was present.
  static void clearField(String modelKey, String field) {
    if (_messages.remove('$modelKey.$field') != null) {
      _notify();
    }
  }

  /// Removes every message of [modelKey]. Notifies listeners only when at
  /// least one message was present. Call it when a form opens or closes and
  /// before submitting a new request (decisions 0068 and 0081).
  static void clearModel(String modelKey) {
    final prefix = '$modelKey.';
    final before = _messages.length;
    _messages.removeWhere((key, _) => key.startsWith(prefix));
    if (_messages.length != before) {
      _notify();
    }
  }

  /// Removes every stored message across every model. Call it on logout, on
  /// account or tenant change and when leaving a session (decision 0081).
  static void clear() {
    if (_messages.isEmpty) {
      return;
    }
    _messages.clear();
    _notify();
  }

  /// Keys currently stored, sorted.
  static List<String> get keys {
    final list = _messages.keys.toList()..sort();
    return List<String>.unmodifiable(list);
  }

  /// Registers a listener called whenever the stored messages change.
  static void addListener(void Function() listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Removes a listener previously added with [addListener].
  static void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  static void _notify() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }
}
